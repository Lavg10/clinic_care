import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:clinic_care/screens/auth/forgot_password_steps/step1_contact_setup.dart';
import 'package:clinic_care/screens/auth/forgot_password_steps/step2_verify_otp.dart';
import 'package:clinic_care/screens/auth/forgot_password_steps/step3_reset_password.dart';
import 'package:clinic_care/screens/auth/forgot_password_steps/step4_success.dart';
import 'package:clinic_care/services/forgot_password_service.dart';
import 'package:clinic_care/widgets/appbar.dart';

enum ForgotPasswordStep {
  contact,
  otp,
  reset,
  success,
}

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  ForgotPasswordStep step = ForgotPasswordStep.contact;
  bool isLoading = false;
  String? contactNo;

  final ForgotPasswordService service = ForgotPasswordService();

  void _goBack() {
    if (step == ForgotPasswordStep.contact ||
        step == ForgotPasswordStep.success) {
      Navigator.pop(context);
    } else {
      setState(() {
        step = ForgotPasswordStep.values[step.index - 1];
      });
    }
  }

  String _title() {
    switch (step) {
      case ForgotPasswordStep.contact:
        return 'Forgot Password';
      case ForgotPasswordStep.otp:
        return 'Verify OTP';
      case ForgotPasswordStep.reset:
        return 'Reset Password';
      case ForgotPasswordStep.success:
        return 'Success';
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: step == ForgotPasswordStep.contact ||
          step == ForgotPasswordStep.success,
      onPopInvoked: (didPop) {
        if (!didPop) {
          _goBack();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: CustomAppBar(
          titleText: _title(),
          showLeadingIcon: true,
        ),
        body: SingleChildScrollView(
          padding: EdgeInsets.all(24.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: 20.h),
              _buildStepIndicator(),
              SizedBox(height: 40.h),
              _buildCurrentStep(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepIndicator() {
    final theme = Theme.of(context);
    final currentStepIndex = step.index;

    return Row(
      children: [
        _buildStepCircle(1, 'Contact', currentStepIndex >= 0, theme),
        _buildStepLine(currentStepIndex >= 1, theme),
        _buildStepCircle(2, 'Verify', currentStepIndex >= 1, theme),
        _buildStepLine(currentStepIndex >= 2, theme),
        _buildStepCircle(3, 'Reset', currentStepIndex >= 2, theme),
      ],
    );
  }

  Widget _buildStepCircle(
      int stepNum, String label, bool isActive, ThemeData theme) {
    return Expanded(
      child: Column(
        children: [
          Container(
            width: 40.w,
            height: 40.h,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isActive ? theme.primaryColor : Colors.grey[300],
            ),
            child: Center(
              child: Text(
                '$stepNum',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: isActive ? Colors.white : Colors.grey[600],
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          SizedBox(height: 8.h),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: isActive ? theme.primaryColor : Colors.grey[600],
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepLine(bool isActive, ThemeData theme) {
    return Expanded(
      flex: 2,
      child: Container(
        height: 2.h,
        margin: EdgeInsets.only(bottom: 30.h),
        color: isActive ? theme.primaryColor : Colors.grey[300],
      ),
    );
  }

  Widget _buildCurrentStep() {
    switch (step) {
      case ForgotPasswordStep.contact:
        return EnterContactStep(
          isLoading: isLoading,
          onSubmit: _sendOtp,
        );

      case ForgotPasswordStep.otp:
        return VerifyOtpStep(
          contactNo: contactNo!,
          isLoading: isLoading,
          onVerified: () {
            if (mounted) {
              setState(() => step = ForgotPasswordStep.reset);
            }
          },
          onResendOtp: () => _sendOtp(contactNo!),
        );

      case ForgotPasswordStep.reset:
        return ResetPasswordStep(
          contactNo: contactNo!,
          isLoading: isLoading,
          onReset: _resetPassword,
        );

      case ForgotPasswordStep.success:
        return const SuccessStep();
    }
  }

  Future<void> _sendOtp(String contact) async {
    if (!mounted) return;

    setState(() => isLoading = true);

    final success = await service.sendOtp(
      context: context,
      contactNo: contact,
    );

    if (!mounted) return;

    setState(() => isLoading = false);

    if (success && mounted) {
      contactNo = contact;
      setState(() => step = ForgotPasswordStep.otp);
    }
  }

  Future<void> _resetPassword(String password, String confirmPassword) async {
    if (!mounted) return;

    setState(() => isLoading = true);

    final success = await service.resetPassword(
      context: context,
      contactNo: contactNo!,
      password: password,
      confirmPassword: confirmPassword,
    );

    if (!mounted) return;

    setState(() => isLoading = false);

    if (success && mounted) {
      setState(() => step = ForgotPasswordStep.success);
    }
  }
}
