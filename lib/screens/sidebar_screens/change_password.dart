import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:http/http.dart' as http;
import 'package:clinic_care/provider/login_provider.dart';
import 'package:clinic_care/services/constants.dart';
import 'package:clinic_care/widgets/progress_circle.dart';
import 'package:clinic_care/widgets/snackbar.dart';
import 'package:provider/provider.dart';
import 'package:clinic_care/screens/dashboard.dart';
import 'package:clinic_care/widgets/appbar.dart';

class ChangePassword extends StatefulWidget {
  const ChangePassword({super.key});

  @override
  State<ChangePassword> createState() => _ChangePasswordState();
}

class _ChangePasswordState extends State<ChangePassword> {
  final _formKey = GlobalKey<FormState>();

  final currentPasswordController = TextEditingController();
  final newController = TextEditingController();
  final rewriteController = TextEditingController();

  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureRewrite = true;
  bool _isLoading = false;

  @override
  void dispose() {
    currentPasswordController.dispose();
    newController.dispose();
    rewriteController.dispose();
    super.dispose();
  }

  void _toggleVisibility(String field) {
    setState(() {
      if (field == "current") _obscureCurrent = !_obscureCurrent;
      if (field == "new") _obscureNew = !_obscureNew;
      if (field == "rewrite") _obscureRewrite = !_obscureRewrite;
    });
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final authProvider = Provider.of<LoginProvider>(context, listen: false);
    final token = authProvider.token;

    final url =
        '${ApiEndpoints.baseUrl}${ApiEndpoints.smallApiV1}${ApiEndpoints.changePassword}';
    print(url);

    try {
      final response = await http.post(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': '$token',
        },
        body: '''
      {
        "currentPassword": "${currentPasswordController.text}",
        "newPassword": "${newController.text}",
        "confirmNewPassword": "${rewriteController.text}"
      }
      ''',
      );
      print(response.body);
      if (response.statusCode == 200) {
        showCustomSnackbar(
          context,
          title: 'Success',
          subtitle: 'Password changed successfully.',
          bgColor: Colors.green.shade900,
          icon: Icons.check_circle,
        );
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const Dashboard()),
        );
      } else {
        String message = 'Something went wrong. Try again!';
        try {
          final decoded = jsonDecode(response.body);
          if (decoded is Map && decoded['message'] != null) {
            message = decoded['message'].toString();
          } else if (decoded is Map && decoded['errors'] is Map) {
            final errors = decoded['errors'] as Map;
            final first = errors.values.first;
            if (first is List && first.isNotEmpty) {
              message = first.first.toString();
            }
          }
        } catch (_) {}

        final isIncorrectPassword =
            message.toLowerCase().contains('current password');
        showCustomSnackbar(
          context,
          title: isIncorrectPassword ? 'Incorrect Password' : 'Error',
          subtitle: message,
          bgColor: Colors.red.shade900,
          icon: isIncorrectPassword ? Icons.warning : Icons.cancel_rounded,
        );
      }
    } catch (e) {
      showCustomSnackbar(
        context,
        title: 'Server Error',
        subtitle: 'Contact software department!',
        bgColor: Colors.red.shade900,
        icon: Icons.cancel_rounded,
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Widget _buildPasswordField({
    required String label,
    required TextEditingController controller,
    required bool obscureText,
    required VoidCallback onToggle,
    required String fieldName,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 12.h),
      child: TextFormField(
        controller: controller,
        obscureText: obscureText,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10.r)),
          enabledBorder: const OutlineInputBorder(
            borderSide: BorderSide(color: Colors.grey),
          ),
          focusedBorder: OutlineInputBorder(
            borderSide: BorderSide(
                color: ApiEndpoints.nccsColor, width: 2.w),
          ),
          suffixIcon: IconButton(
            icon: Icon(obscureText ? Icons.visibility_off : Icons.visibility),
            onPressed: onToggle,
          ),
        ),
        style: TextStyle(fontSize: 12.sp),
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return '$fieldName is required';
          }

          if (fieldName == "New Password" && value.trim().length < 8) {
            return 'New password must be at least 8 characters';
          }

          if (fieldName == "Rewrite Password" && value != newController.text) {
            return 'Passwords do not match';
          }

          if (fieldName == "New Password" &&
              value == currentPasswordController.text) {
            return 'New Password must be different from Current Password';
          }

          return null;
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(
        titleText: "Change Password",
        showLeadingIcon: true,
        onLeadingIconPressed: () {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => const Dashboard()),
            (Route<dynamic> route) => false,
          );
        },
      ),
      backgroundColor: Colors.white,
      body: Padding(
        padding: EdgeInsets.all(16.w),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _buildPasswordField(
                label: "Current Password",
                controller: currentPasswordController,
                obscureText: _obscureCurrent,
                onToggle: () => _toggleVisibility("current"),
                fieldName: "Current Password",
              ),
              _buildPasswordField(
                label: "New Password",
                controller: newController,
                obscureText: _obscureNew,
                onToggle: () => _toggleVisibility("new"),
                fieldName: "New Password",
              ),
              _buildPasswordField(
                label: "Rewrite New Password",
                controller: rewriteController,
                obscureText: _obscureRewrite,
                onToggle: () => _toggleVisibility("rewrite"),
                fieldName: "Rewrite Password",
              ),
              SizedBox(height: 20.h),
              Center(
                child: _isLoading
                    ? const ProgressCircle()
                    : ElevatedButton(
                        onPressed: _isLoading ? null : _handleSubmit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6.r),
                          ),
                        ),
                        child: Text(
                          'Submit',
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
