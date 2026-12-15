import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:http/http.dart' as http;
import 'package:clinic_care/provider/login_provider.dart';
import 'package:clinic_care/services/constants.dart';
import 'package:clinic_care/widgets/shimmer.dart';
import 'package:provider/provider.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

class LeaveChart extends StatefulWidget {
  const LeaveChart({super.key});
  @override
  State<LeaveChart> createState() => LeaveChartState();
}

class LeaveChartState extends State<LeaveChart> {
  double totalNCCSDays = 0;
  double availableLeave = 0;
  double usedLeave = 0;
  double unpaidLeave = 0;
  List leaveData = [];
  bool _isLoading = true;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    fetchData();
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> refreshData() async {
    if (!mounted) return;
    await fetchData();
  }

  Future<void> fetchData() async {
    print('Refreshing Leave Chart');
    try {
      final authProvider = Provider.of<LoginProvider>(context, listen: false);
      int? userId = authProvider.userData?['Employee']['employee_id'];

      if (userId == null) return;

      final response = await http.get(
        Uri.parse('${ApiEndpoints.baseUrl}/api/v1/refreshDashboard/$userId'),
        headers: {
          'Authorization': authProvider.token ?? '',
          'Content-Type': 'application/json',
        },
      );
      debugPrint('${ApiEndpoints.baseUrl}/api/v1/refreshDashboard/$userId');
      debugPrint(response.body);
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        // Calculate working days: totalDays - totalHolidays
        double totalDays =
            (data['totalDays'] is num) ? data['totalDays'].toDouble() : 0;
        double totalHolidays = (data['totalHolidays'] is num)
            ? data['totalHolidays'].toDouble()
            : 0;
        double workingDays = totalDays - totalHolidays;

        // Calculate total allocated leaves by summing all "number_of_leave" in TotalLeaves
        double allocatedLeaves = 0;
        if (data['TotalLeaves'] is List) {
          for (var leave in data['TotalLeaves']) {
            allocatedLeaves +=
                double.tryParse(leave['number_of_leave'].toString()) ?? 0;
          }
        }

        // Calculate total leaves taken. It might be a list or "false" if none taken.
        double leavesTaken = 0;
        if (data['totalLeavesTaken'] is List) {
          for (var leave in data['totalLeavesTaken']) {
            leavesTaken += double.tryParse(leave['total_days'].toString()) ?? 0;
          }
        } else if (data['totalLeavesTaken'] == "false" ||
            data['totalLeavesTaken'] == false) {
          leavesTaken = 0;
        }

        // Determine used, available, and unpaid leaves
        double usedLeave = 0;
        double availableLeave = 0;
        double unpaidLeave = 0;
        if (leavesTaken > allocatedLeaves) {
          usedLeave = allocatedLeaves;
          unpaidLeave = leavesTaken - allocatedLeaves;
          availableLeave = 0;
        } else {
          usedLeave = leavesTaken;
          unpaidLeave = 0;
          availableLeave = allocatedLeaves - leavesTaken;
        }

        // Update state variables and chart data
        setState(() {
          totalNCCSDays = workingDays;
          this.usedLeave = usedLeave;
          this.availableLeave = availableLeave;
          this.unpaidLeave = unpaidLeave;
          _isLoading = false;
        });
        updateLeaveData();
      } else {
        debugPrint("Error fetching data: ${response.statusCode}");
      }
    } catch (e) {
      debugPrint("Exception during fetching data: $e");
    }
  }

  void updateLeaveData() {
    leaveData = [
      [unpaidLeave, 'Unpaid', Colors.red],
      [usedLeave, 'Used', Colors.yellow],
      [availableLeave, 'Available', Colors.blueAccent],
      [(totalNCCSDays - unpaidLeave), 'Working Days', Colors.green],
    ];

    debugPrint(
        'UPDATED DATA: $totalNCCSDays $usedLeave $availableLeave $unpaidLeave');
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: SizedBox(
        height: 200.h,
        child: Stack(
          children: [
            _isLoading
                ? const DonutChartShimmer()
                : Card(
                    color: Colors.white,
                    elevation: 0.01,
                    child: SfCircularChart(
                      margin: EdgeInsets.all(0.w),
                      series: [
                        DoughnutSeries(
                          sortingOrder: SortingOrder.descending,
                          dataSource: leaveData,
                          yValueMapper: (data, _) => data[0],
                          xValueMapper: (data, _) => data[1],
                          radius: '50%',
                          innerRadius: '40%',
                          explode: true,
                          pointColorMapper: (data, _) => data[2],
                          dataLabelMapper: (data, _) => '${data[0]}',
                          animationDuration: 500,
                          dataLabelSettings: DataLabelSettings(
                            isVisible: true,
                            textStyle: TextStyle(
                              fontSize: 14.sp,
                              color: Colors.black,
                            ),
                            labelPosition: ChartDataLabelPosition.outside,
                          ),
                        ),
                      ],
                      legend: Legend(
                          isVisible: true,
                          isResponsive: false,
                          position: LegendPosition.right,
                          orientation: LegendItemOrientation.vertical,
                          textStyle: TextStyle(
                            fontSize: 14.sp,
                          ),
                          iconHeight: 20.h,
                          iconWidth: 20.w),
                    ),
                  )
          ],
        ),
      ),
    );
  }
}
