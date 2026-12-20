import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:clinic_care/services/constants.dart';
import 'package:clinic_care/widgets/alert_box.dart';
import 'package:clinic_care/widgets/appbar.dart';
import 'package:clinic_care/widgets/progress_circle.dart';
import 'package:provider/provider.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:clinic_care/provider/login_provider.dart';
import 'dashboard.dart';
import 'login_screen.dart';

class TermsPage extends StatefulWidget {
  const TermsPage({super.key});

  @override
  State<TermsPage> createState() => _TermsPageState();
}

class _TermsPageState extends State<TermsPage> {
  bool _isAccepting = false;
  bool _isDeclining = false;
  bool _pdfError = false;

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      // Prevent back button navigation
      onWillPop: () async => false,
      child: Scaffold(
        appBar: const CustomAppBar(
          titleText: 'Terms and Conditions',
          showLeadingIcon: false,
          showNotificationIcon: false,
        ),
        backgroundColor: Colors.white,
        body: Column(
          children: [
            Expanded(
              child: _buildPdfViewer(),
            ),
            _buildActionButtons(),
          ],
        ),
      ),
    );
  }

  Widget _buildPdfViewer() {
    return Consumer<LoginProvider>(
      builder: (context, loginProvider, child) {
        final pdfUrl = loginProvider.termsAndConditionsUrl;

        if (pdfUrl == null || pdfUrl.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, size: 64, color: Colors.grey),
                SizedBox(height: 16),
                Text(
                  'Unable to load terms and conditions',
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          );
        }

        if (_pdfError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 64, color: Colors.red),
                const SizedBox(height: 16),
                const Text(
                  'Failed to load PDF',
                  style: TextStyle(color: Colors.red),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _pdfError = false;
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ApiEndpoints.nccsColor,
                    padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 12.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6.r),
                    ),
                  ),
                  child: Text(
                    'Retry',
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return SfPdfViewer.network(
          pdfUrl,
          onDocumentLoadFailed: (PdfDocumentLoadFailedDetails details) {
            debugPrint('PDF load failed: ${details.error}');
            if (mounted) {
              setState(() {
                _pdfError = true;
              });
            }
          },
        );
      },
    );
  }

  Widget _buildActionButtons() {
    final isLoading = _isAccepting || _isDeclining;

    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: _buildAcceptButton(isLoading),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: _buildDeclineButton(isLoading),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAcceptButton(bool isLoading) {
    return ElevatedButton(
      onPressed: isLoading ? null : _handleAccept,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.green,
        disabledBackgroundColor: Colors.green.withOpacity(0.6),
        padding: EdgeInsets.symmetric(vertical: 14.h),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6.r),
        ),
        elevation: 0,
      ),
      child: _isAccepting
          ? SizedBox(
        height: 20.h,
        width: 20.w,
        child: const CircularProgressIndicator(
          strokeWidth: 2,
          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
        ),
      )
          : Text(
        'Accept',
        style: TextStyle(
          fontSize: 14.sp,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildDeclineButton(bool isLoading) {
    return ElevatedButton(
      onPressed: isLoading ? null : _handleDecline,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.red.shade900,
        disabledBackgroundColor: Colors.red.shade900.withOpacity(0.6),
        padding: EdgeInsets.symmetric(vertical: 14.h),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6.r),
        ),
        elevation: 0,
      ),
      child: _isDeclining
          ? SizedBox(
        height: 20.h,
        width: 20.w,
        child: const CircularProgressIndicator(
          strokeWidth: 2,
          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
        ),
      )
          : Text(
        'Decline',
        style: TextStyle(
          fontSize: 14.sp,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );
  }

  Future<void> _handleAccept() async {
    setState(() {
      _isAccepting = true;
    });

    try {
      final loginProvider = Provider.of<LoginProvider>(context, listen: false);
      final success = await loginProvider.updateTermsAndConditionsStatus();

      if (!mounted) return;

      if (success) {
        // Use pushAndRemoveUntil to prevent going back to terms
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const Dashboard()),
              (route) => false,
        );
      } else {
        _showErrorDialog('Failed to approve terms and conditions. Please try again.');
      }
    } catch (e) {
      debugPrint('Error accepting terms: $e');
      if (mounted) {
        _showErrorDialog('An error occurred. Please try again.');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isAccepting = false;
        });
      }
    }
  }

  Future<void> _handleDecline() async {
    // Show confirmation dialog
    _showDeclineConfirmation();
  }

  void _showDeclineConfirmation() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return CustomAlertDialog(
          alertText: 'Decline Terms?',
          alertContent: 'Declining the terms and conditions will log you out of the application. Are you sure you want to continue?',
          onYesPressed: () async {
            // Close dialog first
            Navigator.of(dialogContext).pop();

            // Then handle decline logout
            await _performDeclineLogout();
          },
        );
      },
    );
  }

  Future<void> _performDeclineLogout() async {
    setState(() {
      _isDeclining = true;
    });

    try {
      final loginProvider = Provider.of<LoginProvider>(context, listen: false);
      await loginProvider.logout();

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
            (route) => false,
      );
    } catch (e) {
      debugPrint('Error declining terms: $e');
      if (mounted) {
        _showErrorDialog('An error occurred while logging out.');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isDeclining = false;
        });
      }
    }
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return CustomAlertDialog(
          alertText: 'Error',
          alertContent: message,
          onYesPressed: () {
            Navigator.of(dialogContext).pop();
          },
        );
      },
    );
  }
}