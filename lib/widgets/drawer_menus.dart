import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:clinic_care/services/constants.dart';

// Widget drawerMenu(IconData icon, String title, void Function()? onTap) {
//   return Column(
//     children: [
//       Card(
//         elevation: 0.2,
//         color: Colors.white,
//         child: ListTile(
//           leading: Icon(icon, color: ApiEndpoints.nccsColor,size: 16.w,),
//           title: Text(title.toUpperCase(),
//               style: TextStyle(
//                   color: Colors.grey.shade900,
//                   fontSize: 12.sp,
//                   fontWeight: FontWeight.bold)),
//           onTap: onTap,
//         ),
//       ),
//       Divider(
//         color: Colors.grey.shade50,
//         height: 5.h,
//       ),
//     ],
//   );
// }

///TODO: test widget

Widget drawerMenu(
  IconData icon,
  String title,
  void Function()? onTap, {
  Color backgroundColor = Colors.white,
  Color textColor = const Color.fromRGBO(33, 33, 33, 1.0),
  Color iconColor = ApiEndpoints.nccsColor,
  Color dividerColor = const Color.fromRGBO(245, 245, 245, 1.0),
}) {
  return Column(
    children: [
      Card(
        elevation: 0,
        color: backgroundColor,
        child: ListTile(
          leading: Icon(icon, color: iconColor, size: 16.w),
          title: Text(
            title.toUpperCase(),
            style: TextStyle(
              color: textColor,
              fontSize: 12.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
          onTap: onTap,
        ),
      ),
      Divider(
        color: dividerColor,
        height: 5.h,
      ),
    ],
  );
}
