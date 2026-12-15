import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:clinic_care/widgets/custom_button.dart';
import 'package:flutter/foundation.dart';

class EnterContactStep extends StatefulWidget {
  final bool isLoading;
  final Function(String) onSubmit;

  const EnterContactStep({
    super.key,
    required this.isLoading,
    required this.onSubmit,
  });

  @override
  State<EnterContactStep> createState() => _EnterContactStepState();
}

class _EnterContactStepState extends State<EnterContactStep> {
  final _formKey = GlobalKey<FormState>();
  final _controller =
      TextEditingController(text: kDebugMode ? '9825179357' : '');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(
            Icons.lock_reset,
            size: 80.w,
            color: theme.primaryColor,
          ),
          SizedBox(height: 24.h),
          Text(
            'Forgot Your Password?',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 12.h),
          Text(
            'Enter your contact number and we\'ll send you an OTP to reset your password.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 40.h),
          TextFormField(
            enabled: !widget.isLoading,
            controller: _controller,
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(10),
            ],
            decoration: InputDecoration(
              labelText: 'Contact Number',
              hintText: 'Enter 10-digit mobile number',
              prefixIcon: const Icon(Icons.phone),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.r),
              ),
              filled: true,
              fillColor: Colors.grey[50],
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Contact number is required';
              }
              if (value.trim().length != 10) {
                return 'Please enter a valid 10-digit number';
              }
              return null;
            },
          ),
          SizedBox(height: 32.h),
          AuthActionButton(
            isLoading: widget.isLoading,
            text: 'Send OTP',
            onPressed: widget.isLoading
                ? null
                : () {
                    if (_formKey.currentState!.validate()) {
                      widget.onSubmit(_controller.text.trim());
                    }
                  },
          ),
        ],
      ),
    );
  }
}
