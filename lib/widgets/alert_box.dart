import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class CustomAlertDialog extends StatelessWidget {
  final String alertText;
  final String alertContent;
  final Function onYesPressed;

  const CustomAlertDialog(
      {super.key,
      required this.alertText,
      required this.onYesPressed,
      required this.alertContent});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Stack(
        children: [
          Positioned.fill(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 5.0, sigmaY: 5.0),
              child: Container(
                color: const Color.fromARGB(0, 0, 0, 0),
              ),
            ),
          ),
          CupertinoAlertDialog(
            title: Center(
                child: Padding(
              padding: EdgeInsets.all(8.0.w),
              child: Text(
                alertText,
                style: TextStyle(fontSize: 14.sp, letterSpacing: 0.1.w),
              ),
            )),
            content: Text(
              alertContent,
              style: TextStyle(fontSize: 12.sp, letterSpacing: 0.2.w),
            ),
            actions: <Widget>[
              CupertinoDialogAction(
                child: Text(
                  "Yes",
                  style: TextStyle(
                    color: Colors.green,
                    fontSize: 14.sp,
                  ),
                ),
                onPressed: () {
                  Navigator.of(context).pop();
                  onYesPressed();
                },
              ),
              CupertinoDialogAction(
                child: Text(
                  "No",
                  style: TextStyle(
                    color: Colors.red,
                    fontSize: 14.sp,
                  ),
                ),
                onPressed: () {
                  Navigator.of(context).pop();
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// style: TextStyle(
// color: Colors.green.shade900,
// ),
