import 'dart:convert';
import 'package:bottom_picker/bottom_picker.dart';
import 'package:bottom_picker/resources/arrays.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:clinic_care/provider/login_provider.dart';
import 'package:clinic_care/screens/dashboard.dart';
import 'package:clinic_care/services/constants.dart';
import 'package:clinic_care/widgets/appbar.dart';
import 'package:clinic_care/widgets/progress_circle.dart';
import 'package:clinic_care/widgets/snackbar.dart';
import 'package:nepali_utils/nepali_utils.dart';
import 'package:provider/provider.dart';

class AttendanceRequest extends StatefulWidget {
  const AttendanceRequest({Key? key}) : super(key: key);

  @override
  State<AttendanceRequest> createState() => _AttendanceRequestState();
}

class _AttendanceRequestState extends State<AttendanceRequest> {
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  String _status = 'IN';
  final TextEditingController _reasonController = TextEditingController();
  bool _isLoading = false;
  String? _formattedTime;

  void _pickDate() async {
    final DateTime now = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: now.subtract(const Duration(days: 30)),
      lastDate: now,
    );

    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  // void _pickTime() async {
  //   final TimeOfDay? picked = await showTimePicker(
  //     context: context,
  //     initialTime: TimeOfDay.now(),
  //   );
  //
  //   if (picked != null) {
  //     setState(() {
  //       _selectedTime = picked;
  //     });
  //   }
  // }

  void _pickTime(BuildContext context) {
    BottomPicker.time(
      pickerTitle: Text(
        'Select Time',
        style: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 16.sp,
          color: ApiEndpoints.nccsColor,
        ),
      ),
      use24hFormat: false,
      initialTime: Time(
        hours: TimeOfDay.now().hour,
        minutes: TimeOfDay.now().minute,
      ),
      onSubmit: (dateTime) {
        setState(() {
          _selectedTime =
              TimeOfDay(hour: dateTime.hour, minute: dateTime.minute);
          _formattedTime = DateFormat.jm().format(dateTime);
        });
      },
      onCloseButtonPressed: () {
        print('Time picker closed');
      },
      bottomPickerTheme: BottomPickerTheme.plumPlate
    ).show(context);
  }

  Future<void> sendAttendanceRequest() async {
    final authProvider = Provider.of<LoginProvider>(context, listen: false);
    final token = authProvider.token;
    final reason = _reasonController.text.trim();

    if (_selectedDate == null || _selectedTime == null || _status.isEmpty) {
      showCustomSnackbar(
        context,
        title: 'Empty Fields',
        subtitle: 'Provide required data.',
        bgColor: Colors.red.shade900,
        icon: Icons.cancel_rounded,
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final nepaliDateTime = _selectedDate!.toNepaliDateTime();
    final nepaliDate = NepaliDateFormat('yyyy-MM-dd').format(nepaliDateTime);
    final timeFormatted24hr =
        '${_selectedTime!.hour.toString().padLeft(2, '0')}:${_selectedTime!.minute.toString().padLeft(2, '0')}:00';

    final body = jsonEncode({
      'loggedDate': _selectedDate.toString(),
      'nepaliLoggedDate': nepaliDate,
      'loggedTime': timeFormatted24hr,
      'status': _status,
      'reason': reason.isEmpty ? null : reason,
    });

    final url =
        '${ApiEndpoints.baseUrl}${ApiEndpoints.smallApiV1}${ApiEndpoints.attendanceUserRequest}';

    // Debug logs
    debugPrint('📤 Sending POST request to: $url');
    debugPrint('🔑 Authorization Token: $token');
    debugPrint('📦 Request Body: $body');

    try {
      final response = await http.post(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': '$token',
        },
        body: body,
      );

      // Debug response logs
      debugPrint('✅ Response Status Code: ${response.statusCode}');
      debugPrint('📨 Response Body: ${response.body}');

      if (response.statusCode == 200) {
        showCustomSnackbar(
          context,
          title: 'Success',
          subtitle: 'Application sent Successfully.',
          bgColor: Colors.green.shade900,
          icon: Icons.check_circle,
        );

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => Dashboard()),
        );
      } else {
        showCustomSnackbar(
          context,
          title: 'Error',
          subtitle: 'Try again later!',
          bgColor: Colors.red.shade900,
          icon: Icons.cancel_rounded,
        );
      }
    } catch (e) {
      debugPrint('❌ Exception occurred: $e');

      showCustomSnackbar(
        context,
        title: 'Error',
        subtitle: 'Try again later!',
        bgColor: Colors.red.shade900,
        icon: Icons.cancel_rounded,
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(
        titleText: 'Attendance Form',
        showLeadingIcon: true,
        onLeadingIconPressed: () {
          Navigator.pop(context);
        },
      ),
      backgroundColor: Colors.white,
      body: Padding(
        padding: EdgeInsets.all(20.0.w),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Card(
                color: Colors.white,
                surfaceTintColor: const Color.fromRGBO(242, 242, 242, 1.0),
                elevation: 0.2,
                child: Column(
                  children: [
                    Padding(
                      padding: EdgeInsets.all(8.0.w),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            "Date:",
                            style: TextStyle(
                                fontSize: 14.sp, fontWeight: FontWeight.bold),
                          ),
                          InkWell(
                            onTap: _pickDate,
                            child: Padding(
                              padding: EdgeInsets.all(8.0.w),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.calendar_month_rounded,
                                    size: 18.w,
                                    color: Colors.green.shade900,
                                  ),
                                  SizedBox(width: 8.w),
                                  Text(
                                    _selectedDate != null
                                        ? DateFormat('yyyy-MM-dd')
                                            .format(_selectedDate!)
                                        : "YYYY-MM-DD",
                                    style: TextStyle(
                                      fontSize: 14.sp,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.all(8.0.w),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            "Time:",
                            style: TextStyle(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          InkWell(
                            onTap: () => _pickTime(context),
                            child: Padding(
                              padding: EdgeInsets.all(8.0.w),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.access_time,
                                    size: 18.w,
                                    color: Colors.red.shade900,
                                  ),
                                  SizedBox(width: 8.w),
                                  Text(
                                    _formattedTime ?? "HH:MM A:M",
                                    style: TextStyle(
                                      fontSize: 14.sp,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 1.4.sp,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 20.h),
              // Status Dropdown Card
              Card(
                color: Colors.white,
                surfaceTintColor: const Color.fromRGBO(242, 242, 242, 1.0),
                elevation: 0.2,
                child: Padding(
                  padding: EdgeInsets.all(8.0.w),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Status:',
                          style: TextStyle(
                              fontSize: 14.sp, fontWeight: FontWeight.bold),
                        ),
                      ),
                      DropdownButton<String>(
                        value: _status,
                        dropdownColor: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(8.r),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() {
                              _status = val;
                            });
                          }
                        },
                        items: const [
                          DropdownMenuItem(value: 'IN', child: Text('IN')),
                          DropdownMenuItem(value: 'OUT', child: Text('OUT')),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 20.h),
              // Reason TextField
              Padding(
                padding: EdgeInsets.all(4.0.w),
                child: TextField(
                  controller: _reasonController,
                  maxLines: null,
                  keyboardType: TextInputType.multiline,
                  decoration: InputDecoration(
                    labelText: "Reason (optional)",
                    labelStyle: TextStyle(fontSize: 14.sp),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                  ),
                ),
              ),
              SizedBox(height: 20.h),
              // OK Button
              Center(
                child: _isLoading
                    ? const ProgressCircle()
                    : ElevatedButton(
                        onPressed: sendAttendanceRequest,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green, // Text color
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(6.r), // Border radius
                          ),
                        ),
                        child: Text(
                          'Apply',
                          style: TextStyle(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.bold,
                              color: Colors.white),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
