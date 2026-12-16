import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class CircularIconButton extends StatelessWidget {
  final IconData iconData;
  final String buttonText;
  final VoidCallback onPressed;
  final double? iconSize;

  const CircularIconButton({
    super.key,
    required this.iconData,
    required this.buttonText,
    required this.onPressed,
    this.iconSize,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(12.r),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52.w,
              height: 52.w,
              decoration: BoxDecoration(
                color: const Color.fromRGBO(155, 102, 252, 1.0).withAlpha(28),
                borderRadius: BorderRadius.circular(16.r),
              ),
              alignment: Alignment.center,
              child: Icon(
                iconData,
                size: iconSize ?? 24.sp,
                color: const Color.fromRGBO(155, 102, 252, 1.0),
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              buttonText,
              style: TextStyle(
                color: const Color(0xFF374151),
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}