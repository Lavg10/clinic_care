import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:clinic_care/provider/login_provider.dart';
import 'package:clinic_care/screens/dashboard.dart';
import 'package:clinic_care/screens/login_screen.dart';
import 'package:clinic_care/screens/qr_scan_screen.dart';
import 'package:clinic_care/screens/terms_and_conditions.dart';
import 'package:clinic_care/services/org_config_service.dart';
import 'package:clinic_care/services/permission_bootstrap_service.dart';
import 'package:provider/provider.dart';
import 'package:clinic_care/services/constants.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _isNavigating = false;

  @override
  void initState() {
    super.initState();
    debugPrint('SplashScreen initialized');

    // Start authentication check after splash delay
    Timer(const Duration(milliseconds: 1500), () {
      if (mounted && !_isNavigating) {
        _bootstrap();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Precache image for smooth transition
    precacheImage(const AssetImage("assets/lms.png"), context);
  }

  Future<void> _bootstrap() async {
    if (_isNavigating) return;
    setState(() {
      _isNavigating = true;
    });

    await PermissionBootstrapService.requestInitialPermissionsIfNeeded();
    if (!mounted) return;

    await ApiEndpoints.loadOrgConfig();
    final org = await OrgConfigService.load();
    if (!mounted) return;

    if (org == null || org.baseUrl.isEmpty) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const OrgQrScanScreen()),
      );
      return;
    }

    await _checkLoggedInStatus();
  }

  Future<void> _checkLoggedInStatus() async {
    debugPrint('Checking authentication status...');

    try {
      if (!mounted) return;

      final loginProvider = Provider.of<LoginProvider>(context, listen: false);

      // Check if user has valid session
      final isLoggedIn = await loginProvider.checkLoggedIn();

      debugPrint(
          'Authentication check complete: ${isLoggedIn ? 'Logged in' : 'Not logged in'}');

      if (!mounted) return;

      if (isLoggedIn) {
        // Valid session - check terms and conditions status
        await _handleAuthenticatedUser(loginProvider);
      } else {
        // No valid session
        await _handleUnauthenticatedUser(loginProvider);
      }
    } catch (e) {
      debugPrint('Error during authentication check: $e');

      if (!mounted) return;

      // On error, clear data and go to login
      final loginProvider = Provider.of<LoginProvider>(context, listen: false);
      await loginProvider.logout();

      if (!mounted) return;

      _navigateToLogin(showSessionExpired: false);
    }
  }

  Future<void> _handleAuthenticatedUser(LoginProvider loginProvider) async {
    try {
      // Check terms and conditions status
      await loginProvider.checkTermsAndConditionsStatus();

      if (!mounted) return;

      final showTerms =
          loginProvider.isActiveTermsAndConditions &&
          !loginProvider.hasApprovedTermsAndConditions;

      if (showTerms) {
        debugPrint('Terms not approved, navigating to Terms page');
        _navigateToTerms();
      } else {
        debugPrint('Terms approved or inactive, navigating to Dashboard');
        _navigateToDashboard();
      }
    } catch (e) {
      debugPrint('Error checking terms and conditions: $e');

      if (!mounted) return;

      // If terms check fails, assume not approved
      _navigateToTerms();
    }
  }

  Future<void> _handleUnauthenticatedUser(LoginProvider loginProvider) async {
    final sessionExpired = loginProvider.authState == AuthState.sessionExpired;

    debugPrint('Navigating to Login (session expired: $sessionExpired)');
    _navigateToLogin(showSessionExpired: sessionExpired);
  }

  void _navigateToLogin({required bool showSessionExpired}) {
    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => LoginScreen(showSessionExpired: showSessionExpired),
      ),
    );
  }

  void _navigateToTerms() {
    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => const TermsPage(),
      ),
    );
  }

  void _navigateToDashboard() {
    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => const Dashboard(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ApiEndpoints.nccsColor,
      body: Stack(
        children: [
          Center(
            child: Image.asset(
              "assets/lms.png",
              width: 300.w,
              height: 400.h,
            ),
          ),
          Positioned(
            bottom: 30.h,
            left: 0.w,
            right: 0.w,
            child: Center(
              child: Column(
                children: [
                  // Loading indicator
                  SizedBox(
                    height: 24.h,
                    width: 24.w,
                    child: const CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white70),
                    ),
                  ),
                  SizedBox(height: 16.h),
                  // Footer text
                  Text(
                    'POWERED BY NCCS',
                    style: TextStyle(
                      letterSpacing: 1.sp,
                      fontSize: 12.sp,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    debugPrint('SplashScreen disposed');
    super.dispose();
  }
}
