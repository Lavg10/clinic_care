import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:clinic_care/services/constants.dart';
import 'package:clinic_care/widgets/snackbar.dart';

class ForgotPasswordService {
  void _showSnackbarSafely(
    BuildContext context,
    String title,
    String subtitle,
    Color bgColor,
    IconData icon,
  ) {
    if (!context.mounted) return;

    // Use addPostFrameCallback to ensure the widget tree is stable
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) {
        try {
          showCustomSnackbar(
            context,
            title: title,
            subtitle: subtitle,
            bgColor: bgColor,
            icon: icon,
          );
        } catch (e) {
          debugPrint('Failed to show snackbar: $e');
        }
      }
    });
  }

  Future<bool> sendOtp({
    required BuildContext context,
    required String contactNo,
  }) async {
    final url = Uri.parse('${ApiEndpoints.baseUrl}/api/password/send-otp');

    try {
      debugPrint('━━━━━━━━ SEND OTP ━━━━━━━━');
      debugPrint('URL → $url');
      debugPrint('Request Body → { phone: $contactNo }');

      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'phone': contactNo}),
      );

      debugPrint('Status Code → ${response.statusCode}');
      debugPrint('Raw Response → ${response.body}');

      final data = jsonDecode(response.body);
      debugPrint('Parsed Response → $data');

      if (response.statusCode == 200) {
        debugPrint('OTP SENT SUCCESS → ${data['success']}');
        return data['success'] == true;
      }

      if (response.statusCode == 400) {
        debugPrint('OTP SEND FAILED → Phone not registered');
        _showSnackbarSafely(
          context,
          'Unregistered Contact',
          'Phone number not registered',
          Colors.red.shade900,
          Icons.cancel_rounded,
        );
      }

      return false;
    } catch (e, stack) {
      debugPrint('SEND OTP EXCEPTION → $e');
      debugPrint('STACKTRACE → $stack');

      _showSnackbarSafely(
        context,
        'Server Error',
        'Please contact HR.',
        Colors.red.shade900,
        Icons.cancel_rounded,
      );
      return false;
    }
  }

  Future<bool> verifyOtp({
    required BuildContext context,
    required String contactNo,
    required String otp,
  }) async {
    final url = Uri.parse('${ApiEndpoints.baseUrl}/api/password/verify-otp');

    try {
      debugPrint('━━━━━━━━ VERIFY OTP ━━━━━━━━');
      debugPrint('URL → $url');
      debugPrint('Request Body → { phone: $contactNo, otp: $otp }');

      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'phone': contactNo,
          'otp': otp,
        }),
      );

      debugPrint('Status Code → ${response.statusCode}');
      debugPrint('Raw Response → ${response.body}');

      final data = jsonDecode(response.body);
      debugPrint('Parsed Response → $data');

      if (response.statusCode == 200) {
        debugPrint('OTP VERIFIED → ${data['success']}');
        return data['success'] == true;
      }

      if (response.statusCode == 400) {
        debugPrint('OTP INVALID OR EXPIRED');
        _showSnackbarSafely(
          context,
          'OTP Error',
          'OTP is invalid or expired',
          Colors.red.shade900,
          Icons.cancel_rounded,
        );
      }

      return false;
    } catch (e, stack) {
      debugPrint('VERIFY OTP EXCEPTION → $e');
      debugPrint('STACKTRACE → $stack');

      _showSnackbarSafely(
        context,
        'OTP Error',
        'Failed to verify OTP.',
        Colors.red.shade900,
        Icons.cancel_rounded,
      );
      return false;
    }
  }

  Future<bool> resetPassword({
    required BuildContext context,
    required String contactNo,
    required String password,
    required String confirmPassword,
  }) async {
    final url = Uri.parse('${ApiEndpoints.baseUrl}/api/password/reset');

    try {
      debugPrint('━━━━━━━━ RESET PASSWORD ━━━━━━━━');
      debugPrint('URL → $url');
      debugPrint(
        'Request Body → { phone: $contactNo, new_password: ****, confirmation: **** }',
      );

      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'phone': contactNo,
          'new_password': password,
          'new_password_confirmation': confirmPassword,
        }),
      );

      debugPrint('Status Code → ${response.statusCode}');
      debugPrint('Raw Response → ${response.body}');

      final data = jsonDecode(response.body);
      debugPrint('Parsed Response → $data');

      if (response.statusCode == 200 && data['success'] == true) {
        debugPrint('PASSWORD RESET SUCCESS');

        _showSnackbarSafely(
          context,
          'Successful',
          'Password has been reset.',
          Colors.green.shade900,
          Icons.check_circle_rounded,
        );
        return true;
      }

      debugPrint('PASSWORD RESET FAILED');
      return false;
    } catch (e, stack) {
      debugPrint('RESET PASSWORD EXCEPTION → $e');
      debugPrint('STACKTRACE → $stack');

      _showSnackbarSafely(
        context,
        'Server Error',
        'Please try again later.',
        Colors.red.shade900,
        Icons.cancel_rounded,
      );
      return false;
    }
  }
}
