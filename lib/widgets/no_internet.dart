import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lottie/lottie.dart';

class LottieNoInternetWidget extends StatelessWidget {
  final String animationPath;
  final double width;
  final double height;
  final bool repeat;

  const LottieNoInternetWidget({
    super.key,
    required this.animationPath,
    this.width = 400,
    this.height = 150,
    this.repeat = true,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Lottie.asset(
            'assets/$animationPath',
            width: width.w,
            height: height.h,
            repeat: repeat,
            fit: BoxFit.contain,
          ),
          Padding(
            padding: EdgeInsets.all(8.0.w),
            child: Text(
              'Oops!',
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18.sp,
                  color: Colors.grey.shade600),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(2.0.w),
            child: Text(
              'There is no Internet Connection',
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14.sp,
                  color: Colors.grey.shade600),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(2.0.w),
            child: Text(
              'Please check your Internet Connection',
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14.sp,
                  color: Colors.grey.shade600),
            ),
          )
        ],
      ),
    );
  }
}

class LottieNoDataWidget extends StatelessWidget {
  final String animationPath;
  final double width;
  final double height;
  final bool repeat;

  const LottieNoDataWidget({
    super.key,
    required this.animationPath,
    this.width = 400,
    this.height = 150,
    this.repeat = false,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Lottie.asset(
            'assets/$animationPath',
            width: width.w,
            height: height.h,
            repeat: repeat,
            fit: BoxFit.contain,
          ),
          Padding(
            padding: EdgeInsets.all(8.0.w),
            child: Text(
              'Empty!',
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18.sp,
                  color: Colors.grey.shade600),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(2.0.w),
            child: Text(
              'There is no data available.',
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14.sp,
                  color: Colors.grey.shade600),
            ),
          ),
        ],
      ),
    );
  }
}

class LottieErrorWidget extends StatelessWidget {
  final String animationPath;
  final double width;
  final double height;
  final bool repeat;

  const LottieErrorWidget({
    super.key,
    required this.animationPath,
    this.width = 400,
    this.height = 150,
    this.repeat = true,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Lottie.asset(
            'assets/$animationPath',
            width: width.w,
            height: height.h,
            repeat: repeat,
            fit: BoxFit.contain,
          ),
          Padding(
            padding: EdgeInsets.all(8.0.w),
            child: Text(
              'Error!',
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18.sp,
                  color: Colors.grey.shade600),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(2.0.w),
            child: Text(
              'There is Server Traffic',
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14.sp,
                  color: Colors.grey.shade600),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(2.0.w),
            child: Text(
              'Please Restart or Login Again.',
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14.sp,
                  color: Colors.grey.shade600),
            ),
          )
        ],
      ),
    );
  }
}

class LottieUploadFile extends StatelessWidget {
  final String animationPath;
  final double width;
  final double height;
  final bool repeat;

  const LottieUploadFile({
    super.key,
    required this.animationPath,
    this.width = 400,
    this.height = 200,
    this.repeat = true,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Lottie.asset(
            'assets/$animationPath',
            width: width.w,
            height: height.h,
            repeat: repeat,
            fit: BoxFit.contain,
          ),
          Padding(
            padding: EdgeInsets.all(2.0.w),
            child: Text(
              'Please select a file less than 10MB to upload.',
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14.sp,
                  color: Colors.grey.shade600),
            ),
          ),
        ],
      ),
    );
  }
}
