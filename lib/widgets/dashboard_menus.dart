import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:clinic_care/screens/apply.dart';
import 'package:clinic_care/screens/calendar.dart';
import 'package:clinic_care/screens/history.dart';
import 'package:clinic_care/widgets/dashboard_circular_menu.dart';

class DashMenu extends StatelessWidget {
  final String employeeID;
  const DashMenu({super.key, required this.employeeID});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      surfaceTintColor: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14.r),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 14.h),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            CircularIconButton(
              iconData: Icons.add_circle_outline_rounded,
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ApplyLeave(employeeID: employeeID),
                  ),
                );
              },
              buttonText: 'Apply',
            ),
            CircularIconButton(
              iconData: Icons.history_rounded,
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const HistoryLeave(),
                  ),
                );
              },
              buttonText: 'History',
            ),
            CircularIconButton(
              iconData: Icons.calendar_month_rounded,
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const Calendar(),
                  ),
                );
              },
              buttonText: 'Calendar',
            ),
          ],
        ),
      ),
    );
  }
}
