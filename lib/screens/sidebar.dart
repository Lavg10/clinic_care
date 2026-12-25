import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:http/http.dart' as http;
import 'package:clinic_care/provider/login_provider.dart';
import 'package:clinic_care/screens/sidebar_screens/address.dart';
import 'package:clinic_care/screens/sidebar_screens/change_password.dart';
import 'package:clinic_care/screens/login_screen.dart';
import 'package:clinic_care/screens/sidebar_screens/contact.dart';
import 'package:clinic_care/screens/sidebar_screens/document/document_screen.dart';
import 'package:clinic_care/screens/sidebar_screens/insurance/insurance_history.dart';
import 'package:clinic_care/screens/sidebar_screens/personal.dart';
import 'package:clinic_care/screens/sidebar_screens/salary_slip.dart';
import 'package:clinic_care/services/constants.dart';
import 'package:clinic_care/widgets/alert_box.dart';
import 'package:clinic_care/widgets/drawer_details.dart';
import 'package:clinic_care/widgets/drawer_menus.dart';
import 'package:clinic_care/widgets/shimmer.dart';
import 'package:clinic_care/widgets/status_latest_leave.dart';
import 'package:provider/provider.dart';

class Sidebar extends StatefulWidget {
  const Sidebar({super.key});

  @override
  State<Sidebar> createState() => _SidebarState();
}

class _SidebarState extends State<Sidebar> {
  String photo = '';
  String name = '';
  String code = '';
  String department_name = '';
  String designation = '';
  String organization = '';
  String joined_date_ad = '';
  int is_verified = 0;

  bool isLoading = true;
  bool _isLoggingOut = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      fetchOfficeData();
    });
  }

  Future<void> fetchOfficeData() async {
    final authProvider = Provider.of<LoginProvider>(context, listen: false);
    final token = authProvider.token;

    try {
      final url = Uri.parse(
          '${ApiEndpoints.baseUrl}${ApiEndpoints.smallApiV1}/profile/office/show');
      debugPrint('Office fetch URL: $url');
      final response = await http.get(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': '$token',
        },
      );

      debugPrint("Profile fetch STATUS: ${response.statusCode}");
      debugPrint("Profile fetch BODY: ${response.body}");

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final office = data['office'];
        debugPrint('Office parsed: $office');
        if (mounted) {
          setState(() {
            photo = office['photo'] ?? '';
            name = office['name'] ?? '';
            code = office['code'] ?? '';
            department_name = office['department'] ?? '';
            designation = office['designation'] ?? '';
            organization = office['organization'] ?? '';
            joined_date_ad = office['joined_date_ad'] ?? '';
            is_verified = office['is_verified'] ?? 0;
            isLoading = false;
          });
        }
      }
    } catch (e, stackTrace) {
      debugPrint('Failed to fetch profile data: $e');
      debugPrintStack(stackTrace: stackTrace);
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: Colors.white,
      child: SingleChildScrollView(
        child: Column(
          children: [
            isLoading ? buildShimmerHeader() : _buildProfileHeader(),
            // Menu section
            Container(
              width: double.infinity,
              color: Colors.white,
              child: Column(
                children: [
                  SizedBox(height: 6.h),
                  drawerMenu(Icons.edit_note_rounded, 'Personal', () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => ProfilePage()),
                    );
                  }),
                  drawerMenu(Icons.add_ic_call_rounded, 'Contact', () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => ContactPage()),
                    );
                  }),
                  drawerMenu(Icons.edit_location_alt_rounded, 'Address', () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => AddressPage()),
                    );
                  }),
                  drawerMenu(Icons.upload_file_rounded, 'Documents', () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => DocumentPage()),
                    );
                  }),
                  //  drawerMenu(Icons.attach_money_rounded, 'Salary Slip', () {
                  //   Navigator.push(
                  //     context,
                  //     MaterialPageRoute(builder: (context) => SalaryPage()),
                  //   );
                  // }),
                  //  drawerMenu(Icons.health_and_safety_rounded, 'Insurance', () {
                  //   Navigator.push(
                  //     context,
                  //     MaterialPageRoute(builder: (context) => InsurancePage()),
                  //   );
                  // }),
                  drawerMenu(Icons.key_rounded, 'Change Password', () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (context) => const ChangePassword()),
                    );
                  }),

                  // Logout menu item
                  drawerMenu(
                    Icons.exit_to_app_rounded,
                    _isLoggingOut ? 'Logging out...' : 'Logout',
                    _isLoggingOut ? () {} : () => _showLogoutDialog(context),
                    backgroundColor: Colors.red.shade900,
                    textColor: Colors.white,
                    iconColor: Colors.white,
                  ),
                  SizedBox(
                    height: 40.h,
                  )
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return CustomAlertDialog(
          alertText: 'Logout',
          alertContent: 'Are you sure you want to logout?',
          onYesPressed: () {
            // Close dialog
            Navigator.of(dialogContext).pop();

            // Handle logout immediately
            _handleLogout(context);
          },
        );
      },
    );
  }

  void _handleLogout(BuildContext logoutContext) {
    debugPrint('🚪 Starting logout process...');

    // Get provider and clear data immediately
    final loginProvider = Provider.of<LoginProvider>(logoutContext, listen: false);

    // Clear all data synchronously (no await needed!)
    loginProvider.logout();
    debugPrint('✅ Data cleared');

    // Navigate immediately using the context from dialog
    Navigator.of(logoutContext, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => const LoginScreen(showSessionExpired: false),
      ),
          (route) => false,
    );

    debugPrint('✅ Navigated to login');
  }

  String _valueOrNA(dynamic value) {
    final text = value?.toString().trim() ?? '';
    if (text.isEmpty || text.toLowerCase() == 'null') return 'N/A';
    return text;
  }

  Widget _buildProfileHeader() {
    final joinedDate = _valueOrNA(joined_date_ad) == 'N/A'
        ? 'N/A'
        : formatDateYear(joined_date_ad);

    return Container(
      width: double.infinity,
      color: ApiEndpoints.nccsColor,
      child: Column(
        children: [
          SizedBox(height: 20.h),
          Center(
            child: CircleAvatar(
              radius: 40.r,
              backgroundColor: Colors.white,
              child: ClipOval(
                child: Image.network(
                  photo,
                  fit: BoxFit.fill,
                  width: 80.r,
                  height: 80.r,
                  errorBuilder: (context, error, stackTrace) {
                    return Padding(
                      padding: EdgeInsets.all(8.0.w),
                      child: Image.asset(
                        'assets/nccs_purple.png',
                        width: 80.r,
                        height: 80.r,
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          SizedBox(height: 8.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  _valueOrNA(name),
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (is_verified == 1)
                Row(
                  children: [
                    SizedBox(width: 2.w),
                    Icon(Icons.verified, color: Colors.white, size: 22.w),
                  ],
                ),
            ],
          ),
          SizedBox(height: 8.h),
          drawerDetails(Icons.person_rounded, 'Code', _valueOrNA(code)),
          drawerDetails(Icons.home_work_rounded, 'Department', _valueOrNA(department_name)),
          drawerDetails(
              Icons.business_center_rounded, 'Designation', _valueOrNA(designation)),
          drawerDetails(
              Icons.domain_rounded, 'Organization', _valueOrNA(organization)),
          drawerDetails(Icons.event_rounded, 'Joined Date', joinedDate),
          SizedBox(height: 8.h),
        ],
      ),
    );
  }
}