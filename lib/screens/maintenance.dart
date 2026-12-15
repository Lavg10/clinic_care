import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:clinic_care/screens/dashboard.dart';
import 'package:clinic_care/widgets/appbar.dart';
import 'package:lottie/lottie.dart';

class Maintenance extends StatelessWidget {
  final String titleText;

  const Maintenance({super.key, required this.titleText});

  @override
  Widget build(BuildContext context) {
    return  Scaffold(
      backgroundColor: Colors.white,
      appBar:CustomAppBar(
        titleText: titleText,
        showLeadingIcon: true,
        // onLeadingIconPressed: () {
        //   Navigator.pushAndRemoveUntil(
        //     context,
        //     MaterialPageRoute(builder: (context) => const Dashboard()),
        //         (Route<dynamic> route) => false,
        //   );
        // },
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Lottie.asset(
              'assets/under_maintenance.json',
              width: 400.w,
              height: 150.h,
              repeat: true,
              fit: BoxFit.contain,
            ),
            Padding(
              padding: EdgeInsets.all(8.0.w),
              child: Text('Ohno!',style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18.sp,
                  color: Colors.black
              ),),
            ),
            Padding(
              padding: EdgeInsets.all(2.0.w),
              child: Text('This page is Under Maintenance.',style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14.sp,
                  color: Colors.black
              ),),
            ),
            Padding(
              padding: EdgeInsets.all(2.0.w),
              child: Text('Try Again Later.',style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14.sp,
                  color: Colors.black
              ),),
            )
          ],
        ),
      ),
    );
  }
}
