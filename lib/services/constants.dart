import 'dart:ui';

import 'package:clinic_care/services/org_config_service.dart';

class ApiEndpoints {
  // static String baseUrl = 'http://192.168.1.48:8001';
  static String baseUrl = 'https://lms.nccs.edu.np';
  static String companyName = 'NCCS';
  static String logoUrl = '';
  static const String login = '/api/login';
  static const String apiV1 = '/api/V1';
  static const String smallApiV1 = '/api/v1';
  static const String termsAndConditionsShow = '/terms-and-conditions/show';
  static const String termsAndConditionsUpdate = '/terms-and-conditions/update';
  static const String show = '/show';
  static const String update = '/update';
  static const String profile = '/profile';
  static const String personal = '/personal';
  static const String contact = '/contact';
  static const String address = '/address';
  static const String insurance = '/medical/insurance';
  static const String relation = '/relation';
  static const String document = '/document';
  static const String leaveMain = '/leave';
  static const String applyLeave = '/apply';
  static const String historyLeave = '/history';
  static const String getNotice = '/notice';
  static const String getCalendar = '/getCalendar/';
  static const String changePassword = '/password/change';
  static const String attendanceMain = '/attendance';
  static const String attendancePunch = '/punch';
  static const String leaveRequest = '/leave/getLeaveRequests';
  static const String attendanceRequest = '/attendance/getAttendanceRequests';
  static const String attendanceUserRequest = '/attendance/request';
  static const String latestLeaveLog = '/leave/getRecentLeave';
  static const String yearlyLeaveLog = '/leave/history';
  static const String attendanceLog = '/attendance/log';
  static const String attendanceChart = '/attendance/chart';
  static const String leaveStatus = '/leave/updateStatus';
  static const String attendanceStatus = '/attendance/updateStatus';
  static const String IP = 'https://ipinfo.io/json';
  static const Color nccsColor = Color.fromRGBO(45, 108, 176, 1);

  // static const Color nccsColor = Color(0xFF0D94E8);

  static Future<void> loadOrgConfig() async {
    final config = await OrgConfigService.load();
    if (config == null) return;
    if (config.baseUrl.isNotEmpty) baseUrl = config.baseUrl;
    if (config.companyName.isNotEmpty) companyName = config.companyName;
    logoUrl = config.logoUrl;
  }

  ///TODO: Add forgot password endpoints here
  static const String forgotPasswordSendOtp = '/forgot-password/send-otp';
  static const String forgotPasswordVerifyOtp = '/forgot-password/verify-otp';
  static const String forgotPasswordReset = '/forgot-password/reset';
}
