import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';  // Import screen util package

class CustomSnackbar extends StatelessWidget {
  final String title;
  final String subtitle;
  final Color bgColor;
  final IconData icon;

  const CustomSnackbar({
    super.key,
    required this.title,
    required this.subtitle,
    required this.bgColor,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(16.w),  // Make padding responsive
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10.r),  // Make border radius responsive
      ),
      child: Row(
        children: [
          Image.asset(
            'assets/nccs_logo.png',
            width: 100.w,  // Make image width responsive
            height: 50.h,  // Make image height responsive
          ),
          SizedBox(width: 16.w),  // Make spacing responsive
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.only(bottom: 8.h),  // Make bottom padding responsive
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 14.sp,  // Use sp for scalable text size
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      Icon(
                        icon,
                        size: 22.sp,  // Use sp for icon size if needed
                        color: Colors.white,
                      ),
                    ],
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12.sp,  // Use sp for scalable text size
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

void showCustomSnackbar(
    BuildContext context, {
      required String title,
      required String subtitle,
      required Color bgColor,
      required IconData icon,
    }) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: CustomSnackbar(
        title: title,
        subtitle: subtitle,
        bgColor: bgColor,
        icon: icon,
      ),
      backgroundColor: Colors.transparent,
      duration: const Duration(milliseconds: 1500),
      elevation: 0,
      behavior: SnackBarBehavior.floating,
    ),
  );
}
