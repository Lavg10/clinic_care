import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:clinic_care/screens/admin_attendance_request.dart';
import 'package:clinic_care/screens/admin_leave_request.dart';
import 'package:clinic_care/screens/dashboard.dart';
import 'package:clinic_care/screens/maintenance.dart';
import 'package:clinic_care/widgets/appbar.dart';
import 'package:clinic_care/widgets/dashboard_circular_menu.dart';

class AdminOption extends StatefulWidget {
  const AdminOption({super.key});

  @override
  State<AdminOption> createState() => _AdminOptionState();
}

class _AdminOptionState extends State<AdminOption> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const CustomAppBar(
        titleText: 'Menu',
        showLeadingIcon: true,
      ),
      body: SingleChildScrollView(
        child: Card(
          color: Colors.white,
          elevation: 0.2,
          child: Padding(
            padding: EdgeInsets.all(4.0.w),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    CircularIconButton(
                      iconData: Icons.beach_access_rounded,
                      onPressed: () {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const EmployeeLeaveRequest(),
                          ),
                        );
                      },
                      buttonText: 'Leave',
                    ),
                    CircularIconButton(
                       iconData: Icons.fingerprint_rounded,
                      onPressed: () {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                const EmployeeAttendanceRequest(),
                          ),
                        );
                      },
                      buttonText: 'Attendance',
                    ),

                    ///TODO: Add the AdminTimeLogs screen
                    CircularIconButton(
                       iconData: Icons.access_time_rounded,
                      iconSize: 24.sp,
                      onPressed: () {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            // builder: (context) => kDebugMode ?const AdminTimeLogs() : Maintenance(),
                            builder: (context) => const Maintenance(titleText: 'Logs',),
                          ),
                        );
                      },
                      buttonText: 'Logs',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
