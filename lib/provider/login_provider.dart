import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:clinic_care/services/constants.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Authentication states for better error handling
enum AuthState {
  authenticated,
  unauthenticated,
  sessionExpired,
  error,
}

class LoginProvider extends ChangeNotifier {
  // Secure storage for sensitive data with iOS configuration
  static const _secureStorage = FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock,
    ),
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true,
    ),
  );

  // Constants
  static const String _tokenKey = 'accessToken';
  static const String _userDataKey = 'userData';
  static const String _deviceKey = 'device';
  static const String _acknowledgedKey = 'isAcknowledged';
  static const String _rememberedUsernameKey = 'rememberedUsername';
  static const Duration _apiTimeout = Duration(seconds: 15);

  // State variables
  String? token;
  String? errorMessage;
  Map<String, dynamic>? userData;
  bool? device;
  bool? isAcknowledged;
  String? acknowledgementPdfUrl;
  AuthState authState = AuthState.unauthenticated;

  StreamSubscription? _connectivitySubscription;

  /// Login user with credentials
  Future<bool> login(
    String username,
    String password,
    String firebaseToken,
    String platformDetails,
  ) async {
    try {
      debugPrint('Attempting login for user: $username');

      final response = await http
          .post(
            Uri.parse('${ApiEndpoints.baseUrl}/api/login'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'username': username,
              'password': password,
              'app_device_id': firebaseToken,
              'app_device_type': platformDetails,
            }),
          )
          .timeout(_apiTimeout);

      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200 && responseData.containsKey('data')) {
        // Extract and store data
        token = 'Bearer ${responseData['access_token']}';
        userData = responseData['data'];
        device = responseData['data']['device'];
        errorMessage = null;
        authState = AuthState.authenticated;

        // Save to secure storage
        await _saveAuthData();

        debugPrint('Login successful for user: $username');
        notifyListeners();
        return true;
      } else {
        errorMessage = responseData['message'] ?? 'Login failed';
        authState = AuthState.unauthenticated;
        debugPrint('Login failed: $errorMessage');
        return false;
      }
    } on SocketException {
      errorMessage = 'No internet connection. Please check your network.';
      authState = AuthState.error;
      debugPrint('Login failed: No internet');
      return false;
    } on TimeoutException {
      errorMessage = 'Connection timeout. Please try again.';
      authState = AuthState.error;
      debugPrint('Login failed: Timeout');
      return false;
    } catch (e) {
      errorMessage = 'An unexpected error occurred. Please try again.';
      authState = AuthState.error;
      debugPrint('Login exception: $e');
      return false;
    }
  }

  /// Save authentication data to secure storage
  Future<void> _saveAuthData() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Save token securely with error handling
      if (token != null) {
        try {
          await _secureStorage.write(
            key: _tokenKey,
            value: token,
            iOptions: const IOSOptions(
              accessibility: KeychainAccessibility.first_unlock,
            ),
          );
          debugPrint('✅ Token saved to secure storage (iOS configured)');
        } catch (e) {
          debugPrint('⚠️ Secure storage write error: $e');
          // Fallback to SharedPreferences if secure storage fails
          await prefs.setString(_tokenKey, token!);
          debugPrint('✅ Token saved to SharedPreferences (fallback)');
        }
      }

      // Save non-sensitive data to SharedPreferences
      if (userData != null) {
        await prefs.setString(_userDataKey, jsonEncode(userData));
      }

      if (device != null) {
        await prefs.setBool(_deviceKey, device!);
      }

      debugPrint('Auth data saved successfully');
    } catch (e) {
      debugPrint('Error saving auth data: $e');
    }
  }

  /// Load authentication data from storage
  Future<void> _loadAuthData() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Load token from secure storage with fallback
      try {
        token = await _secureStorage.read(
          key: _tokenKey,
          iOptions: const IOSOptions(
            accessibility: KeychainAccessibility.first_unlock,
          ),
        );
        if (token != null) {
          debugPrint('✅ Token loaded from secure storage');
        }
      } catch (e) {
        debugPrint('⚠️ Secure storage read error: $e');
        // Fallback to SharedPreferences
        token = prefs.getString(_tokenKey);
        if (token != null) {
          debugPrint('✅ Token loaded from SharedPreferences (fallback)');
        }
      }

      // Load other data from SharedPreferences
      final userDataString = prefs.getString(_userDataKey);
      if (userDataString != null) {
        userData = jsonDecode(userDataString);
      }

      device = prefs.getBool(_deviceKey);
      isAcknowledged = prefs.getBool(_acknowledgedKey) ?? false;

      debugPrint('Auth data loaded successfully');
    } catch (e) {
      debugPrint('Error loading auth data: $e');
    }
  }

  /// Save the username for the "Remember Me" feature
  Future<void> saveRememberedUsername(String username) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_rememberedUsernameKey, username);
      debugPrint('Remembered username saved: $username');
    } catch (e) {
      debugPrint('Error saving remembered username: $e');
    }
  }

  /// Get the saved username for the "Remember Me" feature
  Future<String?> getRememberedUsername() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_rememberedUsernameKey);
    } catch (e) {
      debugPrint('Error reading remembered username: $e');
      return null;
    }
  }

  /// Clear the saved username for the "Remember Me" feature
  Future<void> clearRememberedUsername() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_rememberedUsernameKey);
      debugPrint('Remembered username cleared');
    } catch (e) {
      debugPrint('Error clearing remembered username: $e');
    }
  }

  /// Validate token with server
  Future<bool> validateToken() async {
    if (token == null) {
      debugPrint('No token to validate');
      return false;
    }

    try {
      final response = await http.get(
        Uri.parse(
          '${ApiEndpoints.baseUrl}${ApiEndpoints.smallApiV1}${ApiEndpoints.userAcknowledgement}',
        ),
        headers: {
          'Authorization': token!,
          'Content-Type': 'application/json',
        },
      ).timeout(_apiTimeout);

      debugPrint('Token validation response: ${response.statusCode}');

      if (response.statusCode == 401 || response.statusCode == 403) {
        debugPrint('Token is invalid or expired');
        authState = AuthState.sessionExpired;
        return false;
      }

      if (response.statusCode == 200) {
        authState = AuthState.authenticated;
        return true;
      }

      return false;
    } on SocketException {
      debugPrint('No internet during token validation - assuming valid');
      // Allow offline usage with cached token
      return true;
    } on TimeoutException {
      debugPrint('Token validation timeout - assuming valid');
      // Allow usage on timeout to avoid blocking user
      return true;
    } catch (e) {
      debugPrint('Token validation error: $e');
      return false;
    }
  }

  /// Check if user is logged in
  Future<bool> checkLoggedIn() async {
    debugPrint('Checking logged-in status...');

    // Load data from storage
    await _loadAuthData();

    if (token != null && token!.isNotEmpty) {
      debugPrint('Found stored token, validating...');

      final isValid = await validateToken();

      if (!isValid) {
        debugPrint('Token invalid, clearing data');
        errorMessage = 'session_expired';
        await _clearLocalData();
        return false;
      }

      debugPrint('Token valid, user is logged in');
      errorMessage = null;
      authState = AuthState.authenticated;
      notifyListeners();
      return true;
    }

    debugPrint('No stored token found');
    authState = AuthState.unauthenticated;
    return false;
  }

  /// Check acknowledgement status
  Future<void> checkAcknowledgementStatus() async {
    final connectivityResult = await Connectivity().checkConnectivity();

    if (connectivityResult == ConnectivityResult.none) {
      debugPrint('No internet connection for acknowledgement check');
      _waitForInternetAndRetry();
      return;
    }

    try {
      final response = await http.get(
        Uri.parse(
          '${ApiEndpoints.baseUrl}${ApiEndpoints.smallApiV1}${ApiEndpoints.userAcknowledgement}',
        ),
        headers: {
          'Authorization': token ?? '',
          'Content-Type': 'application/json',
        },
      ).timeout(_apiTimeout);

      debugPrint('Acknowledgement check: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        isAcknowledged = data['is_acknowledged'] == 1;
        acknowledgementPdfUrl = data['acknowledgement_pdf'];

        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(_acknowledgedKey, isAcknowledged!);

        notifyListeners();
        debugPrint('Acknowledgement status: $isAcknowledged');
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        debugPrint('Session expired during acknowledgement check');
        authState = AuthState.sessionExpired;
        await logout();
      }
    } on SocketException {
      debugPrint('No internet during acknowledgement check');
      _waitForInternetAndRetry();
    } on TimeoutException {
      debugPrint('Acknowledgement check timeout');
    } catch (e) {
      debugPrint('Acknowledgement check error: $e');
    }
  }

  /// Wait for internet connection and retry
  void _waitForInternetAndRetry() {
    _connectivitySubscription?.cancel();
    _connectivitySubscription = Connectivity()
        .onConnectivityChanged
        .listen((List<ConnectivityResult> results) {
      final hasInternet = results.any((r) => r != ConnectivityResult.none);

      if (hasInternet) {
        debugPrint('Internet restored, retrying acknowledgement check');
        _connectivitySubscription?.cancel();
        checkAcknowledgementStatus();
      }
    });
  }

  /// Update acknowledgement status
  Future<bool> updateAcknowledgementStatus() async {
    try {
      final response = await http
          .post(
            Uri.parse('${ApiEndpoints.baseUrl}/api/v1/acknowledgement/update'),
            headers: {
              'Authorization': token ?? '',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({"status": 1}),
          )
          .timeout(_apiTimeout);

      debugPrint('Update acknowledgement: ${response.statusCode}');

      if (response.statusCode == 200) {
        isAcknowledged = true;

        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(_acknowledgedKey, true);

        notifyListeners();
        return true;
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        debugPrint('Session expired during acknowledgement update');
        authState = AuthState.sessionExpired;
        await logout();
      }

      return false;
    } on SocketException {
      errorMessage = 'No internet connection';
      return false;
    } on TimeoutException {
      errorMessage = 'Connection timeout';
      return false;
    } catch (e) {
      debugPrint('Acknowledgement update error: $e');
      return false;
    }
  }

  /// Clear local data
  Future<void> _clearLocalData() async {
    debugPrint('Clearing local data...');

    try {
      // Clear secure storage with error handling
      try {
        await _secureStorage.delete(
          key: _tokenKey,
          iOptions: const IOSOptions(
            accessibility: KeychainAccessibility.first_unlock,
          ),
        );
        debugPrint('✅ Secure storage cleared');
      } catch (e) {
        debugPrint('⚠️ Secure storage delete error (ignored): $e');
        // Continue even if secure storage fails
      }

      // Clear SharedPreferences while preserving the remembered username
      final prefs = await SharedPreferences.getInstance();
      final rememberedUsername = prefs.getString(_rememberedUsernameKey);
      await prefs.clear();
      if (rememberedUsername != null) {
        await prefs.setString(_rememberedUsernameKey, rememberedUsername);
      }

      // Reset state
      token = null;
      userData = null;
      device = null;
      isAcknowledged = null;
      acknowledgementPdfUrl = null;
      authState = AuthState.unauthenticated;

      // Cancel subscriptions
      await _connectivitySubscription?.cancel();
      _connectivitySubscription = null;

      notifyListeners();
      debugPrint('Local data cleared successfully');
    } catch (e) {
      debugPrint('Error clearing local data: $e');
    }
  }

  /// Logout user - Clear all data immediately (synchronous)
  Future<void> logout() async {
    debugPrint('🔄 Starting logout...');

    try {
      // Reset all state variables IMMEDIATELY
      token = null;
      userData = null;
      device = null;
      isAcknowledged = null;
      acknowledgementPdfUrl = null;
      errorMessage = null;
      authState = AuthState.unauthenticated;

      debugPrint('✅ All state variables cleared');

      // Notify listeners IMMEDIATELY
      notifyListeners();
      debugPrint('✅ Listeners notified');

      // Clear storage in background (don't block)
      _clearStorageInBackground();

      debugPrint('✅ Logout completed successfully');
    } catch (e, stackTrace) {
      debugPrint('❌ Error during logout: $e');
      debugPrint('Stack trace: $stackTrace');

      // Even if there's an error, ensure state is reset
      token = null;
      userData = null;
      device = null;
      isAcknowledged = null;
      acknowledgementPdfUrl = null;
      authState = AuthState.unauthenticated;
      notifyListeners();
    }
  }

  /// Clear storage in background without blocking logout
  void _clearStorageInBackground() {
    // Fire and forget - clear storage asynchronously
    Future.microtask(() async {
      try {
        // Clear secure storage
        try {
          await _secureStorage.delete(
            key: _tokenKey,
            iOptions: const IOSOptions(
              accessibility: KeychainAccessibility.first_unlock,
            ),
          );
          debugPrint('✅ Secure storage cleared');
        } catch (e) {
          debugPrint('⚠️ Secure storage delete error (ignored): $e');
        }

        // Clear SharedPreferences while preserving the remembered username
        try {
          final prefs = await SharedPreferences.getInstance();
          final rememberedUsername = prefs.getString(_rememberedUsernameKey);
          await prefs.clear();
          if (rememberedUsername != null) {
            await prefs.setString(_rememberedUsernameKey, rememberedUsername);
          }
          debugPrint('✅ SharedPreferences cleared');
        } catch (e) {
          debugPrint('⚠️ SharedPreferences clear error: $e');
        }

        // Cancel subscriptions
        await _connectivitySubscription?.cancel();
        _connectivitySubscription = null;

        debugPrint('✅ Background storage cleanup completed');
      } catch (e) {
        debugPrint('⚠️ Background cleanup error (ignored): $e');
      }
    });
  }

  /// Call logout API in background without blocking
  /// TODO: Enable this when logout API endpoint is ready
  void _logoutApiInBackground(String logoutToken) {
    debugPrint('📡 Calling logout API in background...');

    // Fire and forget - run in background
    http
        .post(
          Uri.parse('${ApiEndpoints.baseUrl}/api/logout'),
          headers: {
            'Authorization': logoutToken,
            'Content-Type': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 5))
        .then((response) {
          debugPrint('✅ Logout API success: ${response.statusCode}');
        })
        .catchError((e) {
          debugPrint('⚠️ Logout API error (ignored): $e');
        });
  }

  /// Get user types from user data
  List<String> get userTypes {
    if (userData != null && userData!['user_type'] != null) {
      if (userData!['user_type'] is List) {
        return List<String>.from(userData!['user_type']);
      }
      return [userData!['user_type'].toString()];
    }
    return [];
  }

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    super.dispose();
  }
}
