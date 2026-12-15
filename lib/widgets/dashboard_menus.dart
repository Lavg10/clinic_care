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
    return SingleChildScrollView(
      child: Card(
        //surfaceTintColor: Color.fromRGBO(242, 242, 242, 1.0),
        color: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0.2,
        child: Padding(
          padding: EdgeInsets.all(4.0.w),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  CircularIconButton(
                    iconData: Icons.email_rounded,
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              ApplyLeave(employeeID: employeeID),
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
              SizedBox(height: 10.h),
            ],
          ),
        ),
      ),
    );
  }
}
