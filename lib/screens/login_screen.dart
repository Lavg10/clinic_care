import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:clinic_care/provider/login_provider.dart';
import 'package:clinic_care/screens/auth/forgot_password.dart';
import 'package:clinic_care/screens/dashboard.dart';
import 'package:clinic_care/screens/qr_scan_screen.dart';
import 'package:clinic_care/screens/terms_and_conditions.dart';
import 'package:clinic_care/services/app_upgrader.dart';
import 'package:clinic_care/services/constants.dart';
import 'package:clinic_care/services/notification_services.dart';
import 'package:clinic_care/services/org_config_service.dart';
import 'package:provider/provider.dart';
import 'package:upgrader/upgrader.dart';

class LoginScreen extends StatefulWidget {
  final bool showSessionExpired;

  const LoginScreen({super.key, this.showSessionExpired = false});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _userNameController =
      TextEditingController(text: kDebugMode ? '5005' : '');
  final TextEditingController _passwordController =
      TextEditingController(text: kDebugMode ? 'password' : '');

  bool _isInvalidDetails = false;
  bool _showSessionExpired = false;
  bool _hidePassword = true;
  bool _isLoading = false;
  bool _rememberMe = false;

  Timer? _invalidDetailsTimer;
  Timer? _sessionTimer;

  String _deviceToken = '';
  late String _platformDetails;

  @override
  void initState() {
    super.initState();
    _showSessionExpired = widget.showSessionExpired;

    if (_showSessionExpired) {
      _sessionTimer = Timer(const Duration(seconds: 5), () {
        if (mounted) {
          setState(() => _showSessionExpired = false);
        }
      });
    }

    _initializeDeviceInfo();
    _loadRememberedUsername();
  }

  Future<void> _loadRememberedUsername() async {
    final authProvider = Provider.of<LoginProvider>(context, listen: false);
    final rememberedUsername = await authProvider.getRememberedUsername();

    if (!mounted) return;

    if (rememberedUsername != null && rememberedUsername.isNotEmpty) {
      setState(() {
        _userNameController.text = rememberedUsername;
        _rememberMe = true;
      });
    }
  }

  Future<void> _initializeDeviceInfo() async {
    try {
      _deviceToken = await NotificationService.instance.getTokenAsync();
      _platformDetails = Platform.isAndroid ? 'Android' : 'iOS';

      debugPrint('Device Token: $_deviceToken');
      debugPrint('Platform: $_platformDetails');
    } catch (e) {
      debugPrint('Error initializing device info: $e');
      _deviceToken = '';
      _platformDetails = Platform.isAndroid ? 'Android' : 'iOS';
    }
  }

  @override
  Widget build(BuildContext context) {
    return UpgradeAlert(
      upgrader: AppUpgrader().upgrader,
      child: Scaffold(
        backgroundColor: const Color(0xFFF6F7FB),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 20.h),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 420.w),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildHeader(),
                    SizedBox(height: 28.h),
                    _buildFormCard(),
                    SizedBox(height: 24.h),
                    _buildFooter(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final company = ApiEndpoints.companyName.isNotEmpty ? ApiEndpoints.companyName : 'Clinic Care';
    return Column(
      children: [
        Container(
          width: 132.w,
          height: 132.w,
          padding: EdgeInsets.all(18.w),
          decoration: BoxDecoration(
            color: ApiEndpoints.nccsColor.withValues(alpha: 0.08),
            shape: BoxShape.circle,
          ),
          child: ApiEndpoints.logoUrl.isNotEmpty
              ? ClipOval(
                  child: Image.network(
                    ApiEndpoints.logoUrl,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      return Image.asset(
                        'assets/lms.png',
                        fit: BoxFit.contain,
                        color: ApiEndpoints.nccsColor,
                        colorBlendMode: BlendMode.srcIn,
                      );
                    },
                  ),
                )
              : Image.asset(
                  'assets/lms.png',
                  fit: BoxFit.contain,
                  color: ApiEndpoints.nccsColor,
                  colorBlendMode: BlendMode.srcIn,
                  frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
                    if (wasSynchronouslyLoaded) return child;
                    return AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      child: frame != null
                          ? child
                          : Center(
                              child: SpinKitCircle(
                                color: ApiEndpoints.nccsColor,
                                size: 30.w,
                              ),
                            ),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) {
                    return Icon(
                      Icons.school_outlined,
                      color: ApiEndpoints.nccsColor,
                      size: 56.w,
                    );
                  },
                ),
        ),
        SizedBox(height: 20.h),
        Text(
          'Welcome back',
          style: TextStyle(
            fontSize: 26.sp,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF1F2937),
            height: 1.2,
          ),
        ),
        SizedBox(height: 6.h),
        Text(
          '$company',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14.sp,
            color: const Color(0xFF6B7280),
            height: 1.4,
          ),
        ),
      ],
    );
  }

  Widget _buildFormCard() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 24.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
        border: Border.all(color: const Color(0xFFEEF0F4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_showSessionExpired) ...[
            _buildMessageBanner(
              icon: Icons.info_outline_rounded,
              message: 'Session expired. Please sign in again.',
              background: const Color(0xFFFFF8E6),
              border: const Color(0xFFFDE68A),
              foreground: const Color(0xFF92400E),
            ),
            SizedBox(height: 14.h),
          ],
          if (_isInvalidDetails) ...[
            _buildMessageBanner(
              icon: Icons.error_outline_rounded,
              message: 'Incorrect username or password.',
              background: const Color(0xFFFEF2F2),
              border: const Color(0xFFFECACA),
              foreground: const Color(0xFFB91C1C),
            ),
            SizedBox(height: 14.h),
          ],
          _buildFieldLabel('Username'),
          SizedBox(height: 8.h),
          _buildTextField(
            controller: _userNameController,
            hintText: 'Enter your NCCS ID',
            icon: Icons.person_outline_rounded,
            enabled: !_isLoading,
          ),
          SizedBox(height: 16.h),
          _buildFieldLabel('Password'),
          SizedBox(height: 8.h),
          _buildTextField(
            controller: _passwordController,
            hintText: 'Enter your password',
            icon: Icons.lock_outline_rounded,
            enabled: !_isLoading,
            obscureText: _hidePassword,
            suffix: IconButton(
              onPressed: _isLoading
                  ? null
                  : () {
                      setState(() {
                        _hidePassword = !_hidePassword;
                      });
                    },
              icon: Icon(
                _hidePassword
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: const Color(0xFF6B7280),
                size: 20.sp,
              ),
              splashRadius: 20.r,
              tooltip: _hidePassword ? 'Show password' : 'Hide password',
            ),
          ),
          SizedBox(height: 10.h),
          _buildRememberAndForgot(),
          SizedBox(height: 20.h),
          _buildLoginButton(),
        ],
      ),
    );
  }

  Widget _buildFieldLabel(String label) {
    return Text(
      label,
      style: TextStyle(
        fontSize: 13.sp,
        fontWeight: FontWeight.w600,
        color: const Color(0xFF374151),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    required IconData icon,
    required bool enabled,
    bool obscureText = false,
    Widget? suffix,
  }) {
    return TextField(
      controller: controller,
      enabled: enabled,
      obscureText: obscureText,
      style: TextStyle(
        fontSize: 14.sp,
        color: const Color(0xFF111827),
      ),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(
          fontSize: 14.sp,
          color: const Color(0xFF9CA3AF),
        ),
        prefixIcon: Icon(icon, color: const Color(0xFF6B7280), size: 20.sp),
        suffixIcon: suffix,
        filled: true,
        fillColor: enabled ? const Color(0xFFFAFAFC) : const Color(0xFFF3F4F6),
        contentPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.r),
          borderSide: const BorderSide(color: Color(0xFFDDE2EA)),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.r),
          borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.r),
          borderSide: const BorderSide(
            color: ApiEndpoints.nccsColor,
            width: 1.4,
          ),
        ),
      ),
    );
  }

  Widget _buildMessageBanner({
    required IconData icon,
    required String message,
    required Color background,
    required Color border,
    required Color foreground,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: foreground, size: 18.sp),
          SizedBox(width: 10.w),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: foreground,
                fontSize: 12.sp,
                fontWeight: FontWeight.w500,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRememberAndForgot() {
    return Row(
      children: [
        SizedBox(
          width: 22.w,
          height: 22.w,
          child: Checkbox(
            value: _rememberMe,
            onChanged: _isLoading
                ? null
                : (value) {
                    setState(() {
                      _rememberMe = value ?? false;
                    });
                  },
            activeColor: ApiEndpoints.nccsColor,
            side: const BorderSide(color: Color(0xFF9CA3AF)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4.r),
            ),
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.compact,
          ),
        ),
        SizedBox(width: 8.w),
        Expanded(
          child: GestureDetector(
            onTap: _isLoading
                ? null
                : () {
                    setState(() {
                      _rememberMe = !_rememberMe;
                    });
                  },
            child: Text(
              'Remember me',
              style: TextStyle(
                fontSize: 13.sp,
                color: const Color(0xFF4B5563),
              ),
            ),
          ),
        ),
        TextButton(
          onPressed: _isLoading
              ? null
              : () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ForgotPasswordScreen(),
                    ),
                  );
                },
          style: TextButton.styleFrom(
            padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 4.h),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            foregroundColor: ApiEndpoints.nccsColor,
          ),
          child: Text(
            'Forgot password?',
            style: TextStyle(
              fontSize: 13.sp,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLoginButton() {
    return SizedBox(
      height: 48.h,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _handleLogin,
        style: ElevatedButton.styleFrom(
          backgroundColor: ApiEndpoints.nccsColor,
          disabledBackgroundColor: ApiEndpoints.nccsColor.withValues(alpha: 0.7),
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.r),
          ),
        ),
        child: _isLoading
            ? SizedBox(
                width: 22.w,
                height: 22.w,
                child: const CircularProgressIndicator(
                  strokeWidth: 2.4,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : Text(
                'Sign in',
                style: TextStyle(
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                ),
              ),
      ),
    );
  }

  Widget _buildFooter() {
    return Column(
      children: [
        // Text(
        //   'Powered by ${ApiEndpoints.companyName.isNotEmpty ? ApiEndpoints.companyName : "NCCS"}',
        //   textAlign: TextAlign.center,
        //   style: TextStyle(
        //     fontSize: 12.sp,
        //     color: const Color(0xFF9CA3AF),
        //     fontWeight: FontWeight.w500,
        //     letterSpacing: 0.3,
        //   ),
        // ),
         Text(
          'Powered by Clinic Care',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12.sp,
            color: const Color(0xFF9CA3AF),
            fontWeight: FontWeight.w500,
            letterSpacing: 0.3,
          ),
        ),
        // SizedBox(height: 6.h),
        // IconButton(
        //   tooltip: 'Scan organization QR again',
        //   onPressed: _isLoading
        //       ? null
        //       : () async {
        //           final authProvider = Provider.of<LoginProvider>(context, listen: false);
        //           await authProvider.logout();
        //           await OrgConfigService.clear();
        //           if (!mounted) return;
        //           Navigator.pushAndRemoveUntil(
        //             context,
        //             MaterialPageRoute(builder: (_) => const OrgQrScanScreen()),
        //             (route) => false,
        //           );
        //         },
        //   icon: Icon(
        //     Icons.qr_code_scanner_rounded,
        //     color: ApiEndpoints.nccsColor,
        //     size: 24.sp,
        //   ),
        // ),
      ],
    );
  }

  Future<void> _handleLogin() async {
    setState(() {
      _isLoading = true;
      _isInvalidDetails = false;
      _showSessionExpired = false;
    });

    final username = _userNameController.text.trim();
    final password = _passwordController.text.trim();

    if (username.isEmpty || password.isEmpty) {
      setState(() {
        _isLoading = false;
        _isInvalidDetails = true;
      });
      _startInvalidDetailsTimer();
      return;
    }

    try {
      final authProvider = Provider.of<LoginProvider>(context, listen: false);

      final success = await authProvider.login(
        username,
        password,
        _deviceToken,
        _platformDetails,
      );

      if (!mounted) return;

      if (success) {
        if (_rememberMe) {
          await authProvider.saveRememberedUsername(username);
        } else {
          await authProvider.clearRememberedUsername();
        }

        await authProvider.checkTermsAndConditionsStatus();

        if (!mounted) return;

        final showTerms =
            authProvider.isActiveTermsAndConditions &&
            !authProvider.hasApprovedTermsAndConditions;

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) =>
                showTerms ? const TermsPage() : const Dashboard(),
          ),
        );
      } else {
        setState(() {
          _isLoading = false;
          _isInvalidDetails = true;
        });
        _startInvalidDetailsTimer();
      }
    } catch (e) {
      debugPrint('Login error: $e');

      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _isInvalidDetails = true;
      });
      _startInvalidDetailsTimer();
    }
  }

  void _startInvalidDetailsTimer() {
    _invalidDetailsTimer?.cancel();
    _invalidDetailsTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() => _isInvalidDetails = false);
      }
    });
  }

  @override
  void dispose() {
    _userNameController.dispose();
    _passwordController.dispose();
    _invalidDetailsTimer?.cancel();
    _sessionTimer?.cancel();
    super.dispose();
  }
}
