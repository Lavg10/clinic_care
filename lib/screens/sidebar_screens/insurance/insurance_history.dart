import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:clinic_care/provider/login_provider.dart';
import 'package:clinic_care/screens/history.dart';
import 'package:clinic_care/screens/login_screen.dart';
import 'package:clinic_care/screens/sidebar_screens/insurance/insurance_form.dart';
import 'package:clinic_care/services/constants.dart';
import 'package:clinic_care/widgets/appbar.dart';
import 'package:clinic_care/widgets/no_internet.dart';
import 'package:clinic_care/widgets/progress_circle.dart';
import 'package:clinic_care/widgets/snackbar.dart';
import 'package:nepali_utils/nepali_utils.dart';
import 'package:provider/provider.dart';
import 'package:clinic_care/widgets/status_latest_leave.dart';

class InsurancePage extends StatefulWidget {
  const InsurancePage({super.key});

  @override
  State<InsurancePage> createState() => _InsurancePageState();
}

class _InsurancePageState extends State<InsurancePage> {
  late String _selectedYear;
  late List<String> nepaliYears;
  late Future<Map<String, dynamic>> insuranceSummaryData;

  @override
  void initState() {
    super.initState();
    final NepaliDateTime currentNepaliDate = NepaliDateTime.now();
    _selectedYear = currentNepaliDate.year.toString();
    nepaliYears = [_selectedYear, (currentNepaliDate.year - 1).toString()];
    insuranceSummaryData = fetchInsuranceSummaryData();
  }

  Future<Map<String, dynamic>> fetchInsuranceSummaryData() async {
    final authProvider = Provider.of<LoginProvider>(context, listen: false);
    final token = authProvider.token;

    if (token == null) {
      throw Exception('Error: Bearer token is null.');
    }

    final uri = Uri.parse(
      '${ApiEndpoints.baseUrl}${ApiEndpoints.smallApiV1}/medical/insurance/summary/$_selectedYear',
    );

    debugPrint('Insurance Summary Request URL: $uri');
    debugPrint('Selected Year: $_selectedYear');

    try {
      final response = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': token,
        },
      );

      debugPrint('Response Status: ${response.statusCode}');
      debugPrint('Response Body: ${response.body}');

      if (response.statusCode == 401) {
        await context.read<LoginProvider>().logout();
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const LoginScreen()),
        );
        showCustomSnackbar(context,
            title: 'Re:Login',
            subtitle: 'Session Expired.',
            bgColor: Colors.red.shade900,
            icon: Icons.cancel_rounded);
        throw Exception('Session expired');
      }

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['status'] == 'success') {
          return {
            'claim_history': data['claim_history'] ?? [],
            'insurance_fees': data['insurance_fees'] ?? [],
            'current_package': data['current_package'],
          };
        } else {
          throw Exception('API returned error status');
        }
      } else {
        throw Exception('Failed to load insurance summary data');
      }
    } catch (e) {
      debugPrint('Error fetching insurance summary: $e');
      throw Exception('Error fetching insurance summary: $e');
    }
  }

  void _showSchemeDetailsDialog(Map<String, dynamic> scheme) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.r),
          ),
          title: Row(
            children: [
              SvgPicture.asset(
                getSchemeSvgPath(scheme["package"]),
                width: 20.w,
                height: 20.w,
                colorFilter: ColorFilter.mode(
                  ApiEndpoints.nccsColor,
                  BlendMode.srcIn,
                ),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  scheme["package"] ?? 'N/A',
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                    color: ApiEndpoints.nccsColor,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDetailRow('Contributed Amount',
                  formatCurrencyNPR(scheme["amount"]?.toString() ?? '0')),
              SizedBox(height: 12.h),
              _buildDetailRow(
                  'Insured Amount',
                  formatCurrencyNPR(
                      scheme["insured_amount"]?.toString() ?? '0')),
              SizedBox(height: 12.h),
              _buildDetailRow(
                  'OPD', formatCurrencyNPR(scheme["opd"]?.toString() ?? '0')),
              SizedBox(height: 12.h),
              _buildDetailRow(
                  'IPD', formatCurrencyNPR(scheme["ipd"]?.toString() ?? '0')),
              if (scheme["remarks"] != null &&
                  scheme["remarks"].toString().isNotEmpty) ...[
                SizedBox(height: 12.h),
                // Text(
                //   'Remarks',
                //   style: TextStyle(
                //     fontSize: 12.sp,
                //     fontWeight: FontWeight.w600,
                //     color: Colors.grey.shade600,
                //   ),
                // ),
                // SizedBox(height: 4.h),
                Divider(
                  thickness: 0.9.w,
                  color: Colors.grey.shade300,
                ),
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(12.w),
                  // decoration: BoxDecoration(
                  //   color: Colors.grey.shade50,
                  //   borderRadius: BorderRadius.circular(8.r),
                  //   border: Border.all(color: Colors.grey.shade200),
                  // ),
                  child: Text(
                    scheme["remarks"].toString(),
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey.shade800,
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12.sp,
            fontWeight: FontWeight.w600,
            color: Colors.grey.shade600,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 13.sp,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
      ],
    );
  }

  Widget buildSchemesSection(Map<String, dynamic> summaryData) {
    final List<Map<String, dynamic>> schemes =
    List<Map<String, dynamic>>.from(summaryData['insurance_fees'] ?? []);
    final Map<String, dynamic>? currentPackage = summaryData['current_package'];

    // If no schemes available, show "No packages found"
    if (schemes.isEmpty) {
      return Container(
        margin: EdgeInsets.symmetric(horizontal: 12.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.only(left: 4.w, bottom: 8.h),
              child: Text(
                'Insurance Schemes',
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade600,
                  letterSpacing: 0.3,
                ),
              ),
            ),
            Container(
              height: 80.h,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(
                  color: Colors.grey.shade200,
                  width: 1.5,
                ),
              ),
               child: Column(
                 mainAxisAlignment: MainAxisAlignment.center,
                 children: [
                    Icon(Icons.category_outlined,
                      color: Colors.grey.shade400,
                     size: 24.w,
                   ),
                  SizedBox(height: 6.h),
                  Text(
                    'No Packages Found',
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // If schemes exist but no current package is selected, don't show the section
    if (currentPackage == null ||
        currentPackage['package'] == null ||
        currentPackage['package'].toString().isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: EdgeInsets.symmetric(horizontal: 12.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(left: 4.w, bottom: 8.h),
            child: Text(
              'Insurance Schemes',
              style: TextStyle(
                fontSize: 14.sp,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade600,
                letterSpacing: 0.3,
              ),
            ),
          ),
          SizedBox(
            height: 80.h,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: schemes.length,
              itemBuilder: (context, index) {
                final scheme = schemes[index];
                final bool isCurrent = currentPackage != null &&
                    scheme['package'] == currentPackage['package'];

                return GestureDetector(
                  onTap: () => _showSchemeDetailsDialog(scheme),
                  child: Container(
                    width: 90.w,
                    margin: EdgeInsets.only(right: 12.w),
                    decoration: BoxDecoration(
                      color: isCurrent ? ApiEndpoints.nccsColor : Colors.white,
                      borderRadius: BorderRadius.circular(16.r),
                      border: Border.all(
                        color: isCurrent
                            ? ApiEndpoints.nccsColor
                            : Colors.grey.shade200,
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: isCurrent
                              ? ApiEndpoints.nccsColor.withOpacity(0.2)
                              : Colors.grey.withOpacity(0.1),
                          spreadRadius: 0,
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Stack(
                      children: [
                        Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SvgPicture.asset(
                                getSchemeSvgPath(scheme["package"]),
                                width: 24.w,
                                height: 24.w,
                                colorFilter: ColorFilter.mode(
                                  isCurrent ? Colors.white : ApiEndpoints.nccsColor,
                                  BlendMode.srcIn,
                                ),
                              ),
                              SizedBox(height: 8.h),
                              Text(
                                formatCurrencyNPR(scheme["amount"].toString()),
                                style: TextStyle(
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.bold,
                                  color: isCurrent
                                      ? Colors.white
                                      : ApiEndpoints.nccsColor,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                        // Info icon positioned at top-right
                        Positioned(
                          top: 4.h,
                          right: 4.w,
                          child: Icon(
                            Icons.info_rounded,
                            size: 18.w,
                            color: isCurrent
                                ? Colors.white.withValues(alpha: 0.9)
                                : ApiEndpoints.nccsColor.withValues(alpha: 0.8),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // Updated method to return SVG asset paths instead of IconData
  String getSchemeSvgPath(String packageName) {
    switch (packageName.trim().toLowerCase()) {
      case 'self':
        return 'assets/self.svg';

      case 'self + family':
        return 'assets/selffam.svg';

      case 'self + parents':
        return 'assets/selfp.svg';

      case 'self + family + parents':
        return 'assets/all.svg';

      default:
        return 'assets/all.svg'; // Default fallback
    }
  }

  // Calculate total claimed amount
  double calculateTotalClaimedAmount(List<Map<String, dynamic>> claimHistory) {
    double totalClaimedAmount = 0;
    for (var claim in claimHistory) {
      final claimAmount = claim['claim_amount'];
      if (claimAmount != null) {
        totalClaimedAmount += double.tryParse(claimAmount.toString()) ?? 0.0;
      }
    }
    return totalClaimedAmount;
  }

  // Calculate total paid amount
  double calculateTotalPaidAmount(List<Map<String, dynamic>> claimHistory) {
    double totalPaidAmount = 0;
    for (var claim in claimHistory) {
      final status = claim['status'] as String?;
      if (status == 'paid') {
        final paidAmount = claim['paid_amount'];
        if (paidAmount != null) {
          totalPaidAmount += double.tryParse(paidAmount.toString()) ?? 0.0;
        }
      }
    }
    return totalPaidAmount;
  }

  Widget buildTotalAmountsCard(List<Map<String, dynamic>> claimHistory) {
    double totalClaimed = calculateTotalClaimedAmount(claimHistory);
    double totalPaid = calculateTotalPaidAmount(claimHistory);

    return Padding(
      padding: EdgeInsets.all(12.0.w),
      child: Card(
        color: Colors.white,
        surfaceTintColor: const Color.fromRGBO(242, 242, 242, 1.0),
        elevation: 0.4,
        child: Padding(
          padding: EdgeInsets.all(16.0.w),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total Claimed',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w600,
                        fontSize: 12.sp,
                        letterSpacing: 0.4.w,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      formatCurrencyNPR(totalClaimed.toString()),
                      style: TextStyle(
                        color: ApiEndpoints.nccsColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 16.sp,
                        letterSpacing: 0.4.w,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 1.w,
                height: 40.h,
                color: Colors.grey.shade300,
              ),
              SizedBox(width: 16.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total Paid',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w600,
                        fontSize: 12.sp,
                        letterSpacing: 0.4.w,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      formatCurrencyNPR(totalPaid.toString()),
                      style: TextStyle(
                        color: Colors.green.shade700,
                        fontWeight: FontWeight.bold,
                        fontSize: 16.sp,
                        letterSpacing: 0.4.w,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildAllInsuranceList(List<Map<String, dynamic>> claimHistory) {
    // Sort by form_no in descending order (latest first) - assuming form_no contains date
    claimHistory.sort((a, b) {
      final aFormNo = a['form_no'] as String? ?? '';
      final bFormNo = b['form_no'] as String? ?? '';
      return bFormNo.compareTo(aFormNo);
    });

    if (claimHistory.isEmpty) {
      return const Center(
          child: LottieNoDataWidget(animationPath: "no_data.json"));
    }

    return Column(
      children: [
        buildTotalAmountsCard(claimHistory),
        Expanded(
          child: ListView.builder(
            itemCount: claimHistory.length,
            itemBuilder: (BuildContext context, int index) {
              final claim = claimHistory[index];
              final formNumber = (claim['form_no'] as String?) ?? 'N/A';
              final claimAmount = (claim['claim_amount']?.toString()) ?? '0.00';
              final paidAmount = (claim['paid_amount']?.toString()) ?? '0.00';
              final status = (claim['status'] as String?) ?? 'N/A';
              final claimedDate = (claim['date'] as String?) ?? 'N/A';
              final paidDate = claim['paid_date'] ?? 'N/A';
              final submittedDate = claim['submitted_date'] ?? 'N/A';
              final reason = claim['reason'] as String?;

              return Padding(
                padding: EdgeInsets.all(8.0.w),
                child: Card(
                  color: Colors.white,
                  surfaceTintColor: const Color.fromRGBO(242, 242, 242, 1.0),
                  elevation: 0.2,
                  child: Stack(
                    children: [
                      ListTile(
                        title: Text(
                          formNumber,
                          style: TextStyle(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey.shade600),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Claim: ${formatCurrencyNPR(claimAmount)}',
                              style: TextStyle(
                                  fontSize: 16.sp,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black),
                            ),
                            SizedBox(
                              height: 2.h,
                            ),
                            Text(
                              formatDate(claimedDate),
                              style: TextStyle(
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey.shade800),
                            ),
                            if (reason != null && reason.isNotEmpty) ...[
                              SizedBox(height: 4.h),
                              Container(
                                padding: EdgeInsets.all(8.w),
                                decoration: BoxDecoration(
                                  color: getStatusColor(status).withAlpha(25),
                                  borderRadius: BorderRadius.circular(8.r),
                                ),
                                child: Text(
                                  reason.isNotEmpty
                                      ? reason
                                      : "Reasons unclear. Contact HR.",
                                  style: TextStyle(
                                    fontSize: 11.sp,
                                    fontWeight: FontWeight.w500,
                                    color: getStatusColor(status),
                                    fontStyle: reason.isEmpty
                                        ? FontStyle.italic
                                        : FontStyle.normal,
                                  ),
                                ),
                              ),
                            ],
                            SizedBox(
                              height: 2.h,
                            ),
                          ],
                        ),
                        trailing: Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: 12.w, vertical: 8.h),
                          decoration: BoxDecoration(
                            color: getStatusColor(status).withAlpha(25),
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                          child: Text(
                            status.toLowerCase() == 'paid'
                                ? formatCurrencyNPR(paidAmount.toString())
                                : capitalizeWords(status),
                            style: TextStyle(
                              color: getStatusColor(status),
                              fontWeight: FontWeight.w600,
                              fontSize: 13.sp,
                            ),
                          ),
                        ),
                      ),
                      if (status.toLowerCase() == 'paid' && paidDate != 'N/A')
                        Positioned(
                          top: 6.h,
                          right: 30.w,
                          child: Text(
                            formatDate(paidDate),
                            style: TextStyle(
                              color: getStatusColor(status)
                                  .withAlpha((0.8 * 255).round()),
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      if (status.toLowerCase() == 'submitted' &&
                          submittedDate != 'N/A')
                        Positioned(
                          top: 6.h,
                          right: 30.w,
                          child: Text(
                            formatDate(submittedDate),
                            style: TextStyle(
                              color: getStatusColor(status)
                                  .withAlpha((0.8 * 255).round()),
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(
        titleText: 'Insurance',
        showLogIcon: true,
         logIcon: Icons.shield_rounded,
        onLogIconPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const InsuranceForm()),
          );
        },
      ),
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // Year Dropdown Section
          Padding(
            padding: EdgeInsets.only(bottom: 8.0.w, top: 8.0.w),
            child: Container(
              width: 1.sw,
              height: 40.h,
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              color: Colors.white,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Icon(
                    Icons.calendar_month_rounded,
                    color: ApiEndpoints.nccsColor,
                    size: 20.w,
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12.r),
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
                            // Refresh the data when the selected year changes
                            insuranceSummaryData = fetchInsuranceSummaryData();
                          });
                        },
                        underline: Container(),
                        icon: const Icon(Icons.arrow_drop_down,
                            color: Colors.black),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Main Content
          Expanded(
            child: FutureBuilder<Map<String, dynamic>>(
              future: insuranceSummaryData,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: ProgressCircle());
                } else if (snapshot.hasError) {
                  debugPrint('Error: ${snapshot.error}');
                  return const Center(
                      child: LottieNoDataWidget(animationPath: "no_data.json"));
                } else if (!snapshot.hasData) {
                  return const Center(
                      child: LottieNoDataWidget(animationPath: "no_data.json"));
                } else {
                  final summaryData = snapshot.data!;
                  final List<Map<String, dynamic>> claimHistory =
                  List<Map<String, dynamic>>.from(
                      summaryData['claim_history'] ?? []);

                  return Column(
                    children: [
                      // Schemes Section
                      buildSchemesSection(summaryData),
                      SizedBox(height: 8.h),

                      // Insurance Claims List
                      Expanded(
                        child: claimHistory.isEmpty
                            ? const Center(
                            child: LottieNoDataWidget(
                                animationPath: "no_data.json"))
                            : buildAllInsuranceList(claimHistory),
                      ),
                    ],
                  );
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}

String formatCurrencyNPR(String text) {
  try {
    final number = double.parse(text);
    final formatter = NumberFormat.currency(
      locale: 'en_IN',
      symbol: 'रु ',
      decimalDigits: 2,
    );
    return formatter.format(number);
  } catch (e) {
    return 'रु 0.00';
  }
}

String capitalizeWords(String input) {
  return input
      .split(' ')
      .map((word) => word.isNotEmpty
      ? '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}'
      : '')
      .join(' ');
}