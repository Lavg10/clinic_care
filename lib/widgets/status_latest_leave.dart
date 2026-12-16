import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:intl/intl.dart';
import 'package:clinic_care/provider/login_provider.dart';
import 'package:clinic_care/screens/history.dart';
import 'package:clinic_care/services/constants.dart';
import 'package:clinic_care/widgets/no_internet.dart';
import 'package:clinic_care/widgets/shimmer.dart';
import 'package:nepali_utils/nepali_utils.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'package:shimmer/shimmer.dart';

class LatestLeave extends StatefulWidget {
  const LatestLeave({super.key});

  @override
  State<LatestLeave> createState() => LatestLeaveState();
}

class LatestLeaveState extends State<LatestLeave> {
  late Future<Map<String, dynamic>> leaveData;

  @override
  void initState() {
    super.initState();
    leaveData = fetchLeaveData();
  }

  Future<void> refreshData() async {
    if (!mounted) return;
    setState(() {
      leaveData = fetchLeaveData();
    });
  }

  Future<Map<String, dynamic>> fetchLeaveData() async {
    print('leave data refresh');
    try {
      print('leave data refresh');
      final authProvider = Provider.of<LoginProvider>(context, listen: false);
      final token = authProvider.token;

      if (token == null) {
        throw Exception('Error: Bearer token is null.');
      }

      final response = await http.get(
        Uri.parse(
          '${ApiEndpoints.baseUrl}${ApiEndpoints.smallApiV1}${ApiEndpoints.latestLeaveLog}',
        ),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': token,
        },
      );
      print(response.body);

      if (response.statusCode == 200) {
        return json.decode(response.body) as Map<String, dynamic>;
      } else {
        throw Exception(
            'Failed to load leave data. Status code: ${response.statusCode}');
      }
    } catch (e) {
      // You can also log the error or use a logger
      print('Error fetching leave data: $e');
      rethrow; // optionally rethrow if you want to handle it elsewhere
    }
  }



  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: leaveData,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LatestLeaveShimmer();
        } else if (snapshot.hasError) {
          return const SizedBox.shrink(); // Renders nothing
        } else {
          final leave = snapshot.data!;
          final startDateRaw = leave['start_date'];
          final endDateRaw = leave['end_date'];
          final status = leave['status'] ?? 'N/A';
          final reason = leave['leave_type'] ?? 'N/A';
          final days = leave['total_days'] ?? 'N/A';

          String dateDisplay;
          if (startDateRaw == endDateRaw || endDateRaw == null) {
            dateDisplay = formatDate(startDateRaw);
          } else {
            dateDisplay =
                '${formatDate(startDateRaw)} - ${formatDate(endDateRaw)}';
          }
          return Card(
            color: Colors.white,
            surfaceTintColor: Colors.white,
            elevation: 0,
            margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14.r),
              side: BorderSide(color: Colors.grey.shade200),
            ),
            child: ListTile(
              contentPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 4.h),
              title: Text(
                formatDays(days),
                style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade600),
              ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dateDisplay,
                      style: TextStyle(
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w700,
                          color: Colors.black87),
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      reason,
                      style: TextStyle(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w500,
                          color: Colors.grey.shade700),
                    ),
                  ],
                ),
                trailing: Container(
                  padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
                  decoration: BoxDecoration(
                    color: getStatusColor(status).withAlpha(22),
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                  child: Text(
                    status,
                    style: TextStyle(
                      color: getStatusColor(status),
                      fontWeight: FontWeight.w600,
                      fontSize: 12.sp,
                    ),
                  ),
                ),
              ),
            );
        }
      },
    );
  }
}

String formatDays(dynamic dayValue) {
  if (dayValue == null) return 'N/A';

  final dayDouble = double.tryParse(dayValue.toString());
  if (dayDouble == null) return 'N/A';

  if (dayDouble == 0.5) {
    return 'Half Day Application';
  } else if (dayDouble == 1) {
    return 'Full Day Application';
  } else {
    final isWhole = dayDouble == dayDouble.floorToDouble();
    final formatted =
    isWhole ? dayDouble.toInt().toString() : dayDouble.toString();
    return '$formatted Days Application';
  }
}



String formatDateYear(String? dateStr) {
  if (dateStr == null) return 'N/A';
  try {
    final date = DateTime.parse(dateStr);
    final nepaliDate = date.toNepaliDateTime();
    final day = nepaliDate.day.toString().padLeft(2, '0');
    final nepaliMonth = nepaliDate.month;
    final year = nepaliDate.year; // Fix: extract year from nepaliDate

    const nepaliMonths = [
      'Baishak',
      'Jestha',
      'Ashadh',
      'Shrawan',
      'Bhadra',
      'Ashwin',
      'Kartik',
      'Mangsir',
      'Poush',
      'Magh',
      'Falgun',
      'Chaitra'
    ];

    return '$day ${nepaliMonths[nepaliMonth - 1]}, $year';
  } catch (e) {
    return 'Invalid Date';
  }
}

String formatDate(String? dateStr) {
  if (dateStr == null) return 'N/A';
  try {
    final date = DateTime.parse(dateStr);
    final nepaliDate = date.toNepaliDateTime();

    final englishDay = DateFormat('EEE').format(date);
    final day = nepaliDate.day.toString().padLeft(2, '0');
    final nepaliMonth = nepaliDate.month;

    const nepaliMonths = [
      'Baishak',
      'Jestha',
      'Ashadh',
      'Shrawan',
      'Bhadra',
      'Ashwin',
      'Kartik',
      'Mangsir',
      'Poush',
      'Magh',
      'Falgun',
      'Chaitra'
    ];

    return '$englishDay, $day ${nepaliMonths[nepaliMonth - 1]}';
  } catch (e) {
    return 'Invalid Date';
  }
}

String formatDateOrdinal(String? dateStr) {
  if (dateStr == null) return 'N/A';

  try {
    final date = DateTime.parse(dateStr);
    final nepaliDate = date.toNepaliDateTime();
    final int dayNum = nepaliDate.day;

    String suffix = 'th';
    if (![11, 12, 13].contains(dayNum % 100)) {
      switch (dayNum % 10) {
        case 1:
          suffix = 'st';
          break;
        case 2:
          suffix = 'nd';
          break;
        case 3:
          suffix = 'rd';
          break;
      }
    }

    final String weekday = DateFormat('EEEE').format(date);
    return '$dayNum$suffix, $weekday';
  } catch (_) {
    return 'Invalid Date';
  }
}
