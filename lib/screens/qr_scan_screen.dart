import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:clinic_care/screens/login_screen.dart';
import 'package:clinic_care/services/constants.dart';
import 'package:clinic_care/services/org_config_service.dart';
import 'package:clinic_care/widgets/snackbar.dart';

class OrgQrScanScreen extends StatefulWidget {
  const OrgQrScanScreen({super.key});

  @override
  State<OrgQrScanScreen> createState() => _OrgQrScanScreenState();
}

class _OrgQrScanScreenState extends State<OrgQrScanScreen> {
  final MobileScannerController _controller = MobileScannerController();
  bool _handling = false;
  String? _error;
  String? _lastRaw;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_handling) return;
    final barcode = capture.barcodes.isNotEmpty ? capture.barcodes.first : null;
    final raw = barcode?.rawValue?.trim();
    if (raw == null || raw.isEmpty) {
      debugPrint('QR scan: detected but raw value is empty');
      return;
    }
    if (raw == _lastRaw) return;
    _lastRaw = raw;
    debugPrint('QR scanned raw data: $raw');

    final config = OrgConfigService.parseQr(raw);
    if (config == null) {
      debugPrint('QR scan not accepted/parsed. Raw data: $raw');
      setState(() {
        _error = 'Invalid QR. Scan your organization QR code.';
      });
      return;
    }

    debugPrint(
      'QR parsed config: baseUrl=${config.baseUrl}, companyName=${config.companyName}, logoUrl=${config.logoUrl}',
    );

    setState(() {
      _handling = true;
      _error = null;
    });

    await OrgConfigService.save(config);
    await ApiEndpoints.loadOrgConfig();

    if (!mounted) return;
    showCustomSnackbar(
      context,
      title: 'Connected',
      subtitle: config.companyName.isNotEmpty
          ? 'Organization set to ${config.companyName}'
          : 'Organization configured successfully',
      bgColor: Colors.green.shade700,
      icon: Icons.check_circle,
    );

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Scan Organization QR'),
        actions: [
          IconButton(
            onPressed: () => _controller.toggleTorch(),
            icon: const Icon(Icons.flash_on_rounded),
          ),
          IconButton(
            onPressed: () => _controller.switchCamera(),
            icon: const Icon(Icons.cameraswitch_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                MobileScanner(
                  controller: _controller,
                  onDetect: _onDetect,
                ),
                Center(
                  child: Container(
                    width: 240.w,
                    height: 240.w,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16.r),
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            color: Colors.white,
            padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 20.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Scan your company QR',
                  style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w700, color: const Color(0xFF1F2937)),
                ),
                SizedBox(height: 6.h),
                Text(
                  'QR should contain base URL, company name, and logo URL.',
                  style: TextStyle(fontSize: 12.sp, color: Colors.grey.shade700),
                ),
                if (_error != null) ...[
                  SizedBox(height: 10.h),
                  Text(
                    _error!,
                    style: TextStyle(fontSize: 12.sp, color: Colors.red.shade700, fontWeight: FontWeight.w600),
                  ),
                ],
                SizedBox(height: 8.h),
                Text(
                  'You can scan again if the QR is wrong.',
                  style: TextStyle(fontSize: 11.sp, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
