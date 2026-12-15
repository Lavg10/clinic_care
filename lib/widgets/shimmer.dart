import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shimmer/shimmer.dart';

class DonutChartShimmer extends StatelessWidget {
  const DonutChartShimmer({super.key});
  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: const Color(0xffEAEBEB).withValues(alpha: 0.9),
      highlightColor: const Color(0xffF8F8F8),
      child: Row(
        children: [
          // Donut Placeholder (flex: 2)
          Expanded(
            flex: 2,
            child: Container(
              width: 200.w,
              height: 110.h,
              margin: EdgeInsets.all(16.w),
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
              ),
            ),
          ),
          // Lines Placeholder (flex: 3)
          Expanded(
            flex: 1,
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 16.h, horizontal: 8.w),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: List.generate(4, (index) {
                  return Container(
                    height: 10.h,
                    width: double.infinity,
                    margin: EdgeInsets.symmetric(vertical: 6.h),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class LatestLeaveShimmer extends StatelessWidget {
  const LatestLeaveShimmer({super.key});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(8.0.w),
      child: Card(
        color: Colors.white,
        surfaceTintColor: const Color.fromRGBO(242, 242, 242, 1.0),
        elevation: 0.2,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Shimmer.fromColors(
              baseColor: const Color(0xffEAEBEB).withValues(alpha: 0.9),
              highlightColor: const Color(0xffF8F8F8),
              child: Padding(
                padding: EdgeInsets.all(8.0.w),
                child: Container(
                  width: 120.w,
                  height: 14.h,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8.0.r),
                  ),
                ),
              ),
            ),
            // Shimmer Effect for the Subtitle
            Shimmer.fromColors(
              baseColor: const Color(0xffEAEBEB).withValues(alpha: 0.9),
              highlightColor: const Color(0xffF8F8F8),
              child: Padding(
                padding: EdgeInsets.fromLTRB(8.0.w, 4.0.h, 8.0.w, 4.0.h),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      width: 160.w,
                      height: 16.h,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8.0.r),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.only(right: 8.0.w),
                      child: Container(
                        width: 64.w,
                        height: 24.h,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8.0.r),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Shimmer.fromColors(
              baseColor: const Color(0xffEAEBEB).withValues(alpha: 0.9),
              highlightColor: const Color(0xffF8F8F8),
              child: Padding(
                padding: EdgeInsets.fromLTRB(8.0.w, 4.0.h, 8.0.w, 8.0.h),
                child: Container(
                  width: 70.w,
                  height: 14.h,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8.0.r),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget buildShimmerHeader() {
  return Container(
    width: double.infinity,
    decoration: BoxDecoration(
      color: Colors.grey.shade300,
      borderRadius: BorderRadius.circular(8.0.r),
    ),
    padding: EdgeInsets.symmetric(vertical: 16.h, horizontal: 16.w),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Shimmer.fromColors(
          baseColor: Colors.grey.shade200,
          highlightColor: Colors.white,
          child: CircleAvatar(
            radius: 40.r,
            backgroundColor: Colors.grey,
          ),
        ),
        SizedBox(height: 12.h),
        Shimmer.fromColors(
          baseColor: Colors.grey.shade200,
          highlightColor: Colors.white,
          child: Container(
            height: 24.h,
            width: 120.w,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8.0.r),
            ),
          ),
        ),
        SizedBox(height: 12.h),
        ...List.generate(5, (index) {
          return Padding(
            padding: EdgeInsets.symmetric(vertical: 8.h),
            child: Shimmer.fromColors(
              baseColor: Colors.grey.shade200,
              highlightColor: Colors.white,
              child: Container(
                height: 20.h,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8.0.r),
                ),
              ),
            ),
          );
        }),
      ],
    ),
  );
}
