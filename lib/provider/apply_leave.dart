import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:clinic_care/provider/login_provider.dart';
import 'dart:convert';
import 'dart:io';
import 'package:clinic_care/services/constants.dart';
import 'package:nepali_utils/nepali_utils.dart';
import 'package:provider/provider.dart';

class ApplyLeaveService {
  final int employeeID;
  final String leaveTypeDay;
  final String startDate;
  final String endDate;
  final String requestDate;
  final String reason;
  final String totalLeaveDays;
  final String leaveTypeId;
  final File attachmentFile; // Made non-nullable since it's required

  ApplyLeaveService({
    required this.startDate,
    required this.endDate,
    required this.reason,
    required this.employeeID,
    required this.requestDate,
    required this.totalLeaveDays,
    required this.leaveTypeId,
    required this.leaveTypeDay,
    required this.attachmentFile, // Now required, not optional
  });

  Future<String> leaveApply(BuildContext context) async {
    try {
      final authProvider = Provider.of<LoginProvider>(context, listen: false);
      final token = authProvider.token;

      if (token == null) {
        debugPrint('Error: Bearer token is null.');
        return "-1";
      }

      // Convert AD date to Nepali date
      DateTime parsedStartDate = DateTime.parse(startDate);
      DateTime parsedEndDate = DateTime.parse(endDate);

      NepaliDateTime nepaliStartDate = parsedStartDate.toNepaliDateTime();
      NepaliDateTime nepaliEndDate = parsedEndDate.toNepaliDateTime();

      String formattedNepaliStartDate =
      NepaliDateFormat("yyyy-MM-dd").format(nepaliStartDate);
      String formattedNepaliEndDate =
      NepaliDateFormat("yyyy-MM-dd").format(nepaliEndDate);

      debugPrint(
          '${ApiEndpoints.baseUrl}${ApiEndpoints.smallApiV1}${ApiEndpoints.leaveMain}${ApiEndpoints.applyLeave}');

      // Always use multipart request since attachment is required
      var request = http.MultipartRequest(
        'POST',
        Uri.parse(
            '${ApiEndpoints.baseUrl}${ApiEndpoints.smallApiV1}${ApiEndpoints.leaveMain}${ApiEndpoints.applyLeave}'),
      );

      // Add headers
      request.headers.addAll({
        'Authorization': token,
      });

      // Add form fields
      request.fields.addAll({
        "employee_id": employeeID.toString(),
        "leave_type_day": leaveTypeDay,
        "startDate": startDate,
        "endDate": endDate,
        "nepaliStartDate": formattedNepaliStartDate,
        "nepaliEndDate": formattedNepaliEndDate,
        "requestDate": requestDate,
        "reason": reason,
        "totalLeaveDays": totalLeaveDays,
        "leaveType": leaveTypeId,
      });

      // Add file - using "attachments" as field name as requested
      var multipartFile = await http.MultipartFile.fromPath(
        'attachments', // Changed from 'attachment' to 'attachments'
        attachmentFile.path,
      );
      request.files.add(multipartFile);

      debugPrint("Multipart request with attachment file: ${attachmentFile.path}");
      debugPrint("File size: ${attachmentFile.lengthSync()} bytes");

      // Send the request
      var streamedResponse = await request.send();
      var res = await http.Response.fromStream(streamedResponse);

      // Debug print the request details
      debugPrint("Request Fields: ${request.fields}");
      debugPrint("Request Files: ${request.files.map((f) => f.field + ': ' + f.filename.toString()).join(', ')}");

      if (res.statusCode == 200) {
        final dynamic response = jsonDecode(res.body);
        debugPrint('Response: $response');
        if (response is Map<String, dynamic>) {
          final String code = response['code'].toString();
          debugPrint('Code: $code');
          if (code == "1") {
            return "1"; // Return "1" for success
          } else {
            return "-1"; // Return "-1" for unexpected code
          }
        } else {
          debugPrint('Error: Invalid response format.');
          return "-1"; // Return "-1" for invalid response format
        }
      } else {
        debugPrint('Error: HTTP Status Code ${res.statusCode}');
        debugPrint('Response body: ${res.body}');
        return "-1"; // Return "-1" for non-200 status code
      }
    } catch (e) {
      debugPrint('Error on catch: ${e.toString()}');
      return "-1"; // Return "-1" for catch block error
    }
  }
}