import 'dart:convert'; // For JSON decoding
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:http/http.dart' as http;
import 'package:clinic_care/provider/login_provider.dart';
import 'package:clinic_care/screens/dashboard.dart';
import 'package:clinic_care/services/constants.dart';
import 'package:clinic_care/widgets/appbar.dart';
import 'package:clinic_care/widgets/no_internet.dart';
import 'package:clinic_care/widgets/progress_circle.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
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
      date, month, year, List<String> fileUrls, int isImage) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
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
                    color: Colors.grey.shade600,
                    fontSize: 12.0.sp,
                  ),
                ),
                SizedBox(height: 4.0.h),
                if (fileUrls.isNotEmpty) ...[
                  Column(
                    children: fileUrls.map((url) {
                      final ext = url.split('.').last.toLowerCase();
                      final isImage = ['jpg', 'jpeg', 'png'].contains(ext);

                      return Padding(
                        padding: EdgeInsets.only(bottom: 2.0.h),
                        child: GestureDetector(
                          onTap: () {
                            if (isImage) {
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
                                        errorBuilder:
                                            (context, error, stackTrace) {
                                          return Icon(Icons.broken_image,
                                              color: Colors.white, size: 60.sp);
                                        },
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            } else {
                              launchUrl(Uri.parse(url),
                                  mode: LaunchMode.externalApplication);
                            }
                          },
                          child: Padding(
                            padding: EdgeInsets.symmetric(vertical: 8.0.h),
                            child: ClipRRect(
                                borderRadius: BorderRadius.circular(4.0.r),
                                child: isImage
                                    ? Image.network(
                                        url,
                                        width: 100.0.w,
                                        height: 100.0.h,
                                        fit: BoxFit.contain,
                                        errorBuilder:
                                            (context, error, stackTrace) {
                                          return Image.asset(
                                            'assets/nccs_purple.png',
                                            width: 100.0.w,
                                            height: 100.0.h,
                                            fit: BoxFit.contain,
                                          );
                                        },
                                      )
                                     : Icon(
                                         Icons.description_outlined,
                                         color: Colors.blue,
                                         size: 80.w,
                                       )),
                          ),
                        ),
                      );
                    }).toList(),
                  )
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
                      color: const Color.fromRGBO(155, 102, 252, 1.0),
                    ),
                    SizedBox(
                      width: 4.w,
                    ),
                    Text(
                      '$date $month, $year',
                      style: TextStyle(
                        fontSize: 12.0.sp,
                      ),
                    )
                  ],
                ),
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color.fromRGBO(155, 102, 252, 1.0),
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
                              List<String>.from(notification['file'] ?? []),
                              notification['is_image']);
                        },
                        child: Padding(
                          padding: EdgeInsets.only(bottom: 8.0.h),
                          child: Card(
                            color: Colors.white, // Set the card color to white
                            elevation: 0.3,
                            shape: RoundedRectangleBorder(
                              side: BorderSide(
                                color: selectedIndex == index
                                    ? const Color.fromRGBO(155, 102, 252, 1.0)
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
