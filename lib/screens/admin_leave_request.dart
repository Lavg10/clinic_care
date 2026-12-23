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
import 'package:clinic_care/widgets/status_latest_leave.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;

class LeaveRequest {
  final String uuid;
  final String employeeName;
  final String reason;
  final String leaveType;
  final String startDate;
  final String endDate;
  final String totalDays;
  final String status;
  final String? attachments;

  LeaveRequest({
    required this.uuid,
    required this.employeeName,
    required this.reason,
    required this.leaveType,
    required this.startDate,
    required this.endDate,
    required this.totalDays,
    required this.status,
    this.attachments,
  });

  factory LeaveRequest.fromJson(Map<String, dynamic> json) {
    debugPrint('Parsing LeaveRequest JSON: $json');
    return LeaveRequest(
      uuid: json['uuid']?.toString() ?? '',
      employeeName: json['employee_name'] ?? '',
      reason: json['reason'] ?? '',
      leaveType: json['leave_type'] ?? '',
      startDate: json['start_date'] ?? '',
      endDate: json['end_date'] ?? '',
      totalDays: json['total_days'] ?? '',
      status: json['status'] ?? '',
      attachments: json['attachments'],
    );
  }
}

class EmployeeLeaveRequest extends StatefulWidget {
  const EmployeeLeaveRequest({super.key});
  @override
  State<EmployeeLeaveRequest> createState() => _EmployeeLeaveRequestState();
}

class _EmployeeLeaveRequestState extends State<EmployeeLeaveRequest> {
  late Future<List<LeaveRequest>> _futureRequests;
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

  Future<List<LeaveRequest>> _fetchRequests() async {
    print(
        '===================================================================================');
    final auth = Provider.of<LoginProvider>(context, listen: false);
    final url = Uri.parse(
      '${ApiEndpoints.baseUrl}'
      '${ApiEndpoints.smallApiV1}'
      '${ApiEndpoints.leaveRequest}',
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
        return data.map((e) => LeaveRequest.fromJson(e)).toList();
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
                  '$label Leave',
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
      debugPrint('User canceled $label action for leave UUID $uuid');
      return;
    }

    final url = Uri.parse(
      '${ApiEndpoints.baseUrl}'
      '${ApiEndpoints.smallApiV1}'
      '${ApiEndpoints.leaveStatus}/$uuid',
    );
    debugPrint('Sending POST to $url');
    debugPrint('Authorization header: ${auth.token}');
    debugPrint('Payload: {"status": "$statusToSend"}');

    try {
      final resp = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': '${auth.token}',
        },
        body: json.encode({'status': statusToSend}),
      );

      debugPrint('POST response status: ${resp.statusCode}');
      debugPrint('POST response body: ${resp.body}');

      final success = resp.statusCode == 200;
      if (success) {
        showCustomSnackbar(
          context,
          title: 'Success!',
          subtitle: 'Leave $label successfully.',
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
          subtitle: 'Failed to $label leave.',
          bgColor: Colors.red.shade900,
          icon: Icons.error_outline,
        );
      }
    } catch (e, st) {
      debugPrint('Error updating leave status for UUID $uuid: $e\n$st');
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
                    'Reject Leave',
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
      '${ApiEndpoints.leaveStatus}/$uuid',
    );
    debugPrint('Posting reject with comment to $url');
    debugPrint(
        'Payload: ${json.encode({'status': status, 'comment': comment})}');
    try {
      final resp = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': '${auth.token}',
        },
        body: json.encode({'status': status, 'comment': comment}),
      );
      print('resp.statusCode is ${resp.statusCode}');
      print('resp.statusCode is ${resp.body}');
      final success = resp.statusCode == 200;
      if (success) {
        print('sucess');
        showCustomSnackbar(
          context,
          title: 'Rejected',
          subtitle: 'Leave rejected successfully.',
          bgColor: Colors.green.shade900,
          icon: Icons.thumb_down,
        );

        setState(() {
          _futureRequests = _fetchRequests();
        });
      } else {
        showCustomSnackbar(
          context,
          title: 'Error',
          subtitle: 'Failed to reject.',
          bgColor: Colors.red.shade900,
          icon: Icons.error_outline,
        );
      }
    } catch (e, st) {
      debugPrint('Error rejecting leave UUID $uuid: $e\n$st');
      showCustomSnackbar(
        context,
        title: 'Exception',
        subtitle: 'Logout or Restart the App.',
        bgColor: Colors.red.shade900,
        icon: Icons.error_outline,
      );
    }
  }

  String _formatDays(String totalDays) {
    final days = double.tryParse(totalDays) ?? 0.0;
    if (days == 1.0) {
      return 'Full';
    } else if (days == 0.5) {
      return 'Half';
    } else {
      return days % 1 == 0 ? days.toStringAsFixed(0) : days.toString();
    }
  }

  // String formatDate(String? dateStr) {
  //   if (dateStr == null) return 'N/A';
  //   try {
  //     final date = DateTime.parse(dateStr);
  //     return DateFormat('EEE, d MMMM').format(date);
  //   } catch (e) {
  //     return 'Invalid Date';
  //   }
  // }

  @override
  Widget build(BuildContext context) {
    final userTypes = Provider.of<LoginProvider>(context).userTypes;
    return Scaffold(
      appBar: const CustomAppBar(
        titleText: 'Leave',
        showLeadingIcon: true,
      ),
      backgroundColor: Colors.white,
      body: RefreshIndicator(
        onRefresh: _fetchRequests,
        child: FutureBuilder<List<LeaveRequest>>(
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
                final actionLabel = _getActionLabel(req.status, userTypes);
                final String? startDateRaw = req.startDate;
                final String? endDateRaw = req.endDate;
                final isExpanded = _expandedIndex == i;

                final String dateDisplay = (startDateRaw == endDateRaw ||
                        endDateRaw == null)
                    ? formatDate(startDateRaw)
                    : '${formatDate(startDateRaw)} - ${formatDate(endDateRaw)}';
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
                                Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        _formatDays(req.totalDays),
                                        style: TextStyle(
                                          fontSize: 12.0.sp,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    Flexible(
                                      child: Text(
                                        (req.totalDays == '1' ||
                                                req.totalDays == '1.0' ||
                                                req.totalDays == '0.5')
                                            ? 'Day'
                                            : 'Days',
                                        style: TextStyle(
                                            fontSize: 9.0.sp,
                                            letterSpacing: -0.1.w),
                                      ),
                                    ),
                                  ],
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
                                        label: 'Leave',
                                        value:
                                            '${_formatDays(req.totalDays)} ${_dayLabel(req.totalDays)}',
                                      ),
                                      InfoText(
                                          label: 'Date', value: dateDisplay),
                                      InfoText(
                                          label: 'Type', value: req.leaveType),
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
                                    if (req.attachments != null &&
                                        req.attachments!.isNotEmpty)
                                      Row(
                                        children: [
                                          GestureDetector(
                                             onTap: () => _showAttachmentDialog(
                                                 req.attachments!),
                                             child: Icon(Icons.attach_file_rounded,
                                               size: 30.sp,
                                               color: ApiEndpoints.nccsColor,
                                             ),
                                           ),
                                        ],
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
