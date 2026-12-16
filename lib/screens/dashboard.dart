import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:clinic_care/provider/login_provider.dart';
import 'package:clinic_care/screens/admin_option.dart';
import 'package:clinic_care/screens/login_screen.dart';
import 'package:clinic_care/screens/notification_log.dart';
import 'package:clinic_care/screens/sidebar.dart';
import 'package:clinic_care/widgets/appbar.dart';
import 'package:clinic_care/widgets/biometric_track.dart';
import 'package:clinic_care/widgets/dashboard_menus.dart';
import 'package:clinic_care/widgets/employee_chart.dart';
import 'package:clinic_care/widgets/leave_chart.dart';
import 'package:clinic_care/widgets/no_internet.dart';
import 'package:clinic_care/widgets/snackbar.dart';
import 'package:clinic_care/widgets/status_latest_leave.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});

  @override
  DashboardState createState() => DashboardState();
}

class DashboardState extends State<Dashboard> {
  // Connectivity
  bool _hasInternet = true;
  late StreamSubscription<List<ConnectivityResult>> _connectivitySubscription;

  // Device message tracking
  bool _hasShownDeviceMessage = false;
  bool _isCheckingDeviceStatus = false;

  // Disposal tracking
  bool _isDisposed = false;

  // Widget keys for refresh
  final GlobalKey<LeaveChartState> _leaveChartKey = GlobalKey<LeaveChartState>();
  final GlobalKey<LatestLeaveState> _latestLeaveKey = GlobalKey<LatestLeaveState>();
  final GlobalKey<BiometricTrackState> _biometricTrackKey = GlobalKey<BiometricTrackState>();
  final GlobalKey<EmployeeChartWidgetState> _employeeChartKey = GlobalKey<EmployeeChartWidgetState>();

  @override
  void initState() {
    super.initState();
    _startListeningToConnectivity();

    // Check authentication after first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAuthenticationStatus();
      _checkForDeviceStatus();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    // Listen for auth state changes
    if (!_isDisposed) {
      final loginProvider = Provider.of<LoginProvider>(context, listen: false);

      // If user logged out, immediately navigate to login
      if (loginProvider.token == null || loginProvider.userData == null) {
        debugPrint('⚠️ Auth state changed - redirecting to login');
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && !_isDisposed) {
            Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
            );
          }
        });
      }
    }
  }

  /// Monitor connectivity changes
  void _startListeningToConnectivity() {
    _connectivitySubscription = Connectivity()
        .onConnectivityChanged
        .listen((List<ConnectivityResult> results) {
      // Check if disposed or not mounted
      if (_isDisposed || !mounted) return;

      final hasInternet = results.any((r) => r != ConnectivityResult.none);

      if (_hasInternet != hasInternet) {
        setState(() {
          _hasInternet = hasInternet;
        });

        // Refresh dashboard when internet is restored
        if (hasInternet) {
          debugPrint('Internet restored, refreshing dashboard');
          _refreshDashboard();
        }
      }
    });
  }

  /// Check if user is authenticated
  Future<void> _checkAuthenticationStatus() async {
    if (_isDisposed || !mounted) return;

    final loginProvider = Provider.of<LoginProvider>(context, listen: false);

    // If no user data, navigate to login
    if (loginProvider.userData == null || loginProvider.token == null) {
      debugPrint('No user data found, redirecting to login');

      if (!mounted || _isDisposed) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
            (route) => false,
      );
    }
  }

  /// Check and display device status message
  Future<void> _checkForDeviceStatus() async {
    if (_isDisposed || !mounted) return;
    if (_isCheckingDeviceStatus) return;

    _isCheckingDeviceStatus = true;

    try {
      final loginProvider = Provider.of<LoginProvider>(context, listen: false);

      // Only show message for new devices
      if (loginProvider.device == false) {
        final prefs = await SharedPreferences.getInstance();
        _hasShownDeviceMessage = prefs.getBool('hasShownDeviceMessage') ?? false;

        if (!_hasShownDeviceMessage && mounted && !_isDisposed) {
          showCustomSnackbar(
            context,
            title: "Welcome!",
            subtitle: "New Device Detected",
            bgColor: Colors.green.shade900,
            icon: Icons.phone_android_rounded,
          );

          await prefs.setBool('hasShownDeviceMessage', true);
        }
      }
    } catch (e) {
      debugPrint('Error checking device status: $e');
    } finally {
      _isCheckingDeviceStatus = false;
    }
  }

  /// Refresh all dashboard widgets with safety checks
  Future<void> _refreshDashboard() async {
    if (_isDisposed || !mounted) {
      debugPrint('Dashboard disposed/not mounted, skipping refresh');
      return;
    }

    debugPrint('Refreshing dashboard...');

    try {
      final futures = <Future<void>>[];

      // Check each widget state before adding to refresh queue
      if (_leaveChartKey.currentState?.mounted ?? false) {
        futures.add(_leaveChartKey.currentState!.refreshData().catchError((e) {
          debugPrint('Leave chart refresh error: $e');
        }));
      }

      if (_latestLeaveKey.currentState?.mounted ?? false) {
        futures.add(_latestLeaveKey.currentState!.refreshData().catchError((e) {
          debugPrint('Latest leave refresh error: $e');
        }));
      }

      if (_biometricTrackKey.currentState?.mounted ?? false) {
        futures.add(_biometricTrackKey.currentState!.refreshData().catchError((e) {
          debugPrint('Biometric track refresh error: $e');
        }));
      }

      if (_employeeChartKey.currentState?.mounted ?? false) {
        futures.add(_employeeChartKey.currentState!.refreshData().catchError((e) {
          debugPrint('Employee chart refresh error: $e');
        }));
      }

      if (futures.isNotEmpty) {
        await Future.wait(futures).timeout(
          const Duration(seconds: 10),
          onTimeout: () {
            debugPrint('Dashboard refresh timeout');
            return <void>[];
          },
        );
      }


      if (mounted && !_isDisposed) {
        debugPrint('Dashboard refresh completed');
      }
    } catch (e) {
      debugPrint('Error refreshing dashboard: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<LoginProvider>(
      builder: (context, loginProvider, child) {
        // Get user roles
        final roles = loginProvider.userTypes;
        final showLogIcon = roles.contains('approver') ||
            roles.contains('superapprover') ||
            roles.contains('recommender');

        return Scaffold(
          drawer: const Sidebar(),
          appBar: CustomAppBar(
            titleText: 'Dashboard',
            showLeadingIcon: false,
            showNotificationIcon: true,
            onNotificationIconPressed: () {
              if (_isDisposed || !mounted) return;
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const NotificationLog()),
              );
            },
            showLogIcon: showLogIcon,
            onLogIconPressed: () {
              if (_isDisposed || !mounted) return;
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AdminOption()),
              );
            },
          ),
          backgroundColor: Colors.white,
          body: _buildBody(showLogIcon),
        );
      },
    );
  }

  Widget _buildBody(bool showLogIcon) {
    if (!_hasInternet) {
      return const LottieNoInternetWidget(animationPath: 'dino.json');
    }

    return RefreshIndicator(
      onRefresh: _refreshDashboard,
      color: const Color.fromRGBO(155, 102, 252, 1.0),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 20.h),
        children: [
          _sectionTitle('Overview'),
          SizedBox(height: 8.h),
          showLogIcon
              ? EmployeeChartWidget(key: _employeeChartKey)
              : LeaveChart(key: _leaveChartKey),
          SizedBox(height: 16.h),
          _sectionTitle('Latest Leave'),
          SizedBox(height: 8.h),
          LatestLeave(key: _latestLeaveKey),
          SizedBox(height: 16.h),
          _sectionTitle('Quick Actions'),
          SizedBox(height: 8.h),
          const DashMenu(employeeID: ''),
          SizedBox(height: 16.h),
          _sectionTitle('Attendance'),
          SizedBox(height: 8.h),
          BiometricTrack(key: _biometricTrackKey),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: EdgeInsets.only(left: 2.w),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 15.sp,
          fontWeight: FontWeight.w700,
          color: const Color(0xFF1F2937),
        ),
      ),
    );
  }

  @override
  void dispose() {
    debugPrint('Dashboard disposing...');

    // Set disposal flag FIRST to prevent any new operations
    _isDisposed = true;

    // Cancel connectivity subscription
    _connectivitySubscription.cancel();

    debugPrint('Dashboard disposed');
    super.dispose();
  }
}