import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:clinic_care/services/constants.dart';

class AuthActionButton extends StatelessWidget {
  final bool isLoading;
  final String text;
  final VoidCallback? onPressed;

  const AuthActionButton({
    super.key,
    required this.isLoading,
    required this.text,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Padding(
        padding: EdgeInsets.only(top: 10.w),
        child: SpinKitCircle(
          color: ApiEndpoints.nccsColor,
          size: 40.w,
        ),
      );
    }

    return Container(
      margin: EdgeInsets.all(10.w),
      padding: EdgeInsets.symmetric(horizontal: 5.w),
      height: 48.h,
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: ApiEndpoints.nccsColor,
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(5.r),
          ),
        ),
        child: Text(
          text.toUpperCase(),
          style: TextStyle(
            color: Colors.white,
            letterSpacing: 1.sp,
            fontSize: 16.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
