import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

Widget drawerDetails(IconData icon, String title, String trailing) {
  return ListTile(
    dense: true, // Reduces vertical space
    visualDensity: const VisualDensity(vertical: -2),
    leading: Icon(
      icon,
      color: Colors.white,
      size: 16.w,
    ),
    title: SizedBox(
      width: 100.w,
      child: Text(trailing,
          style: TextStyle(
            // color: Colors.grey.shade900,
            color: Colors.white,
            fontSize: 12.sp,
          )),
    ),
  );
}
