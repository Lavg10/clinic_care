import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'dart:convert';
import 'package:clinic_care/provider/login_provider.dart';
import 'package:clinic_care/screens/admin_option.dart';
import 'package:clinic_care/screens/dashboard.dart';
import 'package:clinic_care/services/constants.dart';
import 'package:clinic_care/widgets/appbar.dart';
import 'package:clinic_care/widgets/info_admin_requests.dart';
import 'package:clinic_care/widgets/no_internet.dart';
import 'package:clinic_care/widgets/progress_circle.dart';
import 'package:clinic_care/widgets/snackbar.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;

class AttendanceRequest {
  final String uuid;
  final String employeeName;
  final String status;
  final String logDate;
  final String reason;
  final String logTime;
  final String requestStatus;

  AttendanceRequest({
    required this.uuid,
    required this.employeeName,
    required this.status,
    required this.logDate,
    required this.reason,
    required this.logTime,
    required this.requestStatus,
  });

  factory AttendanceRequest.fromJson(Map<String, dynamic> json) {
    debugPrint('Parsing AttendanceRequest JSON: $json');
    return AttendanceRequest(
      uuid: json['uuid']?.toString() ?? '',
      employeeName: json['employee_name'] ?? '',
      status: json['status'] ?? '',
      logDate: json['logged_date'] ?? '',
      reason: json['reason'] ?? '',
      logTime: json['logged_time'] ?? '',
      requestStatus: json['request_status'] ?? '',
    );
  }
}

class EmployeeAttendanceRequest extends StatefulWidget {
  const EmployeeAttendanceRequest({super.key});
  @override
  State<EmployeeAttendanceRequest> createState() =>
      _EmployeeAttendanceRequestState();
}

class _EmployeeAttendanceRequestState extends State<EmployeeAttendanceRequest> {
  late Future<List<AttendanceRequest>> _futureRequests;
  int _expandedIndex = -1;
  static const Map<String, String> _statusMap = {
    'Recommend': 'Recommended',
    'Approve': 'Approved',
    'Reject': 'Rejected',
  };
  String _statusToSend(String actionLabel) =>
      _statusMap[actionLabel] ?? actionLabel;
  @override
  void initState() {
    super.initState();
    debugPrint('initState: Scheduling fetch of leave requests');
    _futureRequests = _fetchRequests();
  }

  Future<List<AttendanceRequest>> _fetchRequests() async {
    print(
        '===================================================================================');
    final auth = Provider.of<LoginProvider>(context, listen: false);
    final url = Uri.parse(
      '${ApiEndpoints.baseUrl}'
      '${ApiEndpoints.smallApiV1}'
      '${ApiEndpoints.attendanceRequest}',
    );
    debugPrint('Fetching leave requests from $url');
    debugPrint('Authorization header: ${auth.token}');

    try {
      final resp = await http.get(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': '${auth.token}',
        },
      );

      debugPrint('GET response status: ${resp.statusCode}');
      debugPrint('GET response body: ${resp.body}');

      if (resp.statusCode == 200) {
        final List data = json.decode(resp.body);
        return data.map((e) => AttendanceRequest.fromJson(e)).toList();
      } else {
        throw Exception(
            'Server error (${resp.statusCode}): ${resp.reasonPhrase}');
      }
    } catch (e, st) {
      debugPrint('Error fetching leave requests: $e\n$st');
      rethrow;
    }
  }

  String _getActionLabel(String status, List<String> userTypes) {
    debugPrint(
        'Determining action label for status="$status" and userTypes=$userTypes');
    final isApprover = userTypes.contains('approver');
    final isRecommender = userTypes.contains('recommender');
    final isSuper = userTypes.contains('superapprover');

    String label;
    if (isSuper && status == 'Applied') {
      label = 'Recommend';
    } else if (isSuper && status == 'Recommended')
      label = 'Approve';
    else if (isApprover && isRecommender && status == 'Applied')
      label = 'Recommend';
    else if (isApprover && isRecommender && status == 'Recommended')
      label = 'Approve';
    else if (isApprover)
      label = 'Approve';
    else if (isRecommender)
      label = 'Recommend';
    else
      label = 'Accept';

    debugPrint('Action label chosen: $label');
    return label;
  }

  Future<void> _confirmAndSend(
      String uuid, String label, String statusToSend) async {
    final auth = Provider.of<LoginProvider>(context, listen: false);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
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
                  '$label Attendance',
                  style: TextStyle(fontSize: 14.sp, letterSpacing: 0.1.w),
                ),
              )),
              content: Text(
                'Are you sure to $label?',
                style: TextStyle(fontSize: 12.sp, letterSpacing: 0.2.w),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text(
                    'Yes',
                    style: TextStyle(
                      color: Colors.green,
                      fontSize: 14.sp,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text(
                    'No',
                    style: TextStyle(
                      color: Colors.red,
                      fontSize: 14.sp,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    if (confirmed != true) {
      debugPrint('User canceled $label action for Attendance UUID $uuid');
      return;
    }

    final url = Uri.parse(
      '${ApiEndpoints.baseUrl}'
      '${ApiEndpoints.smallApiV1}'
      '${ApiEndpoints.attendanceStatus}/$uuid',
    );
    debugPrint('Sending POST to $url');
    debugPrint('Authorization header: ${auth.token}');
    debugPrint('Payload: {"requestStatus": "$statusToSend"}');

    try {
      final resp = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': '${auth.token}',
        },
        body: json.encode({'requestStatus': statusToSend}),
      );

      debugPrint('POST response status: ${resp.statusCode}');
      debugPrint('POST response body: ${resp.body}');

      final success = resp.statusCode == 200;
      if (success) {
        showCustomSnackbar(
          context,
          title: 'Success!',
          subtitle: 'Attendance $label successfully.',
          bgColor: Colors.green.shade900,
          icon: Icons.check_circle,
        );
        setState(() {
          _futureRequests = _fetchRequests();
        });
      } else {
        debugPrint(' Here, resp.statusCode : (${resp.statusCode})');
        showCustomSnackbar(
          context,
          title: 'Error',
          subtitle: 'Failed to $label attendance.',
          bgColor: Colors.red.shade900,
          icon: Icons.error_outline,
        );
      }
    } catch (e, st) {
      debugPrint('Error updating attendance status for UUID $uuid: $e\n$st');
      showCustomSnackbar(
        context,
        title: 'Error',
        subtitle: 'Logout or Restart the App',
        bgColor: Colors.red.shade900,
        icon: Icons.error_outline,
      );
    }
  }

  Future<void> _showRejectDialog(String uuid) async {
    final commentCtrl = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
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
                    'Reject Attendance',
                    style: TextStyle(fontSize: 14.sp),
                  ),
                ),
              ),
              content: CupertinoTextField(
                controller: commentCtrl,
                placeholder: 'Input reason',
                maxLines: 1,
                padding: EdgeInsets.all(8.0.w),
                cursorColor: Colors.black.withAlpha((0.5 * 255).toInt()),
                style: TextStyle(
                    color: Colors.black.withAlpha((0.5 * 255).toInt()),
                    letterSpacing: 0.2.sp,
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w800),
                decoration: BoxDecoration(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(8.0.r),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    if (commentCtrl.text.trim().isEmpty) {
                      // simple inline validation
                      // ScaffoldMessenger.of(context).showSnackBar(
                      //   SnackBar(content: Text('Reason is required')),
                      // );
                      showDialog(
                        context: context,
                        builder: (context) {
                          return CupertinoAlertDialog(
                            title: Text('Required',
                                style: TextStyle(
                                    fontSize: 14.sp,
                                    color: Colors.red.shade900)),
                            content: Padding(
                              padding: EdgeInsets.only(top: 8.0.h),
                              child: Text('Please provide a comment.',
                                  style: TextStyle(fontSize: 12.sp)),
                            ),
                            actions: <Widget>[
                              CupertinoDialogAction(
                                child: Text('OK',
                                    style: TextStyle(
                                        fontSize: 14.sp,
                                        color: Colors.red.shade900)),
                                onPressed: () => Navigator.of(context).pop(),
                              ),
                            ],
                          );
                        },
                      );
                    } else {
                      Navigator.pop(ctx, true);
                    }
                  },
                  child: Text(
                    "Yes",
                    style: TextStyle(color: Colors.green, fontSize: 14.sp),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text(
                    "No",
                    style: TextStyle(color: Colors.red, fontSize: 14.sp),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    if (result == true) {
      final reason = commentCtrl.text.trim();
      await _postStatusWithComment(uuid, 'Rejected', reason);
    }
  }

  Future<void> _postStatusWithComment(
      String uuid, String status, String comment) async {
    final auth = Provider.of<LoginProvider>(context, listen: false);
    final url = Uri.parse(
      '${ApiEndpoints.baseUrl}'
      '${ApiEndpoints.smallApiV1}'
      '${ApiEndpoints.attendanceStatus}/$uuid',
    );
    debugPrint('Posting reject with comment to out main : $url');
    debugPrint('Payload: ${json.encode({
          'requestStatus': status,
          'comment': comment
        })}');
    debugPrint('Sending POST to $url');
    debugPrint('Authorization header: ${auth.token}');
    debugPrint('Payload: {"requestStatus": "$status"}');

    try {
      final resp = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': '${auth.token}',
        },
        body: json.encode({'requestStatus': status, 'comment': comment}),
      );
      debugPrint('POST response status TRY: ${resp.statusCode}');
      debugPrint('POST response body: ${resp.body}');
      final success = resp.statusCode == 200;
      if (success) {
        showCustomSnackbar(
          context,
          title: 'Rejected',
          subtitle: 'Attendance rejected successfully.',
          bgColor: Colors.green.shade900,
          icon: Icons.thumb_down,
        );

        setState(() {
          _futureRequests = _fetchRequests();
        });
      } else {
        debugPrint('POST response status else: ${resp.statusCode}');
        debugPrint('POST response body: ${resp.body}');
        showCustomSnackbar(
          context,
          title: 'Error',
          subtitle: 'Failed to reject.',
          bgColor: Colors.red.shade900,
          icon: Icons.error_outline,
        );
      }
    } catch (e, st) {
      debugPrint('Error rejecting attendance UUID $uuid: $e\n$st');
      showCustomSnackbar(
        context,
        title: 'Exception',
        subtitle: 'Logout or Restart the App.',
        bgColor: Colors.red.shade900,
        icon: Icons.error_outline,
      );
    }
  }

  String formatDate(String? dateStr) {
    if (dateStr == null) return 'N/A';
    try {
      final date = DateTime.parse(dateStr);
      return DateFormat('EEE, d MMMM').format(date);
    } catch (e) {
      return 'Invalid Date';
    }
  }

  String formatTime(String? timeStr) {
    if (timeStr == null || timeStr.isEmpty) return 'N/A';
    try {
      // Parse input as 24-hour "HH:mm:ss"
      final parsed = DateFormat('HH:mm:ss').parse(timeStr);
      // Format to 12-hour "hh:mm a"
      return DateFormat('hh:mm a').format(parsed);
    } catch (_) {
      return 'Invalid Time';
    }
  }

  @override
  Widget build(BuildContext context) {
    final userTypes = Provider.of<LoginProvider>(context).userTypes;
    return Scaffold(
      appBar: const CustomAppBar(
        titleText: 'Attendance',
        showLeadingIcon: true,
      ),
      backgroundColor: Colors.white,
      body: RefreshIndicator(
        onRefresh: _fetchRequests,
        child: FutureBuilder<List<AttendanceRequest>>(
          future: _futureRequests,
          builder: (ctx, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(child: ProgressCircle());
            }
            if (snap.hasError) {
              debugPrint('FutureBuilder caught error: ${snap.error}');
              return const Center(
                  child: LottieErrorWidget(
                      animationPath: 'under_maintenance.json'));
            }
            final requests = snap.data ?? [];
            if (requests.isEmpty) {
              debugPrint('No leave requests returned');
              return const Center(
                  child: LottieNoDataWidget(animationPath: 'no_data.json'));
            }
            return ListView.builder(
              itemCount: requests.length,
              itemBuilder: (ctx, i) {
                final req = requests[i];
                final actionLabel =
                    _getActionLabel(req.requestStatus, userTypes);
                final String dateDisplay = formatDate(req.logDate);
                final String timeDisplay = formatTime(req.logTime);
                final isExpanded = _expandedIndex == i;
                return Card(
                  color: Colors.grey.shade50,
                  elevation: 0.4.w,
                  margin:
                      EdgeInsets.symmetric(vertical: 8.0.w, horizontal: 16.0.h),
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        _expandedIndex = isExpanded ? -1 : i;
                      });
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ListTile(
                          title: Text(
                            req.employeeName,
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 14.0.sp),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (!isExpanded)
                                Text(
                                  req.status,
                                  style: TextStyle(
                                    fontSize: 12.0.sp,
                                    fontWeight: FontWeight.bold,
                                    color: req.status == 'Out' ||
                                            req.status == 'OUT'
                                        ? Colors.red.shade900
                                        : Colors.green.shade900,
                                  ),
                                ),
                              const SizedBox(width: 8),
                              Icon(
                                isExpanded
                                    ? Icons.expand_less
                                    : Icons.expand_more,
                              ),
                            ],
                          ),
                        ),
                        if (isExpanded) ...[
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 18.0.w),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: <Widget>[
                                // Left side flexes if needed
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      InfoText(
                                          label: 'Date', value: dateDisplay),
                                      InfoText(
                                          label: 'Time', value: timeDisplay),
                                      if (req.reason.isNotEmpty)
                                        InfoText(
                                            label: 'Reason', value: req.reason),
                                    ],
                                  ),
                                ),

                                // Right side stays centered
                                Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: <Widget>[
                                    Text(
                                      req.status,
                                      style: TextStyle(
                                        fontSize: 12.sp,
                                        fontWeight: FontWeight.bold,
                                        color: req.status == 'Out' ||
                                                req.status == 'OUT'
                                            ? Colors.red.shade900
                                            : Colors.green.shade900,
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(
                                  width: 18.w,
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: 8.0.h),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              ElevatedButton(
                                onPressed: () => _confirmAndSend(
                                  req.uuid,
                                  actionLabel,
                                  _statusToSend(actionLabel),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green, // Text color
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                        6.r), // Border radius
                                  ),
                                ),
                                child: Text(
                                  actionLabel,
                                  style: TextStyle(
                                      fontSize: 14.sp,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white),
                                ),
                              ),
                              ElevatedButton(
                                onPressed: () => _showRejectDialog(req.uuid),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor:
                                      Colors.red.shade900, // Text color
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                        6.r), // Border radius
                                  ),
                                ),
                                child: Text(
                                  'Reject',
                                  style: TextStyle(
                                      fontSize: 14.sp,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 12.h),
                        ],
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

String _dayLabel(String totalDays) {
  final days = double.tryParse(totalDays) ?? 0;
  // Treat 0.5 or 1.0 as singular
  return (days == 1 || days == 0.5) ? 'Day' : 'Days';
}
