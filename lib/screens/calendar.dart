import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:clinic_care/provider/login_provider.dart';
import 'package:clinic_care/screens/dashboard.dart';
import 'package:clinic_care/services/constants.dart';
import 'package:clinic_care/widgets/appbar.dart';
import 'package:clinic_care/widgets/no_internet.dart';
import 'package:clinic_care/widgets/progress_circle.dart';
import 'package:nepali_utils/nepali_utils.dart';
import 'package:provider/provider.dart';

class Calendar extends StatefulWidget {
  const Calendar({super.key});

  @override
  State<Calendar> createState() => _CalendarState();
}

class _CalendarState extends State<Calendar> {
  final List<String> months = [
    "Baishak",
    "Jestha",
    "Ashar",
    "Shrawan",
    "Bhadra",
    "Ashwin",
    "Kartik",
    "Mangsir",
    "Poush",
    "Magh",
    "Falgun",
    "Chaitra"
  ];

  int getCurrentMonthIndex() {
    final NepaliDateTime currentDate = NepaliDateTime.now();
    final String currentMonth = months[currentDate.month - 1];
    return months.indexOf(currentMonth);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(
        titleText: 'Calendar',
        showLeadingIcon: true,
      ),
      backgroundColor: Colors.white,
      body: DefaultTabController(
        length: months.length,
        initialIndex: getCurrentMonthIndex(),
        child: Column(
          children: [
            Container(
              constraints: BoxConstraints.expand(height: 50.h),
              color: Colors.grey.shade50,
              child: TabBar(
                tabAlignment: TabAlignment.start,
                isScrollable: true,
                indicatorColor: ApiEndpoints.nccsColor,
                labelColor: Colors.black,
                tabs: months.map((String month) {
                  return Padding(
                    padding: EdgeInsets.all(2.0.w),
                    child: Container(
                      margin: EdgeInsets.all(2.0.w),
                      child: Container(
                        margin: EdgeInsets.all(2.0.w),
                        child: Tab(
                          child: Padding(
                            padding: EdgeInsets.all(2.0.w),
                            child: Text(
                              month,
                              style: TextStyle(
                                fontSize: 14.sp,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5.sp,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            Expanded(
              child: TabBarView(
                children: months.map((String month) {
                  return MonthPage(month: month, months: months);
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MonthPage extends StatefulWidget {
  final String month;
  final List<String> months;

  const MonthPage({super.key, required this.month, required this.months});

  @override
  MonthPageState createState() => MonthPageState();
}

class MonthPageState extends State<MonthPage> {
  List<dynamic> calendarData = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchData(widget.month);
  }

  Future<void> fetchData(String selectedMonth) async {
    final authProvider = Provider.of<LoginProvider>(context, listen: false);
    final token = authProvider.token;
    final url = Uri.parse(
        '${ApiEndpoints.baseUrl}${ApiEndpoints.smallApiV1}${ApiEndpoints.getCalendar}${widget.months.indexOf(selectedMonth) + 1}');
    print(url);
    final response = await http.get(
      url,
      headers: {
        'Authorization': '$token',
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      final List<dynamic> responseData = json.decode(response.body);
      setState(() {
        calendarData = responseData;
        isLoading = false;
      });
    } else {
      await Future.delayed(const Duration(seconds: 3));
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  String padZero(int value) {
    return value < 10 ? '0$value' : value.toString();
  }

  @override
  Widget build(BuildContext context) {
    return isLoading
        ? const ProgressCircle()
        : calendarData.isEmpty
            ? const Center(
                child: LottieNoDataWidget(animationPath: "no_data.json"))
            : ListView.builder(
                itemCount: calendarData.length,
                itemBuilder: (context, index) {
                  final item = calendarData[index];
                  Color colorSet;
                  if (item['Type'] == 'P') {
                    colorSet = const Color.fromRGBO(245, 1, 1, 1.0);
                  } else if (item['Type'] == 'N') {
                    colorSet = ApiEndpoints.nccsColor;
                  } else {
                    colorSet = Colors.green.shade900;
                  }
                  return SingleChildScrollView(
                    child: Column(
                      children: [
                        ListTile(
                          leading: Container(
                            width: 60.w,
                            height: 60.w,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: colorSet, width: 1.2.w),
                              color: Colors.white,
                            ),
                            child: Padding(
                              padding: EdgeInsets.all(6.w),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        padZero(
                                            int.parse(item['Date'] as String)),
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: colorSet,
                                          fontSize: 11.sp,
                                        ),
                                        textAlign: TextAlign.center,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                  Flexible(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        '${item['Day']}'
                                            .substring(0, 3)
                                            .toUpperCase(),
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: colorSet,
                                          letterSpacing: -0.4.sp,
                                          fontSize: 10.sp,
                                        ),
                                        textAlign: TextAlign.center,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          title: Padding(
                            padding: EdgeInsets.only(
                                left: 15.0.w, top: 2.0.h, right: 10.0.w),
                            child: Text(
                              item['Title'] ?? '',
                              style: TextStyle(
                                fontSize: 12.sp,
                                fontWeight: FontWeight.bold,
                                color: colorSet,
                                letterSpacing: 0.4.sp,
                                height: 1.5.h,
                              ),
                            ),
                          ),
                          subtitle: Padding(
                            padding: EdgeInsets.only(left: 15.0.w, top: 8.0.h),
                            child: Text(
                              DateFormat('dd-MMM-yy')
                                  .format(DateTime.parse(item['English_Date'])),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.4.sp,
                                fontSize: 12.0.sp,
                                // color: colorSet,
                              ),
                            ),
                          ),
                        ),
                        Divider(height: 4.h, thickness: 1.r),
                      ],
                    ),
                  );
                },
              );
  }
}
