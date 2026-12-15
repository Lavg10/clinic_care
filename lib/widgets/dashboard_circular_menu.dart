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
    return GestureDetector(
      onTap: onPressed,
      child: Padding(
        padding: EdgeInsets.all(8.0.w),
        child: Column(
          children: [
            ClipOval(
              child: Card(
                color: const Color.fromRGBO(155, 102, 252, 1.0),
                elevation: 0.2,
                shape: const CircleBorder(),
                child: Container(
                  width: 50.w,
                  height: 50.w,
                  alignment: Alignment.center,
                  child: Icon(
                    iconData,
                    size: iconSize ?? 28.sp,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              buttonText,
              style: TextStyle(
                color: Colors.black,
                fontSize: 14.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}