import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:http/http.dart' as http;
import 'package:clinic_care/provider/login_provider.dart';
import 'package:clinic_care/screens/dashboard.dart';
import 'package:clinic_care/services/constants.dart';
import 'package:clinic_care/widgets/appbar.dart';
import 'package:clinic_care/widgets/no_internet.dart';
import 'package:clinic_care/widgets/progress_circle.dart';
import 'package:clinic_care/widgets/snackbar.dart';
import 'package:clinic_care/widgets/status_latest_leave.dart';
import 'package:nepali_utils/nepali_utils.dart';
import 'package:provider/provider.dart';
import 'login_screen.dart';

class HistoryLeave extends StatefulWidget {
  const HistoryLeave({super.key});

  @override
  State<HistoryLeave> createState() => _HistoryLeaveState();
}

class _HistoryLeaveState extends State<HistoryLeave>
    with SingleTickerProviderStateMixin {
  final List<String> months = [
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
  late String _selectedYear;
  late List<String> nepaliYears;
  late Future<List<Map<String, dynamic>>> leaveData;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    final NepaliDateTime currentNepaliDate = NepaliDateTime.now();
    _selectedYear = currentNepaliDate.year.toString();
    nepaliYears = [_selectedYear, (currentNepaliDate.year - 1).toString()];
    leaveData = fetchLeaveData();
    _tabController = TabController(length: months.length + 1, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  ///TODO: deleteReq function
  // Future<void> deleteReq(int id, BuildContext context) async {
  //   try {
  //     final authProvider = Provider.of<LoginProvider>(context, listen: false);
  //     final token = authProvider.token;
  //     final url = Uri.parse('https://your-api-endpoint');
  //
  //     final body = jsonEncode({'id': id});
  //
  //     final response = await http.post(
  //       url,
  //       headers: {
  //         'Authorization': 'Bearer $token',
  //         'Content-Type': 'application/json',
  //       },
  //       body: body,
  //     );
  //
  //     if (response.statusCode == 200) {
  //       if (mounted) {
  //         showCustomSnackbar(context,
  //             title: 'Successful',
  //             subtitle: 'Application deleted successfully.',
  //             bgColor: Colors.green.shade900,
  //             icon: Icons.delete_forever_outlined);
  //         setState(() {
  //           leaveData = fetchLeaveData();
  //         });
  //       }
  //     } else {
  //       if (mounted) {
  //         showCustomSnackbar(context,
  //             title: 'Error',
  //             subtitle: 'Try again.',
  //             bgColor: Colors.red.shade900,
  //             icon: Icons.cancel_rounded);
  //         setState(() {
  //           leaveData = fetchLeaveData();
  //         });
  //       }
  //     }
  //   } catch (e) {
  //     if (mounted) {
  //       showCustomSnackbar(context,
  //           title: 'Error',
  //           subtitle: 'Server 500 Error.',
  //           bgColor: Colors.red.shade900,
  //           icon: Icons.cancel_rounded);
  //       setState(() {
  //         leaveData = fetchLeaveData();
  //       });
  //     }
  //   }
  // }

  Future<List<Map<String, dynamic>>> fetchLeaveData() async {
    final authProvider = Provider.of<LoginProvider>(context, listen: false);
    final token = authProvider.token;

    if (token == null) {
      throw Exception('Error: Bearer token is null.');
    }
    debugPrint(
        '+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=');

    debugPrint(
        '+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=');
    debugPrint(
        '${ApiEndpoints.baseUrl}${ApiEndpoints.smallApiV1}${ApiEndpoints.yearlyLeaveLog}/$_selectedYear');
    debugPrint(
        '+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=');
    debugPrint(
        '+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=+=');

    final response = await http.get(
      Uri.parse(
          '${ApiEndpoints.baseUrl}${ApiEndpoints.smallApiV1}${ApiEndpoints.yearlyLeaveLog}/$_selectedYear'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': token,
      },
    );
    debugPrint('Token is : $token');
    debugPrint(response.body);
    if (response.statusCode == 401) {
      await context.read<LoginProvider>().logout();
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
      );
      showCustomSnackbar(context,
          title: 'Re:Login',
          subtitle: 'Session Expired.',
          bgColor: Colors.red.shade900,
          icon: Icons.cancel_rounded);
    }

    if (response.statusCode == 200) {
      List<dynamic> responseData = json.decode(response.body);
      return responseData.cast<Map<String, dynamic>>();
    } else {
      throw Exception('Failed to load leave data');
    }
  }

  // Function to filter leave data based on selected month
  List<Map<String, dynamic>> filterDataByMonth(
      List<Map<String, dynamic>> data, String month) {
    return data.where((leave) {
      final startDate = DateTime.parse(leave['nepali_start_date']);
      final leaveMonth = months[startDate.month - 1];
      return leaveMonth == month;
    }).toList();
  }

  // Calculate total approved days for each month
  double calculateTotalApprovedDays(
      String month, List<Map<String, dynamic>> leaveData) {
    double totalApprovedDays = 0;
    List<Map<String, dynamic>> filteredList =
        filterDataByMonth(leaveData, month);
    for (var leave in filteredList) {
      if (leave['status'] == 'Approved') {
        totalApprovedDays +=
            double.tryParse(leave['total_days'].toString()) ?? 0.0;
      }
    }
    return totalApprovedDays;
  }

  double calculateTotalRecommendedDays(
      String month, List<Map<String, dynamic>> leaveData) {
    double totalRecommendedDays = 0;
    List<Map<String, dynamic>> filteredList =
        filterDataByMonth(leaveData, month);
    for (var leave in filteredList) {
      if (leave['status'] == 'Recommended') {
        totalRecommendedDays += leave['total_days'].toDouble();
      }
    }
    return totalRecommendedDays;
  }

  double calculateTotalRejectedDays(
      String month, List<Map<String, dynamic>> leaveData) {
    double totalRejectedDays = 0;
    List<Map<String, dynamic>> filteredList =
        filterDataByMonth(leaveData, month);
    for (var leave in filteredList) {
      if (leave['status'] == 'Rejected') {
        totalRejectedDays += leave['total_days'].toDouble();
      }
    }
    return totalRejectedDays;
  }

  double calculateTotalAppliedDays(
      String month, List<Map<String, dynamic>> leaveData) {
    double totalAppliedDays = 0;
    List<Map<String, dynamic>> filteredList =
        filterDataByMonth(leaveData, month);
    for (var leave in filteredList) {
      if (leave['status'] == 'Applied') {
        totalAppliedDays += leave['total_days'].toDouble();
      }
    }
    return totalAppliedDays;
  }

  Widget buildAllTab(List<Map<String, dynamic>> leaveData) {
    return ListView.builder(
      itemCount: months.length,
      itemBuilder: (BuildContext context, int index) {
        String month = months[index];
        double totalApprovedDays = calculateTotalApprovedDays(month, leaveData);
        return InkWell(
          onTap: () {
            _tabController.animateTo(index + 1); // +1 to skip the "ALL" tab
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12.0, 8, 12, 8),
            child: Card(
              color: Colors.white,
              elevation: 0.4,
              child: Column(
                children: [
                  ListTile(
                    title: Text(
                      month,
                      style: TextStyle(
                          color: Colors.black,
                          fontWeight: FontWeight.bold,
                          fontSize: 12.sp,
                          letterSpacing: 0.4.w),
                    ),
                    trailing: Text(totalApprovedDays.toString(),
                        style: TextStyle(
                            color: Colors.black,
                            fontWeight: FontWeight.bold,
                            fontSize: 14.sp,
                            letterSpacing: 0.4.w)),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showAttachmentDialog(String url) {
    showDialog(
      context: context,
      builder: (_) => GestureDetector(
        onTap: () => Navigator.of(context).pop(),
        child: Container(
          color: Colors.black,
          alignment: Alignment.center,
          child: InteractiveViewer(
            child: Image.network(
              url,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) {
                return Icon(Icons.broken_image,
                    color: Colors.white, size: 60.sp);
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget buildLeaveList(String month, List<Map<String, dynamic>> leaveData) {
    List<Map<String, dynamic>> filteredList =
        filterDataByMonth(leaveData, month);
    filteredList.sort((a, b) => b['id'].compareTo(a['id']));

    if (filteredList.isEmpty) {
      return const Center(
          child: LottieNoDataWidget(animationPath: "no_data.json"));
    }

    return ListView.builder(
      itemCount: filteredList.length,
      itemBuilder: (BuildContext context, int index) {
        final leave = filteredList[index];
        final startDateRaw = leave['start_date'];
        final endDateRaw = leave['end_date'];
        final status = leave['status'] ?? 'N/A';
        final leave_type = leave['leave_type'] ?? 'N/A';
        final reason = leave['reason'] ?? '';
        final days = leave['total_days'] ?? 'N/A';
        final comment = leave['comment'] ?? '';
        final attachment = leave['attachments'] ?? '';

        String dateDisplay;
        if (startDateRaw == endDateRaw || endDateRaw == null) {
          dateDisplay = formatDateOrdinal(startDateRaw);
        } else {
          dateDisplay =
              '${formatDateOrdinal(startDateRaw)} - ${formatDateOrdinal(endDateRaw)}';
        }

        return Padding(
          padding: EdgeInsets.all(8.0.w),
          child: Card(
            color: Colors.white,
            surfaceTintColor: const Color.fromRGBO(242, 242, 242, 1.0),
            elevation: 0.2,
            child: ListTile(
              title: Row(
                children: [
                  Text(
                    formatDays(days),
                    style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey.shade600), // example font size
                  ),
                  SizedBox(
                    width: 8.w,
                  ),
                  if (attachment != null && attachment.isNotEmpty)
                    GestureDetector(
                      onTap: () => _showAttachmentDialog(attachment!),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8.w,
                          vertical: 4.h,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(4.r),
                          border: Border.all(
                            color: Colors.white,
                            width: 1,
                          ),
                        ),
                        child: Row(
                           mainAxisSize: MainAxisSize.min,
                           children: [
                             Icon(Icons.attach_file_rounded,
                               size: 14.sp,
                               color: ApiEndpoints.nccsColor,
                             ),
                           ],
                         ),
                      ),
                    ),
                ],
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    dateDisplay,
                    style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.bold,
                        color: Colors.black),
                  ),
                  SizedBox(
                    height: 2.h,
                  ),
                  Text(
                    leave_type,
                    style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade800),
                  ),
                  SizedBox(
                    height: 2.h,
                  ),
                  if (reason != null && reason.isNotEmpty)
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade50,
                        borderRadius: BorderRadius.circular(8.r),
                        border: Border.all(
                          color: Colors.orange.shade200,
                          width: 1,
                        ),
                      ),
                      child: Text(
                        reason != null && reason.isNotEmpty
                            ? reason
                            : "Reason unclear.",
                        style: TextStyle(
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w500,
                          color: Colors.orange.shade700,
                          fontStyle: reason == null || reason.isEmpty
                              ? FontStyle.italic
                              : FontStyle.normal,
                        ),
                      ),
                    ),
                  if (comment != null && comment.isNotEmpty)
                    Column(
                      children: [
                        SizedBox(
                          height: 8.h,
                        ),
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius: BorderRadius.circular(8.r),
                            border: Border.all(
                              color: Colors.red.shade200,
                              width: 1,
                            ),
                          ),
                          child: Text(
                            comment != null && comment.isNotEmpty
                                ? comment
                                : "Reason unclear.",
                            style: TextStyle(
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w500,
                              color: Colors.red.shade700,
                              fontStyle: reason == null || reason.isEmpty
                                  ? FontStyle.italic
                                  : FontStyle.normal,
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              trailing: Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                decoration: BoxDecoration(
                  color: getStatusColor(status).withAlpha(25),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    color: getStatusColor(status),
                    fontWeight: FontWeight.w600,
                    fontSize: 14.sp,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(
        titleText: 'History',
        showLeadingIcon: true,
      ),
      backgroundColor: Colors.white,
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.only(bottom: 8.0.w, top: 8.0.w),
            child: Container(
              width: 1.sw,
              height: 40.h,
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              color: Colors.white,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Icon(
                    Icons.calendar_month_rounded,
                    color: ApiEndpoints.nccsColor,
                    size: 20.w,
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      child: DropdownButton<String>(
                        value: _selectedYear,
                        isExpanded: true,
                        dropdownColor: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(8.r),
                        items: nepaliYears.map((String year) {
                          return DropdownMenuItem<String>(
                            value: year,
                            child: Padding(
                              padding: EdgeInsets.only(left: 8.0.w),
                              child: Text(
                                year,
                                style: TextStyle(
                                  color: Colors.black,
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                        onChanged: (String? newValue) {
                          setState(() {
                            _selectedYear = newValue!;
                            // Refresh the data when the selected year changes
                            leaveData = fetchLeaveData();
                          });
                        },
                        underline: Container(),
                        // Specify the dropdown arrow icon (appears on the right by default)
                        icon: const Icon(Icons.arrow_drop_down,
                            color: Colors.black),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: DefaultTabController(
              length: months.length + 1,
              child: FutureBuilder<List<Map<String, dynamic>>>(
                future: leaveData,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: ProgressCircle());
                  } else if (snapshot.hasError) {
                    debugPrint('Error: ${snapshot.error}');
                    return const Center(
                        child:
                            LottieNoDataWidget(animationPath: "no_data.json"));
                    // return Text(snapshot.error.toString());
                  } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return const Center(
                        child:
                            LottieNoDataWidget(animationPath: "no_data.json"));
                  } else {
                    return Column(
                      children: [
                        Container(
                          constraints: BoxConstraints.expand(height: 50.h),
                          color: Colors.grey.shade50,
                          child: TabBar(
                            controller: _tabController,
                            tabAlignment: TabAlignment.start,
                            isScrollable: true,
                            indicatorColor:
                                ApiEndpoints.nccsColor,
                            labelColor: Colors.black,
                            tabs: [
                              Padding(
                                padding: EdgeInsets.symmetric(vertical: 8.h),
                                child: Text(
                                  'ALL',
                                  style: TextStyle(
                                    fontSize: 14.sp,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.5.sp,
                                  ),
                                ),
                              ),
                              ...months
                                  .map(
                                    (month) => Padding(
                                      padding:
                                          EdgeInsets.symmetric(vertical: 8.h),
                                      child: Text(
                                        month,
                                        style: TextStyle(
                                          fontSize: 14.sp,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 0.5.sp,
                                        ),
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ],
                          ),
                        ),
                        Expanded(
                          child: TabBarView(
                            controller: _tabController,
                            children: [
                              buildAllTab(snapshot.data!),
                              ...months.map((month) {
                                return buildLeaveList(month, snapshot.data!);
                              }).toList(),
                            ],
                          ),
                        ),
                      ],
                    );
                  }
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Color getStatusColor(String status) {
  switch (status) {
    case 'Approved' || 'paid':
      return const Color(0xFF149434);
    case 'Rejected' || 'resubmit':
      return const Color(0xFFEA0606);
    case 'Applied' || 'processing':
      return const Color(0xFF0A5C85);
    case 'Recommended' || 'submitted':
      return const Color(0xFFD54E01);
    default:
      return Colors.black;
  }
}
