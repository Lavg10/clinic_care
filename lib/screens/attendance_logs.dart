import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:http/http.dart' as http;
import 'package:clinic_care/provider/login_provider.dart';
import 'package:clinic_care/screens/attendance_request.dart';
import 'package:clinic_care/screens/dashboard.dart';
import 'package:clinic_care/screens/history.dart';
import 'package:clinic_care/services/constants.dart';
import 'package:clinic_care/widgets/appbar.dart';
import 'package:clinic_care/widgets/no_internet.dart';
import 'package:clinic_care/widgets/progress_circle.dart';
import 'package:provider/provider.dart';

class AttendanceLogs extends StatefulWidget {
  const AttendanceLogs({Key? key}) : super(key: key);

  @override
  State<AttendanceLogs> createState() => _AttendanceLogsState();
}

class _AttendanceLogsState extends State<AttendanceLogs>
    with TickerProviderStateMixin {
  late TabController _monthTabController;
  late TabController _dayTabController;
  int selectedMonth = DateTime.now().month;
  int selectedDay = DateTime.now().day;
  String? errorMessage;
  bool isLoading = true;
  List<dynamic> attendanceLogs = [];

  @override
  void initState() {
    super.initState();
    _monthTabController =
        TabController(length: 12, vsync: this, initialIndex: selectedMonth - 1);
    _dayTabController = TabController(
        length: getDaysInMonth(selectedMonth),
        vsync: this,
        initialIndex: selectedDay - 1);
    _fetchAttendanceData();
  }

  @override
  void dispose() {
    _monthTabController.dispose();
    _dayTabController.dispose();
    super.dispose();
  }

  int getDaysInMonth(int month) {
    final now = DateTime.now();
    DateTime firstDayOfNextMonth = DateTime(now.year, month + 1, 1);
    return firstDayOfNextMonth.subtract(const Duration(days: 1)).day;
  }

  String getMonthName(int index) {
    const months = [
      'JAN',
      'FEB',
      'MAR',
      'APR',
      'MAY',
      'JUN',
      'JUL',
      'AUG',
      'SEP',
      'OCT',
      'NOV',
      'DEC'
    ];
    return months[index];
  }

  Future<void> _fetchAttendanceData() async {
    // final formattedDate =
    //     '${DateTime.now().year}-${selectedMonth.toString().padLeft(2, '0')}-${selectedDay.toString().padLeft(2, '0')}';
    final url =
        '${ApiEndpoints.baseUrl}${ApiEndpoints.smallApiV1}${ApiEndpoints.attendanceLog}';
    final authProvider = Provider.of<LoginProvider>(context, listen: false);
    final token = authProvider.token;
    debugPrint('URL: $url');
    if (mounted) {
      setState(() {
        isLoading = true;
      });
    }

    try {
      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Authorization': '$token',
        },
      );
      debugPrint('Response Status: ${response.statusCode}');
      debugPrint('Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        DateTime selectedDateTime =
            DateTime(DateTime.now().year, selectedMonth, selectedDay);

        // Parse response and store matching logs
        List<dynamic> filteredLogs = [];
        for (var log in data) {
          DateTime logDateTime = DateTime.parse(log['logged_date']);
          if (logDateTime.year == selectedDateTime.year &&
              logDateTime.month == selectedDateTime.month &&
              logDateTime.day == selectedDateTime.day) {
            filteredLogs.add(log); // Store matching logs
          }
        }

        debugPrint('Filtered Logs Count: ${filteredLogs.length}');
        if (mounted) {
          setState(() {
            isLoading = false;
            errorMessage = filteredLogs.isEmpty ? 'No data available' : null;
            attendanceLogs = filteredLogs;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            errorMessage = 'Failed to load data';
            isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          errorMessage = 'Error occurred: $e';
          isLoading = false;
        });
      }
    }
  }

  void _onMonthChanged(int index) {
    setState(() {
      selectedMonth = index + 1;
      int maxDays = getDaysInMonth(selectedMonth);
      if (selectedDay > maxDays) {
        errorMessage = "Date Exceeds for this Month";
        selectedDay = maxDays;
      } else {
        errorMessage = null;
      }
      _dayTabController.dispose(); // Dispose previous controller
      _dayTabController = TabController(
        length: maxDays,
        vsync: this,
        initialIndex: selectedDay - 1,
      );
      _fetchAttendanceData();
    });
  }

  void _onDayChanged(int index) {
    setState(() {
      selectedDay = index + 1;
      errorMessage = null;
      _fetchAttendanceData();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(
        titleText: 'Logs',
        showLeadingIcon: true,
        showLogIcon: true,
        logIcon: CupertinoIcons.hand_draw_fill,
        onLogIconPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const AttendanceRequest(),
            ),
          );
        },
      ),
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // Month TabBar
          Container(
            constraints: BoxConstraints.expand(height: 50.h),
            color: Colors.grey.shade50,
            child: TabBar(
              tabAlignment: TabAlignment.start,
              controller: _monthTabController,
              indicatorColor: ApiEndpoints.nccsColor,
              labelColor: ApiEndpoints.nccsColor,
              isScrollable: true,
              tabs: List.generate(12, (index) {
                return Tab(
                  child: Text(
                    getMonthName(index),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5.sp,
                      fontSize: 14.sp,
                    ),
                  ),
                );
              }),
              onTap: _onMonthChanged,
            ),
          ),

          Expanded(
            child: Column(
              children: [
                Container(
                  constraints: BoxConstraints.expand(height: 50.h),
                  color: Colors.grey.shade50,
                  child: TabBar(
                    tabAlignment: TabAlignment.start,
                    controller: _dayTabController,
                    isScrollable: true,
                    indicatorColor: ApiEndpoints.nccsColor,
                    labelColor: Colors.black,
                    tabs: List.generate(getDaysInMonth(selectedMonth), (index) {
                      return Tab(
                        child: Text(
                          (index + 1).toString().padLeft(2, '0'),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14.sp,
                            letterSpacing: 1.2.w,
                          ),
                        ),
                      );
                    }),
                    onTap: _onDayChanged,
                  ),
                ),
                Expanded(
                  child: Center(
                    child: isLoading
                        ? const ProgressCircle()
                        : errorMessage != null
                            ? const Center(
                                child: LottieNoDataWidget(
                                    animationPath: "no_data.json"))
                            : attendanceLogs.isNotEmpty
                                ? ListView.builder(
                                    itemCount: attendanceLogs.length,
                                    itemBuilder: (context, index) {
                                      var log = attendanceLogs[index];
                                      String logTime = log['logged_time'];
                                      String formattedTime =
                                          logTime.substring(0, 5);
                                      return Padding(
                                        padding: EdgeInsets.fromLTRB(
                                            12.w, 8.h, 12.w, 8.h),
                                        child: Column(
                                          children: [
                                            ListTile(
                                              title: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Row(
                                                    children: [
                                                      Icon(
                                                        Icons.access_time,
                                                        size: 18.w,
                                                        color: Colors
                                                            .grey.shade600,
                                                      ),
                                                      SizedBox(width: 8.w),
                                                      Text(
                                                        formattedTime,
                                                        style: TextStyle(
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            fontSize: 14.sp),
                                                      ),
                                                      SizedBox(width: 8.w),
                                                      if (log['request_status'] !=
                                                              null &&
                                                          log['request_status']
                                                              .isNotEmpty)
                                                        Padding(
                                                          padding:
                                                              const EdgeInsets
                                                                  .only(
                                                                  left: 12.0),
                                                          child: Container(
                                                            padding: EdgeInsets
                                                                .symmetric(
                                                                    horizontal:
                                                                        12.w,
                                                                    vertical:
                                                                        6.h),
                                                            decoration:
                                                                BoxDecoration(
                                                              color: getStatusColor(log[
                                                                      'request_status'])
                                                                  .withAlpha(
                                                                      25),
                                                              borderRadius:
                                                                  BorderRadius
                                                                      .circular(
                                                                          12.r),
                                                            ),
                                                            child: Text(
                                                              log['request_status'] ??
                                                                  '',
                                                              style: TextStyle(
                                                                color: getStatusColor(
                                                                    log['request_status']),
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w600,
                                                                fontSize: 14.sp,
                                                              ),
                                                            ),
                                                          ),
                                                        ),
                                                    ],
                                                  ),
                                                  SizedBox(height: 4.h),
                                                  if (log['comment'] != null &&
                                                      log['comment'].isNotEmpty)
                                                    Padding(
                                                      padding:
                                                          const EdgeInsets.only(
                                                              left: 12.0),
                                                      child: Text(
                                                        log['comment'] ?? '',
                                                        style: TextStyle(
                                                          fontWeight:
                                                              FontWeight.w400,
                                                          fontSize: 12.sp,
                                                        ),
                                                        softWrap: true,
                                                      ),
                                                    ),
                                                ],
                                              ),
                                              trailing: Text(
                                                (log['status']?.toUpperCase() ??
                                                    'Unknown'),
                                                style: TextStyle(
                                                  fontSize: 14.sp,
                                                  fontWeight: FontWeight.bold,
                                                  color: log['status'] == 'In'
                                                      ? Colors.green
                                                      : Colors.red,
                                                ),
                                              ),
                                            ),
                                            Divider(
                                                height: 2,
                                                thickness: 1,
                                                color: Colors.grey.shade100),
                                          ],
                                        ),
                                      );
                                    },
                                  )
                                : const Center(
                                    child: LottieNoDataWidget(
                                        animationPath: "no_data.json")),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
