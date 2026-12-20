import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class OrgConfig {
  final String baseUrl;
  final String companyName;
  final String logoUrl;
  final bool isActiveTermsAndConditions;

  const OrgConfig({
    required this.baseUrl,
    required this.companyName,
    required this.logoUrl,
    this.isActiveTermsAndConditions = false,
  });

  Map<String, dynamic> toJson() => {
        'baseUrl': baseUrl,
        'companyName': companyName,
        'logoUrl': logoUrl,
        'isActiveTermsAndConditions': isActiveTermsAndConditions,
      };

  factory OrgConfig.fromJson(Map<String, dynamic> json) {
    return OrgConfig(
      baseUrl: (json['baseUrl'] ?? '').toString().trim(),
      companyName: (json['companyName'] ?? '').toString().trim(),
      logoUrl: (json['logoUrl'] ?? '').toString().trim(),
      isActiveTermsAndConditions: json['isActiveTermsAndConditions'] == true,
    );
  }
}

class OrgConfigService {
  static const String _baseUrlKey = 'org_base_url';
  static const String _companyNameKey = 'org_company_name';
  static const String _logoUrlKey = 'org_logo_url';
  static const String _isActiveTermsKey = 'org_is_active_terms_and_conditions';

  static Future<void> save(OrgConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_baseUrlKey, config.baseUrl);
    await prefs.setString(_companyNameKey, config.companyName);
    await prefs.setString(_logoUrlKey, config.logoUrl);
    await prefs.setBool(_isActiveTermsKey, config.isActiveTermsAndConditions);
  }

  static Future<OrgConfig?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final baseUrl = (prefs.getString(_baseUrlKey) ?? '').trim();
    if (baseUrl.isEmpty) return null;
    return OrgConfig(
      baseUrl: baseUrl,
      companyName: (prefs.getString(_companyNameKey) ?? '').trim(),
      logoUrl: (prefs.getString(_logoUrlKey) ?? '').trim(),
      isActiveTermsAndConditions: prefs.getBool(_isActiveTermsKey) ?? false,
    );
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_baseUrlKey);
    await prefs.remove(_companyNameKey);
    await prefs.remove(_logoUrlKey);
    await prefs.remove(_isActiveTermsKey);
  }

  static OrgConfig? parseQr(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return null;

    try {
      final decoded = jsonDecode(text);
      if (decoded is Map) {
        final map = Map<String, dynamic>.from(decoded);
        final baseUrl = _pick(map, [
          'baseUrl',
          'base_url',
          'apiUrl',
          'api_url',
          'api',
          'url',
          'website',
          'site_url',
          'siteUrl',
        ]);
        final companyName = _pick(map, [
          'companyName',
          'company_name',
          'name',
          'organization',
          'orgName',
          'org_name',
        ]);
        final logoUrl = _pick(map, [
          'logoUrl',
          'logo_url',
          'logo',
          'companyLogo',
          'company_logo',
          'image',
        ]);
        if (baseUrl.isEmpty) return null;
        return OrgConfig(
          baseUrl: _normalizeBaseUrl(baseUrl),
          companyName: companyName,
          logoUrl: logoUrl,
          isActiveTermsAndConditions:
              map['is_active_terms_and_conditions'] == true ||
              map['isActiveTermsAndConditions'] == true,
        );
      }
    } catch (_) {}

    // Fallback: accept plain URL QR
    if (text.startsWith('http://') || text.startsWith('https://')) {
      return OrgConfig(baseUrl: _normalizeBaseUrl(text), companyName: '', logoUrl: '');
    }

    // Fallback: multi-line "Key: Value" text QR
    final kv = _parseKeyValueText(text);
    if (kv != null) return kv;

    return null;
  }

  static OrgConfig? _parseKeyValueText(String text) {
    final lines = text
        .split(RegExp(r'\r?\n'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (lines.isEmpty) return null;

    final map = <String, String>{};
    String? firstPlainLine;
    for (final line in lines) {
      final idx = line.indexOf(':');
      if (idx <= 0) {
        firstPlainLine ??= line;
        continue;
      }
      final key = line.substring(0, idx).trim().toLowerCase();
      var value = line.substring(idx + 1).trim();
      // Handle URLs that were split oddly (shouldn't happen with first indexOf) and null-like values.
      if (value.isEmpty || value.toLowerCase() == 'null') continue;
      map[key] = value;
    }

    if (map.isEmpty && firstPlainLine == null) return null;

    String pick(List<String> keys) {
      for (final k in keys) {
        final v = map[k.toLowerCase()];
        if (v != null && v.trim().isNotEmpty && v.trim().toLowerCase() != 'null') {
          return v.trim();
        }
      }
      return '';
    }

    final baseUrl = pick(['baseurl', 'base_url', 'apiurl', 'api_url', 'api', 'url', 'website', 'site_url', 'siteurl', 'server']);
    final companyName = pick(['companyname', 'company_name', 'name', 'organization', 'orgname', 'org_name', 'company']);
    final logoUrl = pick(['logourl', 'logo_url', 'logo', 'companylogo', 'company_logo', 'image']);
    final resolvedName = companyName.isNotEmpty ? companyName : (firstPlainLine ?? '');

    if (baseUrl.isEmpty) return null;
    return OrgConfig(
      baseUrl: _normalizeBaseUrl(baseUrl),
      companyName: resolvedName,
      logoUrl: logoUrl,
      isActiveTermsAndConditions: _parseBool(
        pick(['isactivetermsandconditions', 'is_active_terms_and_conditions']),
      ),
    );
  }

  static bool _parseBool(String value) {
    final normalized = value.trim().toLowerCase();
    return normalized == 'true' || normalized == '1' || normalized == 'yes';
  }

  static String _pick(Map<String, dynamic> map, List<String> keys) {
    for (final key in keys) {
      final value = map[key];
      if (value == null) continue;
      final text = value.toString().trim();
      if (text.isEmpty || text.toLowerCase() == 'null') continue;
      return text;
    }
    return '';
  }

  static String _normalizeBaseUrl(String url) {
    var value = url.trim();
    if (value.endsWith('/')) {
      value = value.substring(0, value.length - 1);
    }
    return value;
  }
}
