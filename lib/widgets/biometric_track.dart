import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:clinic_care/provider/login_provider.dart';
import 'package:clinic_care/screens/attendance_logs.dart';
import 'package:clinic_care/services/constants.dart';
import 'package:clinic_care/widgets/alert_box.dart';
import 'package:clinic_care/widgets/progress_circle.dart';
import 'package:clinic_care/widgets/snackbar.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:nepali_utils/nepali_utils.dart';
import 'package:shimmer/shimmer.dart';

class BiometricTrack extends StatefulWidget {
  const BiometricTrack({super.key});

  @override
  State<BiometricTrack> createState() => BiometricTrackState();
}

class BiometricTrackState extends State<BiometricTrack> {
  String inTime = '00:00 AM';
  String outTime = '00:00 AM';
  bool isCheckedIn = false;
  String ipAddress = '';
  String geoLocation = '';
  bool isProcessing = false;
  bool isLoading = true; // Add loading state

  @override
  void initState() {
    super.initState();
    fetchAttendance();
  }

  Future<void> refreshData() async {
    if (!mounted) return;
    setState(() {
      isLoading = true;
    });
    await fetchAttendance();
  }

  Future<void> fetchAttendance() async {
    print('Biometric refresh');
    try {
      final authProvider = Provider.of<LoginProvider>(context, listen: false);
      int? userId = authProvider.userData?['Employee']['employee_id'];

      if (userId == null) {
        setState(() {
          isLoading = false;
        });
        return;
      }

      final url = '${ApiEndpoints.baseUrl}/api/v1/refreshDashboard/$userId';
      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Authorization': authProvider.token ?? '',
          'Content-Type': 'application/json',
        },
      );
      debugPrint('FETCHING ATTENDANCE');
      debugPrint(url);
      debugPrint('Dashboard attendance status: ${response.statusCode}');
      debugPrint(response.body);
      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);

        final rawAttendance = responseData is Map<String, dynamic>
            ? (responseData['attendance'] ?? responseData['Attendance'] ?? responseData['attendances'])
            : null;

        List<dynamic> attendanceList = [];
        if (rawAttendance is List) {
          attendanceList = rawAttendance;
        } else if (rawAttendance is Map) {
          final inner = rawAttendance['data'] ?? rawAttendance['logs'] ?? rawAttendance['attendance'];
          if (inner is List) attendanceList = inner;
        }

        if (attendanceList.isNotEmpty) {
          _applyAttendanceRecords(attendanceList);
        } else {
          await _fetchTodayAttendanceFallback();
        }
      } else {
        debugPrint('Failed to fetch attendance data: ${response.body}');
        await _fetchTodayAttendanceFallback();
      }
    } catch (e) {
      debugPrint('Error fetching attendance: $e');
      await _fetchTodayAttendanceFallback();
    }
  }

  Future<void> _fetchTodayAttendanceFallback() async {
    try {
      final authProvider = Provider.of<LoginProvider>(context, listen: false);
      final token = authProvider.token ?? '';
      final url = '${ApiEndpoints.baseUrl}${ApiEndpoints.smallApiV1}${ApiEndpoints.attendanceLog}';
      debugPrint('Dashboard attendance fallback URL: $url');
      final response = await http.get(
        Uri.parse(url),
        headers: {'Authorization': token},
      );
      debugPrint('Dashboard attendance fallback status: ${response.statusCode}');
      debugPrint('Dashboard attendance fallback body: ${response.body}');

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final List<dynamic> logs = decoded is List ? decoded : (decoded is Map && decoded['data'] is List ? decoded['data'] : <dynamic>[]);
        final now = DateTime.now();
        final todayLogs = logs.where((log) {
          final d = DateTime.tryParse((log['logged_date'] ?? '').toString());
          return d != null && d.year == now.year && d.month == now.month && d.day == now.day;
        }).toList();

        if (todayLogs.isNotEmpty) {
          _applyAttendanceRecords(todayLogs);
        } else {
          if (!mounted) return;
          setState(() {
            isCheckedIn = false;
            inTime = '00:00 AM';
            outTime = '00:00 AM';
            isLoading = false;
          });
        }
      } else {
        if (!mounted) return;
        setState(() {
          isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Dashboard attendance fallback error: $e');
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Future<void> fetchIpAndGeoLocation() async {
    try {
      final response = await http.get(Uri.parse(ApiEndpoints.IP));
      debugPrint("Fetching IP and Geo-location: ${response.body}");

      if (response.statusCode == 200) {
        Map<String, dynamic> data = jsonDecode(response.body);
        setState(() {
          ipAddress = data['ip'] ?? '';
          geoLocation = data['loc'] ?? '';
        });
      } else {
        debugPrint("Server responded with status: ${response.statusCode}");
        showCustomSnackbar(context,
            title: 'Error',
            subtitle: 'Server error: ${response.statusCode}"',
            bgColor: Colors.red.shade900,
            icon: Icons.cancel_rounded);
      }
    } catch (e) {
      debugPrint("Error fetching IP and location: $e");
      showCustomSnackbar(context,
          title: 'Error',
          subtitle: 'Failed to connect to the server.',
          bgColor: Colors.red.shade900,
          icon: Icons.cancel_rounded);
    }
  }

  DateTime? lastPunchTime;

  Future<void> punchAttendance() async {
    if (isProcessing) return;
    DateTime now = DateTime.now();
    if (lastPunchTime != null &&
        now.difference(lastPunchTime!).inSeconds < 60) {
      showDialog(
        context: context,
        builder: (BuildContext context) {
          return CustomAlertDialog(
            alertText: "Biometric Attendance",
            alertContent: isCheckedIn ? "Check Out now?" : "Check In now?",
            onYesPressed: () => _processAttendancePunch(now),
          );
        },
      );
      return;
    }
    _processAttendancePunch(now);
  }

  void _processAttendancePunch(DateTime now) async {
    setState(() {
      isProcessing = true;
    });
    await fetchIpAndGeoLocation();
    final authProvider = Provider.of<LoginProvider>(context, listen: false);
    String token = authProvider.token ?? '';
    int employeeId = authProvider.userData?['Employee']['employee_id'] ?? 0;
    String status = isCheckedIn ? 'Out' : 'In';
    String todayDate = DateFormat('yyyy-MM-dd').format(now);
    String todayTime = DateFormat('HH:mm:ss').format(now);

    NepaliDateTime nepaliDate = now.toNepaliDateTime();
    String nepaliLoggedDate = NepaliDateFormat("yyyy-MM-dd").format(nepaliDate);

    final body = {
      "employee_id": employeeId,
      "state": 1,
      "logged_date": todayDate,
      "logged_time": todayTime,
      "status": status,
      "type": 1,
      "ip_address": ipAddress,
      "geo_location": geoLocation,
      "nepali_logged_date": nepaliLoggedDate,
    };

    debugPrint("Sending Attendance Punch Request: ${jsonEncode(body)}");

    try {
      final response = await http.post(
        Uri.parse('${ApiEndpoints.baseUrl}/api/v1/attendance/punch'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': token,
        },
        body: jsonEncode(body),
      );

      debugPrint("Received Response: ${response.body}");

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);

        if (responseData['code'] == 1) {
          setState(() {
            isCheckedIn = !isCheckedIn;
            lastPunchTime = now;
            fetchAttendance();
            isProcessing = false;
            showCustomSnackbar(context,
                title: 'Success',
                subtitle: 'Attendance Successful.',
                bgColor: Colors.green.shade900,
                icon: Icons.fingerprint_rounded);
          });
        } else {
          debugPrint("Attendance punch failed: ${responseData['message']}");
          setState(() {
            isProcessing = false;
            showCustomSnackbar(context,
                title: 'Error',
                subtitle: 'You are not in Office.',
                bgColor: Colors.red.shade900,
                icon: Icons.cancel_rounded);
          });
        }
      } else {
        debugPrint(
            "Failed to punch attendance, Server Error: ${response.statusCode}");
        setState(() {
          isProcessing = false;
        });
      }
    } catch (e) {
      debugPrint("Error punching attendance: $e");
      setState(() {
        isProcessing = false;
      });
    }
  }

  String _field(dynamic entry, List<String> keys) {
    if (entry is! Map) return '';
    for (final key in keys) {
      final value = entry[key];
      if (value != null && value.toString().isNotEmpty) {
        return value.toString();
      }
    }
    return '';
  }

  DateTime? _parseTimeOnly(String value, DateTime base) {
    const patterns = [
      'HH:mm:ss',
      'HH:mm',
      'hh:mm:ss a',
      'hh:mm a',
      'h:mm:ss a',
      'h:mm a',
    ];
    for (final pattern in patterns) {
      try {
        final parsed = DateFormat(pattern).parse(value);
        return DateTime(
          base.year,
          base.month,
          base.day,
          parsed.hour,
          parsed.minute,
          parsed.second,
        );
      } catch (_) {}
    }
    return null;
  }

  DateTime? _parseAttendanceDateTime(dynamic entry) {
    final rawDateTime = _field(
      entry,
      const ['logged_at', 'created_at', 'timestamp', 'datetime'],
    );
    if (rawDateTime.isNotEmpty) {
      final parsed = DateTime.tryParse(rawDateTime);
      if (parsed != null) return parsed;
    }

    final rawDate = _field(
      entry,
      const ['logged_date', 'date', 'Date', 'attendance_date'],
    );
    final rawTime = _field(
      entry,
      const ['logged_time', 'Time', 'time', 'punch_time'],
    );

    if (rawTime.isNotEmpty) {
      if (rawDate.isNotEmpty) {
        final date = DateTime.tryParse(rawDate);
        if (date != null) {
          final parsed = _parseTimeOnly(rawTime, date);
          if (parsed != null) return parsed;
        }
      }
      return _parseTimeOnly(rawTime, DateTime.now());
    }
    return null;
  }

  dynamic _latestAttendanceRecord(List<dynamic> records) {
    if (records.isEmpty) return null;

    final dated = <MapEntry<int, DateTime>>[];
    for (var index = 0; index < records.length; index++) {
      final parsed = _parseAttendanceDateTime(records[index]);
      if (parsed != null) dated.add(MapEntry(index, parsed));
    }

    if (dated.isEmpty) return records.first;

    final latest = dated.reduce(
      (a, b) => a.value.isAfter(b.value) ? a : b,
    );
    return records[latest.key];
  }

  void _applyAttendanceRecords(List<dynamic> records) {
    if (!mounted) return;

    String statusOf(dynamic entry) =>
        _field(entry, const ['Status', 'status']).toLowerCase();
    String timeOf(dynamic entry) =>
        _field(entry, const ['Time', 'time', 'logged_time']);

    final latest = _latestAttendanceRecord(records);
    final latestIn = _latestAttendanceRecord(
      records.where((entry) => statusOf(entry) == 'in').toList(),
    );
    final latestOut = _latestAttendanceRecord(
      records.where((entry) => statusOf(entry) == 'out').toList(),
    );

    setState(() {
      isCheckedIn = latest != null && statusOf(latest) == 'in';
      inTime = latestIn != null ? _formatTime(timeOf(latestIn)) : '00:00 AM';
      outTime = latestOut != null ? _formatTime(timeOf(latestOut)) : '00:00 AM';
      isLoading = false;
    });
  }

  String _formatTime(String? time) {
    if (time == null || time.isEmpty) return '00:00 AM';
    final parsed = _parseTimeOnly(time, DateTime.now());
    if (parsed != null) return DateFormat('hh:mm a').format(parsed);
    return time;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Check-in/Check-out times card with shimmer
        isLoading
            ? _buildAttendanceTimesShimmer()
            : Card(
          color: Colors.white,
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14.r),
            side: BorderSide(color: Colors.grey.shade200),
          ),
          child: Column(
            children: [
              _buildAttendanceRow(Icons.login_rounded, 'Checked In',
                  inTime, Colors.green.shade700),
              Divider(height: 1, color: Colors.grey.shade200),
              _buildAttendanceRow(Icons.logout_rounded,
                  'Checked Out', outTime, Colors.red.shade700),
            ],
          ),
        ),

        // Attendance actions card with shimmer
        Padding(
          padding: EdgeInsets.only(top: 16.0.w, bottom: 16.0.w),
          child: isLoading
              ? _buildAttendanceButtonShimmer()
              : Card(
            color: Colors.white,
            elevation: 0,
            margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14.r),
              side: BorderSide(color: Colors.grey.shade200),
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 10.h),
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12.r),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const AttendanceLogs(),
                          ),
                        );
                      },
                      child: Container(
                        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 10.h),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(12.r),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 38.w,
                              height: 38.w,
                              decoration: BoxDecoration(
                                color: const Color.fromRGBO(155, 102, 252, 1.0).withAlpha(25),
                                borderRadius: BorderRadius.circular(10.r),
                              ),
                              child: Icon(
                                Icons.event_note_rounded,
                                color: const Color.fromRGBO(155, 102, 252, 1.0),
                                size: 20.sp,
                              ),
                            ),
                            SizedBox(width: 10.w),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Attendance Logs',
                                    style: TextStyle(
                                      fontSize: 14.sp,
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFF1F2937),
                                    ),
                                  ),
                                  SizedBox(height: 2.h),
                                  Text(
                                    'View details',
                                    style: TextStyle(
                                      fontSize: 11.sp,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(Icons.chevron_right_rounded, color: Colors.grey.shade500),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 10.w),
                  InkWell(
                    borderRadius: BorderRadius.circular(12.r),
                    onTap: isProcessing ? null : punchAttendance,
                    child: Container(
                      width: 108.w,
                      padding: EdgeInsets.symmetric(vertical: 10.h),
                      decoration: BoxDecoration(
                        color: isCheckedIn ? Colors.green.shade50 : Colors.red.shade50,
                        borderRadius: BorderRadius.circular(12.r),
                        border: Border.all(
                          color: isCheckedIn ? Colors.green.shade200 : Colors.red.shade200,
                        ),
                      ),
                      child: isProcessing
                          ? const Center(child: ProgressCircle())
                          : Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.fingerprint,
                                  size: 30.w,
                                  color: isCheckedIn ? Colors.green.shade700 : Colors.red.shade700,
                                ),
                                SizedBox(height: 4.h),
                                Text(
                                  isCheckedIn ? 'Check Out' : 'Check In',
                                  style: TextStyle(
                                    fontSize: 12.sp,
                                    fontWeight: FontWeight.w700,
                                    color: isCheckedIn ? Colors.green.shade700 : Colors.red.shade700,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAttendanceTimesShimmer() {
    return Card(
      color: Colors.white,
      elevation: 0.2,
      child: Column(
        children: [
          _buildAttendanceRowShimmer(),
          _buildAttendanceRowShimmer(),
        ],
      ),
    );
  }

  Widget _buildAttendanceRowShimmer() {
    return Padding(
      padding: EdgeInsets.all(8.0.w),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Shimmer.fromColors(
            baseColor: const Color(0xffEAEBEB).withValues(alpha: 0.9),
            highlightColor: const Color(0xffF8F8F8),
            child: Row(
              children: [
                Container(
                  width: 14.w,
                  height: 14.w,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                  ),
                ),
                SizedBox(width: 5.w),
                Container(
                  width: 100.w,
                  height: 14.h,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8.0.r),
                  ),
                ),
              ],
            ),
          ),
          Shimmer.fromColors(
            baseColor: const Color(0xffEAEBEB).withValues(alpha: 0.9),
            highlightColor: const Color(0xffF8F8F8),
            child: Padding(
              padding: EdgeInsets.all(8.0.w),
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
    );
  }

  Widget _buildAttendanceButtonShimmer() {
    return Card(
      color: Colors.white,
      elevation: 0.2,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Padding(
                padding: EdgeInsets.all(8.0.w),
                child: Shimmer.fromColors(
                  baseColor: const Color(0xffEAEBEB).withValues(alpha: 0.9),
                  highlightColor: const Color(0xffF8F8F8),
                  child: Card(
                    color: Colors.white,
                    child: Container(
                      width: 42.w,
                      height: 42.w,
                    ),
                  ),
                ),
              ),
              SizedBox(width: 5.w),
              Shimmer.fromColors(
                baseColor: const Color(0xffEAEBEB).withValues(alpha: 0.9),
                highlightColor: const Color(0xffF8F8F8),
                child: Container(
                  width: 90.w,
                  height: 14.h,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8.0.r),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: EdgeInsets.all(8.0.w),
            child: Shimmer.fromColors(
              baseColor: const Color(0xffEAEBEB).withValues(alpha: 0.9),
              highlightColor: const Color(0xffF8F8F8),
              child: Container(
                width: 60.w,
                height: 60.w,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAttendanceRow(
      IconData icon, String label, String time, Color color) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 30.w,
                height: 30.w,
                decoration: BoxDecoration(
                  color: color.withAlpha(20),
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Icon(icon, color: color, size: 16.sp),
              ),
              SizedBox(width: 10.w),
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13.sp,
                  color: const Color(0xFF374151),
                ),
              ),
            ],
          ),
          Text(
            time,
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}