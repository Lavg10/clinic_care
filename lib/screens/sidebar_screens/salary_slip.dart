import 'dart:convert';
import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:http/http.dart' as http;
import 'package:clinic_care/provider/login_provider.dart';
import 'package:clinic_care/services/constants.dart';
import 'package:clinic_care/widgets/appbar.dart';
import 'package:clinic_care/widgets/progress_circle.dart';
import 'package:clinic_care/widgets/snackbar.dart';
import 'package:provider/provider.dart';
import 'package:webview_flutter/webview_flutter.dart';

class SalaryPage extends StatefulWidget {
  @override
  State<SalaryPage> createState() => _SalaryPageState();
}

class _SalaryPageState extends State<SalaryPage> {
  String? panCard;
  bool _loading = true;
  String? _errorMessage;
  bool _isSubmitting = false;


  WebViewController? _webViewController;
  bool _webViewLoading = false;
  bool _webViewError = false;

  // Form related
  final TextEditingController _panController = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    fetchSalaryData();
  }

  @override
  void dispose() {
    _panController.dispose();
    super.dispose();
  }

  Future<void> fetchSalaryData() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    try {
      final authProvider = Provider.of<LoginProvider>(context, listen: false);
      final token = authProvider.token;

      final response = await http.get(
        Uri.parse(
            '${ApiEndpoints.baseUrl}${ApiEndpoints.smallApiV1}/profile/salary/show'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': '$token',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final salary = data['salary'] ?? {};

        setState(() {
          panCard = salary['pan_card'];
          _loading = false;
        });

        // If PAN card exists, initialize WebView
        if (panCard != null && panCard!.trim().isNotEmpty) {
          _initializeWebView();
        }
      } else {
        setState(() {
          _loading = false;
          _errorMessage = 'Unable to load salary data. Please try again later.';
        });
      }
    } catch (e) {
      setState(() {
        _loading = false;
        _errorMessage = 'Unable to load salary data. Please try again later.';
      });
    }
  }

  void _initializeWebView() {
    if (panCard == null || panCard!.isEmpty) return;

    setState(() {
      _webViewLoading = true;
      _webViewError = false;
    });

    _webViewController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (String url) {
            setState(() {
              _webViewLoading = true;
              _webViewError = false;
            });
          },
          onPageFinished: (String url) {
            setState(() {
              _webViewLoading = false;
            });
          },
          onWebResourceError: (WebResourceError error) {
            setState(() {
              _webViewLoading = false;
              _webViewError = true;
            });
          },
        ),
      )
      ..loadRequest(
        Uri.parse('https://account.nccs.edu.np/mob-salary/$panCard'),
      );
  }

  Future<void> _refreshWebView() async {
    if (_webViewController != null) {
      setState(() {
        _webViewLoading = true;
        _webViewError = false;
      });
      await _webViewController!.reload();
    }
  }

  void _showEditPanDialog() {
    // Pre-fill the controller with existing PAN if available
    _panController.text = panCard ?? '';

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Stack(
            children: [
              Positioned.fill(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 5.0, sigmaY: 5.0),
                  child: Container(
                    color: const Color.fromARGB(0, 0, 0, 0),
                  ),
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                padding: EdgeInsets.all(20.w),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.credit_card,
                          color: ApiEndpoints.nccsColor,
                          size: 24.sp,
                        ),
                        SizedBox(width: 12.w),
                        Text(
                          panCard == null || panCard!.isEmpty
                              ? 'Add PAN Number'
                              : 'Update PAN Number',
                          style: TextStyle(
                            fontSize: 18.sp,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 20.h),
                    Form(
                      key: _formKey,
                      child: TextFormField(
                        controller: _panController,
                        decoration: InputDecoration(
                          labelText: 'PAN Card Number',
                          hintText: 'Enter your PAN number',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8.r),
                          ),
                          prefixIcon: const Icon(Icons.badge),
                          filled: true,
                          fillColor: Colors.grey[50],
                        ),
                        textCapitalization: TextCapitalization.characters,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'PAN card number cannot be empty';
                          }
                          return null;
                        },
                      ),
                    ),
                    SizedBox(height: 20.h),
                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: () {
                              Navigator.of(context).pop();
                              _panController.clear();
                            },
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.symmetric(vertical: 12.h),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8.r),
                                side: BorderSide(color: Colors.grey.shade300),
                              ),
                            ),
                            child: Text(
                              'Cancel',
                              style: TextStyle(
                                fontSize: 14.sp,
                                color: Colors.grey[700],
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _isSubmitting
                                ? null
                                : () {
                              if (_formKey.currentState!.validate()) {
                                Navigator.of(context).pop();
                                _showConfirmationDialog(_panController.text.trim());
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: ApiEndpoints.nccsColor,
                              foregroundColor: Colors.white,
                              padding: EdgeInsets.symmetric(vertical: 12.h),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8.r),
                              ),
                            ),
                            child: _isSubmitting
                                ? SizedBox(
                              height: 16.h,
                              width: 16.w,
                              child: const CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                                : Text(
                              'Save',
                              style: TextStyle(
                                fontSize: 14.sp,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    ).then((_) {
      // Clear controller when dialog is dismissed
      _panController.clear();
    });
  }

  void _showConfirmationDialog(String panNumber) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Stack(
            children: [
              Positioned.fill(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 5.0, sigmaY: 5.0),
                  child: Container(
                    color: const Color.fromARGB(0, 0, 0, 0),
                  ),
                ),
              ),
              CupertinoAlertDialog(
                title: Center(
                  child: Padding(
                    padding: EdgeInsets.all(8.0.w),
                    child: Text(
                      'PAN: $panNumber',
                      style: TextStyle(fontSize: 14.sp, letterSpacing: 0.1.w),
                    ),
                  ),
                ),
                content: Text(
                  'Are you sure?',
                  style: TextStyle(fontSize: 12.sp, letterSpacing: 0.2.w),
                ),
                actions: <Widget>[
                  CupertinoDialogAction(
                    child: Text(
                      "Confirm",
                      style: TextStyle(
                        color: Colors.green,
                        fontSize: 14.sp,
                      ),
                    ),
                    onPressed: () {
                      Navigator.of(context).pop();
                      _submitPanCard(panNumber);
                    },
                  ),
                  CupertinoDialogAction(
                    child: Text(
                      "Cancel",
                      style: TextStyle(
                        color: Colors.red,
                        fontSize: 14.sp,
                      ),
                    ),
                    onPressed: () {
                      Navigator.of(context).pop();
                    },
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _submitPanCard(String panNumber) async {
    setState(() {
      _isSubmitting = true;
    });

    try {
      final authProvider = Provider.of<LoginProvider>(context, listen: false);
      final token = authProvider.token;

      final url = '${ApiEndpoints.baseUrl}${ApiEndpoints.smallApiV1}/profile/pan-card/update';

      debugPrint("🔵 Hitting PAN update API: $url");
      debugPrint("📝 Request Body: ${json.encode({'pan_card': panNumber})}");
      debugPrint("🔑 Token: $token");

      final response = await http.post(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': '$token',
        },
        body: json.encode({'pan_card': panNumber}),
      );

      debugPrint("🔵 Status Code: ${response.statusCode}");
      debugPrint("📩 Response Body: ${response.body}");

      setState(() {
        _isSubmitting = false;
      });

      if (response.statusCode == 200) {
        debugPrint("✅ PAN update successful!");

        setState(() {
          panCard = panNumber;
        });

        showCustomSnackbar(
          context,
          title: 'Success',
          subtitle: 'PAN card saved successfully!',
          bgColor: Colors.green.shade900,
          icon: Icons.check_circle,
        );

        _initializeWebView();
      } else {
        debugPrint("❌ API returned error status.");
        showCustomSnackbar(
          context,
          title: 'Error',
          subtitle: 'Failed to save PAN card. Please try again.',
          bgColor: Colors.red.shade900,
          icon: Icons.cancel,
        );
      }
    } catch (e, stack) {
      setState(() {
        _isSubmitting = false;
      });

      debugPrint("🔥 Exception occurred: $e");
      debugPrint("🛑 Stack trace: $stack");

      showCustomSnackbar(
        context,
        title: 'Error',
        subtitle: 'An error occurred. Please try again.',
        bgColor: Colors.red.shade900,
        icon: Icons.cancel,
      );
    }
  }

  Widget _buildPanCardForm() {
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(24.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(
              Icons.credit_card,
              size: 64.sp,
              color: ApiEndpoints.nccsColor,
            ),
            SizedBox(height: 24.h),
            Text(
              'Enter PAN Card Number',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20.sp,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              'Please enter your PAN card number to view salary information',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.sp,
                color: Colors.grey[600],
              ),
            ),
            SizedBox(height: 32.h),
            Form(
              key: _formKey,
              child: TextFormField(
                controller: _panController,
                decoration: InputDecoration(
                  labelText: 'PAN Card Number',
                  hintText: 'Enter your PAN number',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  prefixIcon: const Icon(Icons.credit_card),
                ),
                textCapitalization: TextCapitalization.characters,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'PAN card number cannot be empty';
                  }
                  return null;
                },
              ),
            ),
            SizedBox(height: 24.h),
            ElevatedButton(
              onPressed: _isSubmitting
                  ? null
                  : () {
                if (_formKey.currentState!.validate()) {
                  _showConfirmationDialog(_panController.text.trim());
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: ApiEndpoints.nccsColor,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: 16.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8.r),
                ),
              ),
              child: _isSubmitting
                  ? SizedBox(
                height: 20.h,
                width: 20.w,
                child: const CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
                  : Text(
                'Submit',
                style: TextStyle(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            SizedBox(height: 16.h),
            Container(
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(8.r),
                border: Border.all(color: Colors.orange.shade200),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    color: Colors.orange.shade700,
                    size: 20.sp,
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Text(
                      'You can update your PAN card number anytime by clicking the edit button.',
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: Colors.orange.shade900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Salary'),
        backgroundColor: ApiEndpoints.nccsColor,
        foregroundColor: Colors.white,
        actions: [
          // Show edit button only when PAN card exists and WebView is loaded
          if (panCard != null && panCard!.trim().isNotEmpty)
            IconButton(
              icon: const Icon(Icons.edit),
              tooltip: 'Edit PAN Number',
              onPressed: _showEditPanDialog,
            ),
        ],
      ),
      backgroundColor: Colors.white,
      body: _loading
          ? const Center(child: ProgressCircle())
          : _errorMessage != null
          ? Center(
        child: Padding(
          padding: EdgeInsets.all(24.w),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 64.sp,
                color: Colors.red.shade400,
              ),
              SizedBox(height: 16.h),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14.sp,
                  color: Colors.grey[700],
                ),
              ),
              SizedBox(height: 24.h),
              ElevatedButton.icon(
                onPressed: fetchSalaryData,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: ApiEndpoints.nccsColor,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(
                    horizontal: 24.w,
                    vertical: 12.h,
                  ),
                ),
              ),
            ],
          ),
        ),
      )
          : panCard == null || panCard!.trim().isEmpty
          ? _buildPanCardForm()
          : _webViewController != null
          ? RefreshIndicator(
        onRefresh: _refreshWebView,
        child: Stack(
          children: [
            if (_webViewError)
              Center(
                child: Padding(
                  padding: EdgeInsets.all(24.w),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.error_outline,
                        size: 64.sp,
                        color: Colors.red.shade400,
                      ),
                      SizedBox(height: 16.h),
                      Text(
                        'Failed to load the page',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      SizedBox(height: 8.h),
                      Text(
                        'Please check your internet connection and try again.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13.sp,
                          color: Colors.grey[600],
                        ),
                      ),
                      SizedBox(height: 24.h),
                      ElevatedButton.icon(
                        onPressed: _refreshWebView,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Retry'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: ApiEndpoints.nccsColor,
                          foregroundColor: Colors.white,
                          padding: EdgeInsets.symmetric(
                            horizontal: 24.w,
                            vertical: 12.h,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              WebViewWidget(controller: _webViewController!),
            if (_webViewLoading && !_webViewError)
              const Center(
                child: ProgressCircle(),
              ),
          ],
        ),
      )
          : const Center(child: ProgressCircle()),
    );
  }
}