import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:clinic_care/screens/admin_option.dart';
import 'package:clinic_care/widgets/appbar.dart';
import 'package:clinic_care/widgets/no_internet.dart';
import 'package:clinic_care/widgets/progress_circle.dart';
import 'package:nepali_utils/nepali_utils.dart';
import 'package:clinic_care/services/constants.dart';

class AdminTimeLogs extends StatefulWidget {
  const AdminTimeLogs({Key? key}) : super(key: key);

  @override
  State<AdminTimeLogs> createState() => _AdminTimeLogsState();
}

class _AdminTimeLogsState extends State<AdminTimeLogs>
    with TickerProviderStateMixin {
  late TabController _monthTabController;
  late TabController _dayTabController;
  late TabController _logTypeTabController;
  int selectedMonth = DateTime.now().month;
  int selectedDay = DateTime.now().day;
  String? errorMessage;
  bool isLoading = true;
  List<dynamic> attendanceLogs = [];
  List<dynamic> leaveLogs = [];
  late List<String> nepaliYears;
  String? _selectedDepartment;
  String? _selectedEmployee;
  DateTime? selectedDate;
  late String _selectedYear;

  // Sample departments and employees
  final Map<String, List<String>> departmentsEmployees = {
    'Admin': [
      'Karishma Manandhar',
      'Rajesh Hamal',
      'Dilip Rayamajhi',
      'Shiva Hari Poudel',
      'Bhanu A'
    ],
    'College': [
      'Priyanka Karki',
      'Sushil Raj Pandey',
      'Madhav Prasad Ghimire',
      'Jharana Thapa',
      'Suman Pokhrel'
    ],
    'Kitchen': [
      'Barsha Raut',
      'Anmol KC',
      'Sanjay Gupta',
      'Namrata Shrestha',
      'Aashma Biswakarma'
    ],
    'School': [
      'Shristi Shrestha',
      'Paul Shah',
      'Maitreyee Sapkota',
      'Niruta Singh',
      'Keki Adhikari'
    ],
    'Software': [
      'Namrata Shrestha',
      'Arjun Kunwar',
      'Rekha Thapa',
      'Saugat Malla',
      'Shubhi Sharma'
    ],
  };

  List<Map<String, dynamic>> allAttendanceLogs = [
    {
      "id": 32573,
      "employee_name": "Shubhi Sharma",
      "organization_id": 2,
      "logged_date": "2025-02-21",
      "logged_time": "09:18:35",
      "status": "In"
    },
    {
      "id": 32574,
      "employee_name": "Shubhi Sharma",
      "organization_id": 2,
      "logged_date": "2025-02-21",
      "logged_time": "17:45:00",
      "status": "Out"
    },
  ];

  List<Map<String, dynamic>> allLeaveLogs = [
    {
      "id": 96,
      "leave_type": "Casual",
      "leave_type_day": "Full Day",
      "request_date": "2025-03-17",
      "start_date": "2024-12-17",
      "end_date": "2024-12-17",
      "total_days": "1.0",
      "status": "Approved",
    },
    {
      "id": 97,
      "leave_type": "Casual",
      "leave_type_day": "Full Day",
      "request_date": "2025-03-17",
      "start_date": "2024-12-17",
      "end_date": "2024-12-17",
      "total_days": "1.0",
      "status": "Approved",
    },
  ];

  List<String> employeeList = [];

  @override
  void initState() {
    super.initState();
    _monthTabController =
        TabController(length: 12, vsync: this, initialIndex: selectedMonth - 1);
    _dayTabController = TabController(
        length: getDaysInMonth(selectedMonth),
        vsync: this,
        initialIndex: selectedDay - 1);
    _logTypeTabController = TabController(length: 2, vsync: this);
    _fetchLogsData();
    final NepaliDateTime currentNepaliDate = NepaliDateTime.now();
    _selectedYear = currentNepaliDate.year.toString();
    nepaliYears = [_selectedYear, (currentNepaliDate.year - 1).toString()];
    if (departmentsEmployees.isNotEmpty) {
      _selectedDepartment = departmentsEmployees.keys.first;
      employeeList = departmentsEmployees[_selectedDepartment] ?? [];
      if (employeeList.isNotEmpty) {
        _selectedEmployee = employeeList.first;
      }
    }
  }

  @override
  void dispose() {
    _monthTabController.dispose();
    _dayTabController.dispose();
    _logTypeTabController.dispose();
    super.dispose();
  }

  int getDaysInMonth(int month) {
    final now = DateTime.now();
    DateTime firstDayOfNextMonth = DateTime(now.year, month + 1, 1);
    return firstDayOfNextMonth.subtract(const Duration(days: 1)).day;
  }

  String getMonthName(int index) {
    const months = [
      'JAN',
      'FEB',
      'MAR',
      'APR',
      'MAY',
      'JUN',
      'JUL',
      'AUG',
      'SEP',
      'OCT',
      'NOV',
      'DEC'
    ];
    return months[index];
  }

  Future<void> _fetchLogsData() async {
    setState(() {
      isLoading = true;
    });

    try {
      attendanceLogs = allAttendanceLogs.where((log) {
        DateTime date = DateTime.parse(log['logged_date']);
        return date.month == selectedMonth && date.day == selectedDay;
      }).toList();

      leaveLogs = allLeaveLogs.where((log) {
        DateTime date = DateTime.parse(log['request_date']);
        return date.month == selectedMonth && date.day == selectedDay;
      }).toList();

      errorMessage = null;
    } catch (e) {
      errorMessage = "Something went wrong while filtering logs.";
    }

    setState(() {
      isLoading = false;
    });
  }

  // Future<void> _fetchOnlineLogsData() async {
  //   setState(() {
  //     isLoading = true;
  //   });
  //
  //   try {
  //     final authProvider = Provider.of<LoginProvider>(context, listen: false);
  //     final token = authProvider.token;
  //
  //     final response = await http.post(
  //       Uri.parse(
  //         '${ApiEndpoints.baseUrl}${ApiEndpoints.smallApiV1}${ApiEndpoints.adminlogs}/$_selectedYear',
  //       ),
  //       headers: {
  //         'Content-Type': 'application/json',
  //         'Authorization': '$token',
  //       },
  //       body: jsonEncode({
  //         'department': _selectedDepartment,
  //         'employee_name': _selectedEmployee,
  //       }),
  //     );
  //
  //     if (response.statusCode == 200) {
  //       final data = jsonDecode(response.body);
  //
  //       // Assuming API returns a structure with 'attendance_logs' and 'leave_logs'
  //       List<dynamic> attendanceData = data['attendance_logs'] ?? [];
  //       List<dynamic> leaveData = data['leave_logs'] ?? [];
  //
  //       attendanceLogs = attendanceData.where((log) {
  //         DateTime date = DateTime.parse(log['logged_date']);
  //         return date.month == selectedMonth && date.day == selectedDay;
  //       }).toList();
  //
  //       leaveLogs = leaveData.where((log) {
  //         DateTime date = DateTime.parse(log['request_date']);
  //         return date.month == selectedMonth && date.day == selectedDay;
  //       }).toList();
  //
  //       errorMessage = null;
  //     } else {
  //       errorMessage = "Failed to fetch logs: ${response.statusCode}";
  //     }
  //   } catch (e) {
  //     errorMessage = "Error: $e";
  //   }
  //
  //   setState(() {
  //     isLoading = false;
  //   });
  // }


  void _onMonthChanged(int index) {
    setState(() {
      selectedMonth = index + 1;
      int maxDays = getDaysInMonth(selectedMonth);
      if (selectedDay > maxDays) {
        errorMessage = "Date Exceeds for this Month";
        selectedDay = maxDays;
      } else {
        errorMessage = null;
      }
      _dayTabController = TabController(
        length: maxDays,
        vsync: this,
        initialIndex: selectedDay - 1,
      );
      _fetchLogsData();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(
        titleText: 'Logs',
        showLeadingIcon: true,
        onLeadingIconPressed: () {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => const AdminOption()),
                (Route<dynamic> route) => false,
          );
        },
      ),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.0.w),
            child: Row(
              children: [
                Flexible(
                  flex: 2,
                  child: Row(
                    children: [
                      Icon(
                        Icons.home_work_rounded,
                        color: ApiEndpoints.nccsColor,
                        size: 20.w,
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors
                                .grey.shade100, // Set background color to green
                            borderRadius: BorderRadius.circular(
                                12), // Rounded corners with radius 12
                          ),
                          child: DropdownButton<String>(
                            value: _selectedDepartment,
                            isExpanded: true,
                            dropdownColor: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(8.r),
                            items: departmentsEmployees.keys.map((String dept) {
                              return DropdownMenuItem<String>(
                                value: dept,
                                child: Padding(
                                  padding: EdgeInsets.only(left: 8.0.w),
                                  child: Text(
                                    dept,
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
                                _selectedDepartment = newValue!;
                                employeeList =
                                    departmentsEmployees[_selectedDepartment]!;
                                _selectedEmployee = employeeList.first;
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
                SizedBox(width: 22.w),
                Flexible(
                  child: Row(
                    children: [
                      Icon(
                        Icons.calendar_today_rounded,
                        color: ApiEndpoints.nccsColor,
                        size: 20.w,
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors
                                .grey.shade100, // Set background color to green
                            borderRadius: BorderRadius.circular(
                                12), // Rounded corners with radius 12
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
                                // leaveData = fetchLeaveData();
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
              ],
            ),
          ),
          SizedBox(height: 8.h),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 80.w),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(
                  Icons.person,
                  color: ApiEndpoints.nccsColor,
                  size: 20.w,
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color:
                          Colors.grey.shade100, // Set background color to green
                      borderRadius: BorderRadius.circular(
                          12), // Rounded corners with radius 12
                    ),
                    child: DropdownButton<String>(
                      value: _selectedEmployee,
                      isExpanded: true,
                      dropdownColor: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(8.r),
                      items: employeeList.map((String employee) {
                        return DropdownMenuItem<String>(
                          value: employee,
                          child: Padding(
                            padding: EdgeInsets.only(left: 8.0.w),
                            child: Text(
                              employee,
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
                          _selectedEmployee = newValue!;
                          // leaveData = fetchLeaveData();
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
          Divider(
            color: Colors.grey.shade400,
            thickness: 1.0.h,
          ),
          Container(
            constraints: BoxConstraints.expand(height: 50.h),
            color: Colors.grey.shade50,
            child: TabBar(
              tabAlignment: TabAlignment.start,
              controller: _monthTabController,
              indicatorColor: ApiEndpoints.nccsColor,
              labelColor: ApiEndpoints.nccsColor,
              isScrollable: true,
              tabs: List.generate(12, (index) {
                return Tab(
                    child: Text(
                  getMonthName(index),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2.w,
                    fontSize: 14.sp,
                  ),
                ));
              }),
              onTap: _onMonthChanged,
            ),
          ),
          // Attendance/Leave TabBar
          Container(
            constraints: BoxConstraints.expand(height: 50.h),
            color: Colors.grey.shade50,
            child: TabBar(
              controller: _logTypeTabController,
              indicatorColor: ApiEndpoints.nccsColor,
              labelColor: Colors.black,
              tabs: [
                Tab(
                  child: Text(
                    'Attendance',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.2.w,
                      fontSize: 14.sp,
                    ),
                  ),
                ),
                Tab(
                  child: Text(
                    'Leave',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.2.w,
                      fontSize: 14.sp,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Content
          Expanded(
            child: Center(
              child: isLoading
                  ? const ProgressCircle()
                  : errorMessage != null
                      ? const Center(
                          child:
                              LottieNoDataWidget(animationPath: "no_data.json"))
                      : TabBarView(
                          controller: _logTypeTabController,
                          children: [
                            // Attendance Tab View
                            attendanceLogs.isNotEmpty
                                ? ListView.builder(
                              itemCount: attendanceLogs.length,
                              itemBuilder: (context, index) {
                                var log = attendanceLogs[index];
                                DateTime logDate = DateTime.parse(log['logged_date']);
                                String formattedTime = log['logged_time'].substring(0, 5);
                                return ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: Colors.grey.shade200,
                                    child: Text(
                                      logDate.day.toString(),
                                      style: TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  title: Text(
                                    formattedTime,
                                    style: TextStyle(fontWeight: FontWeight.w600),
                                  ),
                                  trailing: Text(
                                    log['status'],
                                    style: TextStyle(
                                      color: log['status'] == 'In' ? Colors.green : Colors.red,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                );
                              },
                            )
                                : const Center(child: LottieNoDataWidget(animationPath: "no_data.json")),


                            // Leave Tab View
                            leaveLogs.isNotEmpty
                                ? ListView.builder(
                              itemCount: leaveLogs.length,
                              itemBuilder: (context, index) {
                                var log = leaveLogs[index];
                                DateTime requestDate = DateTime.parse(log['request_date']);
                                return ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: Colors.grey.shade200,
                                    child: Text(
                                      requestDate.day.toString(),
                                      style: TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  title: Text(
                                    log['leave_type'],
                                    style: TextStyle(fontWeight: FontWeight.w600),
                                  ),
                                  trailing: Text(
                                    log['status'],
                                    style: TextStyle(
                                      color: log['status'] == 'Approved' ? Colors.green : Colors.red,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                );
                              },
                            )
                                : const Center(child: LottieNoDataWidget(animationPath: "no_data.json")),

                          ],
                        ),
            ),
          ),
        ],
      ),
    );
  }
}
