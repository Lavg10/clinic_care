import 'dart:convert'; // For JSON decoding
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:http/http.dart' as http;
import 'package:clinic_care/provider/login_provider.dart';
import 'package:clinic_care/services/constants.dart';
import 'package:clinic_care/widgets/appbar.dart';
import 'package:clinic_care/widgets/no_internet.dart';
import 'package:clinic_care/widgets/progress_circle.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

class NotificationLog extends StatefulWidget {
  const NotificationLog({super.key});

  @override
  State<NotificationLog> createState() => _NotificationLogState();
}

class _NotificationLogState extends State<NotificationLog> {
  List<Map<String, dynamic>> noticeData = [];
  bool isLoading = true;
  int? selectedIndex;

  @override
  void initState() {
    super.initState();
    fetchNoticeData();
  }

  String extractMonth(String dateString) {
    DateTime date = DateTime.parse(dateString);
    List<String> monthAbbreviations = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return monthAbbreviations[date.month - 1];
  }

  String extractDay(String dateString) {
    DateTime date = DateTime.parse(dateString);
    return date.day.toString().padLeft(2, '0');
  }

  String extractYear(String dateString) {
    DateTime date = DateTime.parse(dateString);
    return date.year.toString();
  }

  Future<void> fetchNoticeData() async {
    final authProvider = Provider.of<LoginProvider>(context, listen: false);
    final token = authProvider.token;
    final url = Uri.parse(
        '${ApiEndpoints.baseUrl}${ApiEndpoints.smallApiV1}${ApiEndpoints.getNotice}');

    try {
      debugPrint("Fetching notice data with URL: $url");

      final response = await http.get(
        url,
        headers: {
          'Authorization': '$token',
          'Content-Type': 'application/json',
        },
      );

      debugPrint("Response status code: ${response.statusCode}");

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        debugPrint("Response data: $data");

        if (data['data'] != null) {
          if (!mounted) return;
          setState(() {
            // Parse the notice data
            noticeData =
                List<Map<String, dynamic>>.from(data['data'].map((notice) {
              return {
                'title': notice['notice_heading'],
                'body': removeHtmlTags(notice['notice_detail']),
                'day': extractDay(notice['date']),
                'month': extractMonth(notice['date']),
                'year': extractYear(notice['date']),
                'file': notice['file_urls'] ?? [],
                'is_image': notice['is_image']
              };
            }));
            debugPrint("Notice Data: $noticeData");
            isLoading = false;
          });
        } else {
          if (!mounted) return;
          setState(() {
            isLoading = false;
          });
          debugPrint("Error: Failed to fetch notices (No 'data' found).");
        }
      } else {
        if (!mounted) return;
        setState(() {
          isLoading = false;
        });
        debugPrint("Error: Response status code is ${response.statusCode}");
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
      });
      debugPrint("Error: $e");
    }
  }

  String removeHtmlTags(String htmlText) {
    final exp = RegExp(r"<[^>]*>", multiLine: true, caseSensitive: true);
    return htmlText.replaceAll(exp, '');
  }

  void _showNotificationDialog(BuildContext context, String title, String body,
      date, month, year, List<String> fileUrls) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          title: Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14.0.sp,
            ),
          ),
          content: SingleChildScrollView(
            child: ListBody(
              children: <Widget>[
                Text(
                  body,
                  style: TextStyle(
                    color: Colors.grey.shade700,
                    fontSize: 12.0.sp,
                    height: 1.4,
                  ),
                ),
                if (fileUrls.isNotEmpty) ...[
                  SizedBox(height: 12.h),
                  Text(
                    'Attachments',
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  ...fileUrls.map((url) {
                    final ext = url.split('.').last.toLowerCase().split('?').first;
                    final isImage = ['jpg', 'jpeg', 'png', 'webp', 'gif'].contains(ext);
                    final fileName = Uri.tryParse(url)?.pathSegments.isNotEmpty == true
                        ? Uri.parse(url).pathSegments.last
                        : 'Attachment';
                    return Padding(
                      padding: EdgeInsets.only(bottom: 8.h),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(8.r),
                        onTap: () async {
                          if (isImage) {
                            showDialog(
                              context: dialogContext,
                              builder: (_) => GestureDetector(
                                onTap: () => Navigator.of(dialogContext).pop(),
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
                          } else {
                            final uri = Uri.parse(url);
                            await launchUrl(uri, mode: LaunchMode.externalApplication);
                          }
                        },
                        child: Container(
                          padding: EdgeInsets.all(8.w),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey.shade300),
                            borderRadius: BorderRadius.circular(8.r),
                          ),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6.r),
                                child: isImage
                                    ? Image.network(
                                        url,
                                        width: 56.w,
                                        height: 56.w,
                                        fit: BoxFit.cover,
                                        errorBuilder: (context, error, stackTrace) {
                                          return Container(
                                            width: 56.w,
                                            height: 56.w,
                                            color: Colors.grey.shade100,
                                            child: Icon(Icons.broken_image_outlined,
                                                color: Colors.grey.shade600),
                                          );
                                        },
                                      )
                                    : Container(
                                        width: 56.w,
                                        height: 56.w,
                                        color: Colors.blue.shade50,
                                        child: Icon(Icons.insert_drive_file_outlined,
                                            color: Colors.blue.shade700, size: 30.w),
                                      ),
                              ),
                              SizedBox(width: 10.w),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      fileName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12.sp,
                                        fontWeight: FontWeight.w500,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    SizedBox(height: 2.h),
                                    Text(
                                      isImage ? 'Tap to view image' : 'Tap to open file',
                                      style: TextStyle(fontSize: 11.sp, color: Colors.grey.shade600),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(Icons.open_in_new, size: 18.w, color: Colors.grey.shade600),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ],
            ),
          ),
          actions: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.calendar_month_rounded,
                      size: 22.w,
                          color: const Color(0xFF2563EB),
                    ),
                    SizedBox(width: 4.w),
                    Text(
                      '$date $month, $year',
                      style: TextStyle(fontSize: 12.0.sp),
                    )
                  ],
                ),
                TextButton(
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6.r),
                    ),
                  ),
                  child: Text(
                    'OK',
                    style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.bold,
                        color: Colors.white),
                  ),
                ),
              ],
            ),
          ],
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8.0.r),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: CustomAppBar(
        titleText: 'Notice',
        showLeadingIcon: true,
        onLeadingIconPressed: () {
          Navigator.pop(context);
        },
      ),
      body: Padding(
        padding: EdgeInsets.all(10.0.w),
        child: isLoading
            ? const ProgressCircle()
            : noticeData.isEmpty
                ? const Center(
                    child: LottieNoDataWidget(animationPath: 'no_data.json'))
                : ListView.builder(
                    itemCount: noticeData.length,
                    itemBuilder: (context, index) {
                      final notification = noticeData[index];
                      final fileUrls = notification['file'];
                      final fileUrl = (fileUrls != null && fileUrls.isNotEmpty)
                          ? fileUrls[0]
                          : null;
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            selectedIndex = index;
                          });
                          _showNotificationDialog(
                              context,
                              notification['title'],
                              notification['body'],
                              notification['day'],
                              notification['month'],
                              notification['year'],
                              List<String>.from(notification['file'] ?? []));
                        },
                        child: Padding(
                          padding: EdgeInsets.only(bottom: 8.0.h),
                          child: Card(
                            color: Colors.white, // Set the card color to white
                            elevation: 0.3,
                            shape: RoundedRectangleBorder(
                              side: BorderSide(
                                color: selectedIndex == index
                                    ? const Color.fromARGB(255, 2, 75, 231)
                                    : Colors.transparent,
                                width: 1.3.w,
                              ),
                              borderRadius: BorderRadius.circular(8.0.r),
                            ),
                            child: ListTile(
                              contentPadding: EdgeInsets.all(8.0.w),
                              leading: Padding(
                                padding:
                                    EdgeInsets.symmetric(horizontal: 8.0.w),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        notification['day'] ?? '',
                                        style: TextStyle(
                                          color: Colors.grey.shade600,
                                          fontSize: 12.0.sp,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    Flexible(
                                      child: Text(
                                        notification['month'] ?? '',
                                        style: TextStyle(
                                          color: Colors.grey.shade600,
                                          fontSize: 12.0.sp,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              title: Padding(
                                padding: EdgeInsets.only(bottom: 8.0.w),
                                child: Text(
                                  notification['title'] ?? '',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize:
                                        14.0.sp, // Use ScreenUtil for font size
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              subtitle: Text(
                                notification['body'] ?? '',
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 12.0.sp,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: fileUrl != null
                                  ? (notification['is_image'] == 1
                                      ? ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(4.0.r),
                                          child: Image.network(
                                            fileUrl,
                                            width: 60.0.w,
                                            height: 60.0.h,
                                            fit: BoxFit.cover,
                                            errorBuilder:
                                                (context, error, stackTrace) {
                                              return ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(
                                                        4.0.r),
                                                child: Image.asset(
                                                  'assets/nccs_purple.png',
                                                  width: 60.0.w,
                                                  height: 60.0.h,
                                                  fit: BoxFit.contain,
                                                ),
                                              );
                                            },
                                          ),
                                        )
                                       : Icon(
                                           Icons.description_outlined,
                                           color: Colors.blue,
                                           size: 30.w,
                                         ))
                                  : null,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}
