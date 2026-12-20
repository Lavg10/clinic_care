import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:http/http.dart' as http;
import 'package:clinic_care/provider/login_provider.dart';
import 'package:clinic_care/screens/dashboard.dart';
import 'package:clinic_care/services/constants.dart';
import 'package:clinic_care/widgets/appbar.dart';
import 'package:clinic_care/widgets/no_internet.dart';
import 'package:clinic_care/widgets/progress_circle.dart';
import 'package:clinic_care/widgets/snackbar.dart';
import 'package:provider/provider.dart';

class AddressPage extends StatefulWidget {
  @override
  State<AddressPage> createState() => _AddressPageState();
}

class _AddressPageState extends State<AddressPage>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final Map<String, Map<String, TextEditingController>> _addressControllers = {
    'permanent': {},
    'temporary': {},
  };

  bool _hasPermanent = false;
  bool _hasTemporary = false;
  bool _loading = true;
  bool _isEditing = false; // Add _isEditing variable here

  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    fetchAddress();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _addressControllers.forEach((_, map) {
      map.forEach((__, controller) {
        controller.dispose();
      });
    });
    super.dispose();
  }

  Future<void> fetchAddress() async {
    final authProvider = Provider.of<LoginProvider>(context, listen: false);
    final token = authProvider.token;

    final url = Uri.parse(
        '${ApiEndpoints.baseUrl}${ApiEndpoints.smallApiV1}${ApiEndpoints.profile}${ApiEndpoints.address}${ApiEndpoints.show}');
    debugPrint('Address fetch URL: $url');
    final response = await http.get(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': '$token',
      },
    );
    debugPrint('Address fetch status: ${response.statusCode}');
    debugPrint('Address fetch body: ${response.body}');

    if (response.statusCode == 200) {
      final decoded = json.decode(response.body);
      final data = decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
      final rawAddresses = data['addresses'] ?? data;
      final addressesMap = rawAddresses is Map ? rawAddresses : <dynamic, dynamic>{};

      dynamic permanent = addressesMap['permanent'];
      if (permanent is List && permanent.isNotEmpty) {
        permanent = permanent.first;
      }
      if (permanent is Map) {
        _hasPermanent = true;
        populateControllers('permanent', Map<String, dynamic>.from(permanent));
      }

      dynamic temporary = addressesMap['temporary'];
      if (temporary is List && temporary.isNotEmpty) {
        temporary = temporary.first;
      }
      if (temporary is Map) {
        _hasTemporary = true;
        populateControllers('temporary', Map<String, dynamic>.from(temporary));
      }

      setState(() => _loading = false);
    } else {
      setState(() => _loading = false);
      showCustomSnackbar(
        context,
        title: 'Error',
        subtitle: 'Failed to fetch address info!',
        bgColor: Colors.red.shade900,
        icon: Icons.cancel,
      );
    }
  }

  void populateControllers(String type, Map<String, dynamic> data) {
    _addressControllers[type] = {
      'province': TextEditingController(text: (data['province'] ?? '').toString()),
      'zone': TextEditingController(text: (data['zone'] ?? '').toString()),
      'district': TextEditingController(text: (data['district'] ?? '').toString()),
      'municipality': TextEditingController(text: (data['municipality'] ?? '').toString()),
      'tole': TextEditingController(text: (data['tole'] ?? '').toString()),
      'ward_no': TextEditingController(text: (data['ward_no'] ?? data['ward'] ?? '').toString()),
      'full_address': TextEditingController(text: (data['full_address'] ?? '').toString()),
    };
  }

  Future<void> updateAddress() async {
    final authProvider = Provider.of<LoginProvider>(context, listen: false);
    final token = authProvider.token;

    final body = {
      "addresses": {
        if (_hasPermanent)
          "permanent": [
            buildAddressPayload('permanent'),
          ],
        if (_hasTemporary)
          "temporary": [
            buildAddressPayload('temporary'),
          ],
      }
    };

    final url = Uri.parse(
        '${ApiEndpoints.baseUrl}${ApiEndpoints.smallApiV1}${ApiEndpoints.profile}${ApiEndpoints.address}${ApiEndpoints.update}');
    debugPrint('Address update URL: $url');
    debugPrint('Address update payload: ${jsonEncode(body)}');
    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': '$token',
      },
      body: jsonEncode(body),
    );
    debugPrint('Address update status: ${response.statusCode}');
    debugPrint('Address update body: ${response.body}');

    if (response.statusCode == 200) {
      showCustomSnackbar(
        context,
        title: 'Success',
        subtitle: 'Address updated successfully.',
        bgColor: Colors.green.shade900,
        icon: Icons.check_circle,
      );
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const Dashboard()),
      );
    } else {
      showCustomSnackbar(
        context,
        title: 'Error',
        subtitle: 'Failed to update address!',
        bgColor: Colors.red.shade900,
        icon: Icons.cancel,
      );
    }
  }

  Map<String, dynamic> buildAddressPayload(String type) {
    final controllers = _addressControllers[type]!;
    return {
      "province": controllers['province']!.text,
      "zone": controllers['zone']!.text,
      "district": controllers['district']!.text,
      "municipality": controllers['municipality']!.text,
      "tole": controllers['tole']!.text,
      "ward_no": int.tryParse(controllers['ward_no']!.text) ?? 0,
      "full_address": controllers['full_address']!.text,
    };
  }

  Widget buildAddressForm(String type) {
    final show = type == 'permanent' ? _hasPermanent : _hasTemporary;
    final label =
        type == 'permanent' ? 'Permanent Address' : 'Temporary Address';

    return SingleChildScrollView(
      padding: EdgeInsets.all(16.w),
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.location_on,
                  size: 16.sp,
                  color: type == 'permanent'
                      ? Colors.green.shade900
                      : Colors.grey),
              SizedBox(width: 6.w),
              Text(label,
                  style:
                      TextStyle(fontSize: 14.sp, fontWeight: FontWeight.bold)),
              const Spacer(),
              Container(
                height: 30.h,
                width: 30.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color:
                      _isEditing ? Colors.red.shade900 : ApiEndpoints.nccsColor,
                ),
                child: Center(
                  child: IconButton(
                    icon: Icon(_isEditing ? Icons.close : Icons.edit,
                        color: Colors.white,size: 16.w,),
                    onPressed: () {
                      setState(() {
                        _isEditing = !_isEditing;
                      });
                    },
                  ),
                ),
              ),
            ],
          ),
          if (!show)
            Align(
              alignment: Alignment.centerRight,
              child: _isEditing // Only show "Add" button if in edit mode
                  ? TextButton.icon(
                      onPressed: () {
                        setState(() {
                          type == 'permanent'
                              ? _hasPermanent = true
                              : _hasTemporary = true;
                          populateControllers(type, {
                            'province': '',
                            'zone': '',
                            'district': '',
                            'municipality': '',
                            'tole': '',
                            'ward_no': '',
                            'full_address': '',
                          });
                        });
                      },
                      icon: Icon(Icons.add_location_alt_rounded,
                          color: Colors.white, size: 16.w),
                      label: Text(
                        'Add',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 12.sp,
                            fontWeight: FontWeight.bold),
                      ),
                      style: TextButton.styleFrom(
                        backgroundColor: ApiEndpoints.nccsColor,
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          if (!show)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 8.h),
              child: const LottieNoDataWidget(animationPath: 'no_data.json'),
            ),
          if (show)
            ..._addressControllers[type]!.entries.map(
                  (entry) => Padding(
                    padding: EdgeInsets.symmetric(vertical: 8.h),
                    child: TextFormField(
                      controller: entry.value,
                      enabled: _isEditing,
                      keyboardType: entry.key == 'ward_no'
                          ? TextInputType.number
                          : TextInputType.text,
                      decoration: InputDecoration(
                        labelText:
                            '${entry.key[0].toUpperCase()}${entry.key.substring(1).replaceAll('_', ' ')}',
                        border: const OutlineInputBorder(),
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return '${entry.key.replaceAll('_', ' ').toUpperCase()} is required';
                        }
                        return null;
                      },
                    ),
                  ),
                ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(titleText: 'Address'),
      backgroundColor: Colors.white,
      body: _loading
          ? const Center(child: ProgressCircle())
          : Column(
              children: [
                TabBar(
                  controller: _tabController,
                  labelColor: Colors.black,
                  indicatorColor: ApiEndpoints.nccsColor,
                  tabs: [
                    Tab(
                      child: Text(
                        'Permanent',
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5.sp,
                        ), // Set font size here
                      ),
                    ),
                    Tab(
                      child: Text(
                        'Temporary',
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5.sp,
                        ), // Set font size here
                      ),
                    ),
                  ],
                ),
                Expanded(
                  child: Form(
                    key: _formKey,
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        KeepAlivePage(child: buildAddressForm('permanent')),
                        KeepAlivePage(child: buildAddressForm('temporary')),
                      ],
                    ),
                  ),
                ),
                if (_isEditing) // Only show "Update" button if in edit mode
                  Padding(
                    padding: EdgeInsets.all(16.w),
                    child: ElevatedButton(
                      onPressed: () {
                        if (_formKey.currentState!.validate()) {
                          updateAddress();
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6.r),
                        ),
                      ),
                      child: Text(
                        'Update',
                        style: TextStyle(
                            fontSize: 14.sp,
                            color: Colors.white,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

class KeepAlivePage extends StatefulWidget {
  final Widget child;
  const KeepAlivePage({super.key, required this.child});

  @override
  State<KeepAlivePage> createState() => _KeepAlivePageState();
}

class _KeepAlivePageState extends State<KeepAlivePage>
    with AutomaticKeepAliveClientMixin {
  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }

  @override
  bool get wantKeepAlive => true;
}
