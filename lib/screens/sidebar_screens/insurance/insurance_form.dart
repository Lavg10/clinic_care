import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:http/http.dart' as http;
import 'package:clinic_care/provider/login_provider.dart';
import 'package:clinic_care/services/constants.dart';
import 'package:clinic_care/widgets/appbar.dart';
import 'package:clinic_care/widgets/progress_circle.dart';
import 'package:clinic_care/widgets/snackbar.dart';
import 'package:provider/provider.dart';

class InsuranceForm extends StatefulWidget {
  const InsuranceForm({super.key});

  @override
  State<InsuranceForm> createState() => _InsuranceFormState();
}

class _InsuranceFormState extends State<InsuranceForm> {
  final _formKey = GlobalKey<FormState>();
  List<Map<String, dynamic>> _insuranceData = [];
  List<String> _relationOptions = [];
  bool _loading = true;
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    fetchRelations().then((_) => fetchInsurance());
  }

  Future<void> fetchRelations() async {
    try {
      final authProvider = Provider.of<LoginProvider>(context, listen: false);
      final token = authProvider.token;

      final response = await http.get(
        Uri.parse(
            '${ApiEndpoints.baseUrl}${ApiEndpoints.smallApiV1}${ApiEndpoints.insurance}${ApiEndpoints.relation}'),
        headers: {
          'Authorization': '$token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _relationOptions = List<String>.from(data);
        });
      } else {
        showCustomSnackbar(context,
            title: 'Error',
            subtitle: 'Failed to load relation!',
            bgColor: Colors.red.shade900,
            icon: Icons.error);
      }
    } catch (e) {
      debugPrint("fetchRelations error: $e");
      showCustomSnackbar(context,
          title: 'Error',
          subtitle: 'Unable to fetch relation.',
          bgColor: Colors.red.shade900,
          icon: Icons.error);
    }
  }

  Future<void> fetchInsurance() async {
    try {
      final authProvider = Provider.of<LoginProvider>(context, listen: false);
      final token = authProvider.token;

      final response = await http.get(
        Uri.parse(
            '${ApiEndpoints.baseUrl}${ApiEndpoints.smallApiV1}${ApiEndpoints.insurance}/user/details'),
        headers: {
          'Authorization': '$token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final List<dynamic> entries = data['data'] ?? [];

        setState(() {
          _insuranceData = entries
              .map((item) => {
                    'name': TextEditingController(text: item['name'] ?? ''),
                    'age': TextEditingController(
                        text: item['age']?.toString() ?? ''),
                    'relation': item['relation'] ?? '',
                  })
              .toList();
          _loading = false;
        });
      } else {
        setState(() => _loading = false);
        showCustomSnackbar(context,
            title: 'Error',
            subtitle: 'Failed to load insurance!',
            bgColor: Colors.red.shade900,
            icon: Icons.error);
      }
    } catch (e) {
      debugPrint("fetchInsurance error: $e");
      setState(() => _loading = false);
      showCustomSnackbar(context,
          title: 'Error',
          subtitle: 'Unable to fetch insurance.',
          bgColor: Colors.red.shade900,
          icon: Icons.error);
    }
  }

  Future<void> updateInsurance() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      final authProvider = Provider.of<LoginProvider>(context, listen: false);
      final token = authProvider.token;

      // Construct the payload in the expected format
      final Map<String, dynamic> payload = {
        "family_members": _insuranceData.map((entry) {
          return {
            "name": entry['name']?.text.trim() ?? '',
            "age": int.tryParse(entry['age']?.text.trim() ?? '') ?? 0,
            "relation": entry['relation'] ?? '',
          };
        }).toList()
      };

      final url = Uri.parse('${ApiEndpoints.baseUrl}${ApiEndpoints.smallApiV1}'
          '${ApiEndpoints.insurance}/user/details${ApiEndpoints.update}');

      print('${ApiEndpoints.baseUrl}${ApiEndpoints.smallApiV1}'
          '${ApiEndpoints.insurance}/user/details${ApiEndpoints.update}');
      final response = await http.post(
        url,
        headers: {
          'Authorization': '$token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(payload),
      );
      print(response.body);
      print(response.statusCode);
      if (response.statusCode == 200) {
        showCustomSnackbar(
          context,
          title: 'Success',
          subtitle: 'Insurance updated.',
          bgColor: Colors.green.shade900,
          icon: Icons.check_circle,
        );
        setState(() => _isEditing = false);
      } else {
        debugPrint('updateInsurance failed: ${response.body}');
        showCustomSnackbar(
          context,
          title: 'Error',
          subtitle: 'Failed to update!',
          bgColor: Colors.red.shade900,
          icon: Icons.cancel,
        );
      }
    } catch (e) {
      debugPrint("updateInsurance error: $e");
      showCustomSnackbar(
        context,
        title: 'Error',
        subtitle: '500 Server error!',
        bgColor: Colors.red.shade900,
        icon: Icons.cancel,
      );
    }
  }

  Widget buildInsuranceFields() {
    return Column(
      children: _insuranceData.asMap().entries.map((entry) {
        int index = entry.key;
        var item = entry.value;

        return Padding(
          padding: EdgeInsets.only(bottom: 10.0.h),
          child: Card(
            color: Colors.white,
            surfaceTintColor: const Color.fromRGBO(242, 242, 242, 1.0),
            elevation: 0.2,
            child: Padding(
              padding: EdgeInsets.all(8.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextFormField(
                    controller: item['name'],
                    enabled: _isEditing,
                    decoration: InputDecoration(
                      labelText: 'Name',
                      labelStyle: TextStyle(fontSize: 12.sp),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8.r)),
                      contentPadding: EdgeInsets.symmetric(
                          horizontal: 12.w, vertical: 10.h),
                    ),
                    validator: (val) =>
                        val!.trim().isEmpty ? 'Name required' : null,
                  ),
                  SizedBox(height: 10.h),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: item['age'],
                          enabled: _isEditing,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly
                          ],
                          decoration: InputDecoration(
                            labelText: 'Age',
                            labelStyle: TextStyle(fontSize: 12.sp),
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8.r)),
                            contentPadding: EdgeInsets.symmetric(
                                horizontal: 12.w, vertical: 10.h),
                          ),
                          validator: (val) {
                            if (val == null || val.trim().isEmpty)
                              return 'Age required';
                            final age = int.tryParse(val);
                            if (age == null || age <= 0)
                              return 'Enter valid age';
                            return null;
                          },
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: _isEditing
                            ? DropdownButtonFormField<String>(
                                value: item['relation'].toString().isNotEmpty
                                    ? item['relation']
                                    : null,
                                dropdownColor: Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(8.r),
                                decoration: InputDecoration(
                                  labelText: 'Relation',
                                  labelStyle: TextStyle(fontSize: 12.sp),
                                  border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8.r)),
                                  contentPadding: EdgeInsets.symmetric(
                                      horizontal: 12.w, vertical: 10.h),
                                ),
                                items: _relationOptions.map((relation) {
                                  return DropdownMenuItem<String>(
                                    value: relation,
                                    child: Text(
                                      relation,
                                      // style: TextStyle(
                                      //     color: _isEditing
                                      //         ? Colors.black
                                      //         : Colors.yellow),
                                    ),
                                  );
                                }).toList(),
                                onChanged: (value) =>
                                    setState(() => item['relation'] = value!),
                                validator: (val) => val == null || val.isEmpty
                                    ? 'Select relation'
                                    : null,
                              )
                            : TextFormField(
                                initialValue: item['relation'],
                                enabled: false,
                                readOnly: true,
                                decoration: InputDecoration(
                                  labelText: 'Relation',
                                  labelStyle: TextStyle(
                                    fontSize: 14.sp,
                                  ),
                                  border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8.r)),
                                  contentPadding: EdgeInsets.symmetric(
                                      horizontal: 12.w, vertical: 10.h),
                                ),
                              ),
                      ),
                      if (_isEditing && _insuranceData.length > 1)
                        Row(
                          children: [
                            SizedBox(width: 10.w),
                            IconButton(
                              onPressed: () => setState(
                                  () => _insuranceData.removeAt(index)),
                              icon: Icon(
                                Icons.remove_circle,
                                color: Colors.red.shade900,
                                size: 20.w,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(
        titleText: 'Insurance Form',
      ),
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      body: _loading
          ? const Center(child: ProgressCircle())
          : Stack(
              children: [
                SingleChildScrollView(
                  padding: EdgeInsets.all(16.w),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        // Show form fields if data exists, or show empty form if no data
                        _insuranceData.isEmpty
                            ? _buildEmptyState()
                            : buildInsuranceFields(),

                        // Show "Add More" button when editing (regardless of data state)
                        if (_isEditing)
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: () {
                                setState(() {
                                  _insuranceData.add({
                                    'name': TextEditingController(),
                                    'age': TextEditingController(),
                                    'relation': '',
                                  });
                                });
                              },
                               icon: Icon(Icons.add_rounded,
                                   color: Colors.white, size: 14.w),
                              label: Text('Add',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12.sp)),
                              style: TextButton.styleFrom(
                                  backgroundColor: ApiEndpoints.nccsColor),
                            ),
                          ),

                        SizedBox(height: 20.h),

                        // Show update button only when editing and has data
                        if (_isEditing && _insuranceData.isNotEmpty)
                          ElevatedButton(
                            onPressed: () {
                              if (_formKey.currentState!.validate()) {
                                updateInsurance();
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
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: 16.h,
                  right: 16.w,
                  child: Container(
                    height: 30.h,
                    width: 30.w,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _isEditing
                          ? Colors.red.shade900
                          : ApiEndpoints.nccsColor,
                    ),
                    child: IconButton(
                      icon: Icon(
                        _isEditing ? Icons.close : Icons.edit,
                        color: Colors.white,
                        size: 16.w,
                      ),
                      onPressed: () => setState(() => _isEditing = !_isEditing),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

// Add this new method to show empty state with helpful message
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            height: 80.h,
          ),
          Icon(
            Icons.family_restroom_rounded,
            size: 80.w,
            color: Colors.grey.shade400,
          ),
          SizedBox(height: 20.h),
          Text(
            'No Insurance Information',
            style: TextStyle(
              fontSize: 18.sp,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade600,
            ),
          ),
          SizedBox(height: 10.h),
          Text(
            _isEditing
                ? 'Tap "Add" to add family members.'
                : 'Tap "Edit" to add family members.',
            style: TextStyle(
              fontSize: 14.sp,
              color: Colors.grey.shade500,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 30.h),
        ],
      ),
    );
  }
}
