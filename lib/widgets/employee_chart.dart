import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:clinic_care/provider/login_provider.dart';
import 'package:clinic_care/services/constants.dart';
import 'package:clinic_care/widgets/shimmer.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;

class EmployeeChartWidget extends StatefulWidget {
  const EmployeeChartWidget({super.key});

  @override
  EmployeeChartWidgetState createState() => EmployeeChartWidgetState();
}

class EmployeeChartWidgetState extends State<EmployeeChartWidget> {
  late Future<Map<String, dynamic>> _chartDataFuture;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _chartDataFuture = fetchChartData();
  }

  Future<void> refreshData() async {
    if (!mounted) return;
    setState(() {
      _chartDataFuture = fetchChartData();
    });
  }

  Future<Map<String, dynamic>> fetchChartData() async {
    try {
      debugPrint('Fetching chart data for employeeeessss...');

      final authProvider = Provider.of<LoginProvider>(context, listen: false);
      debugPrint('Auth token: ${authProvider.token}');

      final url = Uri.parse(
          '${ApiEndpoints.baseUrl}${ApiEndpoints.smallApiV1}${ApiEndpoints.attendanceChart}');
      debugPrint('Request URL: $url');

      final response = await http.get(
        url,
        headers: {
          'Authorization': authProvider.token ?? '',
          'Content-Type': 'application/json',
        },
      );

      debugPrint('Response status code: ${response.statusCode}');
      debugPrint('Response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        debugPrint('Decoded chart data: $data');
        return data;
      } else {
        throw Exception('Failed to load chart data: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Error fetching chart data: $e');
      throw Exception('An error occurred while fetching chart data');
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _chartDataFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const DonutChartShimmer();
        } else if (snapshot.hasError) {
          return const DonutChartShimmer();
          ;
        }

        final data = snapshot.data!;
        final int totalEmployees = data['total_employees_count'] ?? 0;
        final int presentCount = data['present_count'] ?? 0;
        // final int absentCount = 0;
        final int absentCount = data['absent_count'] ?? 0;
        final List<String> absentEmployees =
            (data['absent_employees'] as List? ?? []).map((e) {
          if (e is String) return e;
          if (e is Map) {
            return (e['employee_name'] ??
                    e['name'] ??
                    e['full_name'] ??
                    e['username'] ??
                    e['employee_id'] ??
                    e.toString())
                .toString();
          }
          return e.toString();
        }).toList();

        final double chartSize = 146.w;

        Widget pieChart = Column(
          children: [
            SizedBox(
              width: chartSize,
              height: chartSize,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  PieChart(
                    PieChartData(
                      sectionsSpace: 2,
                      centerSpaceRadius: 30.r,
                      sections: [
                        PieChartSectionData(
                          value: presentCount.toDouble(),
                          color: Colors.green,
                          title: '$presentCount',
                          radius: 40.r,
                          titleStyle: TextStyle(
                              fontSize: 10.sp,
                              color: Colors.white,
                              fontWeight: FontWeight.bold),
                        ),
                        if (absentCount > 0)
                          PieChartSectionData(
                            value: absentCount.toDouble(),
                            color: Colors.red,
                            title: '$absentCount',
                            radius: 40.r,
                            titleStyle: TextStyle(
                                fontSize: 10.sp,
                                color: Colors.white,
                                fontWeight: FontWeight.bold),
                          ),
                      ],
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$totalEmployees',
                        style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.bold,
                            color: Colors.black),
                      ),
                      Text(
                        'Total',
                        style: TextStyle(fontSize: 9.sp, color: Colors.grey.shade700),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Container(
                      width: 16.w,
                      height: 16.h,
                      color: Colors.green,
                    ),
                    SizedBox(width: 4.w),
                    Text('Present', style: TextStyle(fontSize: 10.sp)),
                  ],
                ),
                SizedBox(width: 20.w),
                if (absentCount > 0)
                  Row(
                    children: [
                      Container(
                        width: 16.w,
                        height: 16.h,
                        color: Colors.red,
                      ),
                      SizedBox(width: 4.w),
                      Text('Absent', style: TextStyle(fontSize: 10.sp)),
                    ],
                  ),
              ],
            ),
          ],
        );

        // if (absentCount == 0) {
        //   return Container(
        //     decoration: BoxDecoration(
        //       border: Border.all(color: Colors.grey.shade300),
        //       borderRadius: BorderRadius.circular(12.r),
        //     ),
        //     child: Padding(
        //       padding: EdgeInsets.all(8.0.w),
        //       child: pieChart,
        //     ),
        //   );
        // }

        return Container(
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(12.r),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.all(8.0.w),
                child: pieChart,
              ),
              SizedBox(width: 20.w),
              Expanded(
                child: Container(
                  height: chartSize.h,
                  padding: EdgeInsets.all(8.0.w),
                  child: Column(
                    children: [
                      Text(
                        'Absent Employees $absentCount',
                        style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.bold,
                            color: Colors.black),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 8.h),
                      Expanded(
                        child: absentCount == 0
                            ? Center(
                                child: Text(
                                  'No employee absent today',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12.sp,
                                    color: Colors.grey.shade700,
                                  ),
                                ),
                              )
                            : Scrollbar(
                                thumbVisibility: true,
                                controller: _scrollController,
                                child: ListView.builder(
                                  controller: _scrollController,
                                  itemCount: absentEmployees.length,
                                  itemBuilder: (context, index) {
                                    return Padding(
                                      padding:
                                          EdgeInsets.symmetric(vertical: 4.0.h),
                                      child: Row(
                                        children: [
                                          Icon(Icons.person,
                                              color: Colors.red, size: 14.w),
                                          SizedBox(width: 8.w),
                                          Expanded(
                                            child: Text(
                                              absentEmployees[index],
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(fontSize: 12.sp),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
