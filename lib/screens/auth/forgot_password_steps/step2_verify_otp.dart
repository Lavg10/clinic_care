import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:clinic_care/services/forgot_password_service.dart';
import 'package:clinic_care/widgets/custom_button.dart';
import 'package:clinic_care/widgets/snackbar.dart';
import 'package:pinput/pinput.dart';
import 'package:smart_auth/smart_auth.dart';

class VerifyOtpStep extends StatefulWidget {
  final String contactNo;
  final bool isLoading;
  final VoidCallback onVerified;
  final VoidCallback onResendOtp;

  const VerifyOtpStep({
    super.key,
    required this.contactNo,
    required this.isLoading,
    required this.onVerified,
    required this.onResendOtp,
  });

  @override
  State<VerifyOtpStep> createState() => _VerifyOtpStepState();
}

class _VerifyOtpStepState extends State<VerifyOtpStep> {
  final _formKey = GlobalKey<FormState>();
  final _pinController = TextEditingController();
  final _focusNode = FocusNode();
  SmsRetriever? smsRetriever;

  final ForgotPasswordService _service = ForgotPasswordService();
  bool _isVerifying = false;

  bool _canResend = false;
  int _remainingSeconds = 120;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Only initialize SMS retriever on Android
    if (Platform.isAndroid) {
      smsRetriever = SmsRetrieverImpl(SmartAuth.instance);
    }
    _startCooldown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pinController.dispose();
    _focusNode.dispose();
    smsRetriever?.dispose();
    super.dispose();
  }

  void _startCooldown() {
    if (!mounted) return;

    setState(() {
      _canResend = false;
      _remainingSeconds = 120;
    });

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      setState(() {
        if (_remainingSeconds > 0) {
          _remainingSeconds--;
        } else {
          _canResend = true;
          timer.cancel();
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final defaultPinTheme = PinTheme(
      width: 45.w,
      height: 56.h,
      textStyle: TextStyle(
        fontSize: 24.sp,
        fontWeight: FontWeight.bold,
        color: Colors.black87,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: theme.primaryColor.withOpacity(0.2),
        ),
      ),
    );

    final focusedPinTheme = defaultPinTheme.copyWith(
      decoration: defaultPinTheme.decoration?.copyWith(
        border: Border.all(
          color: theme.primaryColor,
          width: 1.5,
        ),
      ),
    );

    final submittedPinTheme = defaultPinTheme.copyWith(
      decoration: defaultPinTheme.decoration?.copyWith(
        border: Border.all(
          color: theme.primaryColor.withOpacity(0.2),
        ),
      ),
    );

    final errorPinTheme = defaultPinTheme.copyWith(
      decoration: defaultPinTheme.decoration?.copyWith(
        border: Border.all(
          color: Colors.red,
          width: 1.5,
        ),
      ),
    );

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(Icons.message, size: 80.w, color: theme.primaryColor),
          SizedBox(height: 24.h),
          Text(
            'Verify OTP',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 12.h),
          Text(
            'Enter the 6-digit OTP sent to\n${widget.contactNo}',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 40.h),
          Pinput(
            length: 6,
            controller: _pinController,
            focusNode: _focusNode,
            enabled: !widget.isLoading,
            // Only use SMS retriever on Android, iOS will use native autofill
            smsRetriever: Platform.isAndroid ? smsRetriever : null,
            // Enable iOS autofill
            autofillHints: Platform.isIOS ? const [AutofillHints.oneTimeCode] : null,
            defaultPinTheme: defaultPinTheme,
            focusedPinTheme: focusedPinTheme,
            submittedPinTheme: submittedPinTheme,
            errorPinTheme: errorPinTheme,
            pinputAutovalidateMode: PinputAutovalidateMode.onSubmit,
            showCursor: true,
            cursor: Container(
              width: 2,
              height: 24.h,
              color: theme.primaryColor,
            ),
            onCompleted: (pin) {
              // Auto-verify when all 6 digits are entered
              _verifyOtp();
            },
            hapticFeedbackType: HapticFeedbackType.lightImpact,
          ),
          SizedBox(height: 24.h),
          _buildResendButton(theme),
          SizedBox(height: 32.h),
          AuthActionButton(
            isLoading: _isVerifying || widget.isLoading,
            text: 'Verify OTP',
            onPressed: (_isVerifying || widget.isLoading) ? null : _verifyOtp,
          ),
        ],
      ),
    );
  }

  Widget _buildResendButton(ThemeData theme) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Didn\'t receive OTP? ',
          style: theme.textTheme.bodyMedium?.copyWith(color: Colors.grey[600]),
        ),
        if (_canResend)
          TextButton(
            onPressed: widget.isLoading ? null : _resendOtp,
            child: const Text('Resend'),
          )
        else
          Text(
            'Resend in ${_formatTime(_remainingSeconds)}',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.grey[600],
              fontWeight: FontWeight.bold,
            ),
          ),
      ],
    );
  }

  String _formatTime(int seconds) {
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  Future<void> _verifyOtp() async {
    if (_pinController.text.length != 6) {
      if (mounted) {
        showCustomSnackbar(
          context,
          title: 'Empty',
          subtitle: 'Fill all OTP fields',
          bgColor: Colors.red.shade900,
          icon: Icons.cancel_rounded,
        );
      }
      return;
    }

    if (!mounted) return;
    setState(() => _isVerifying = true);

    final success = await _service.verifyOtp(
      context: context,
      contactNo: widget.contactNo,
      otp: _pinController.text,
    );

    if (!mounted) return;
    setState(() => _isVerifying = false);

    if (success) {
      widget.onVerified();
    } else {
      // Clear OTP fields on error
      _pinController.clear();
      _focusNode.requestFocus();
    }
  }

  Future<void> _resendOtp() async {
    widget.onResendOtp();
    _startCooldown();

    // Clear OTP fields
    _pinController.clear();
    _focusNode.requestFocus();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('OTP resent successfully')),
      );
    }
  }
}

/// SMS Retriever implementation for Android using SmartAuth
class SmsRetrieverImpl implements SmsRetriever {
  const SmsRetrieverImpl(this.smartAuth);

  final SmartAuth smartAuth;

  @override
  Future<void> dispose() {
    return smartAuth.removeUserConsentApiListener();
  }

  @override
  Future<String?> getSmsCode() async {
    final res = await smartAuth.getSmsWithUserConsentApi();
    return res.data?.code;
  }

  @override
  bool get listenForMultipleSms => false;
}