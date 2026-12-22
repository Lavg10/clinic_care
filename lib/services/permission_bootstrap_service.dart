import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'notification_services.dart';

class PermissionBootstrapService {
  static const String _askedKey = 'initial_permissions_requested_v1';
  static bool _isRequesting = false;

  static Future<void> requestInitialPermissionsIfNeeded() async {
    if (_isRequesting) return;
    _isRequesting = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final alreadyAsked = prefs.getBool(_askedKey) ?? false;
      if (alreadyAsked) {
        // Still ensure notification service is initialized (no extra prompt if already granted/denied)
        await NotificationService.instance.initialize();
        return;
      }

      await _requestCamera();
      await NotificationService.instance.initialize();

      await prefs.setBool(_askedKey, true);
    } catch (e) {
      debugPrint('Initial permission request failed: $e');
    } finally {
      _isRequesting = false;
    }
  }

  static Future<void> _requestCamera() async {
    try {
      final status = await Permission.camera.status;
      if (status.isGranted || status.isPermanentlyDenied || status.isRestricted) {
        return;
      }
      await Permission.camera.request();
    } catch (e) {
      debugPrint('Camera permission request failed: $e');
    }
  }
}
