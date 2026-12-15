import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:http/http.dart' as http;
import 'package:clinic_care/provider/login_provider.dart';
import 'package:clinic_care/screens/dashboard.dart';
import 'package:clinic_care/services/constants.dart';
import 'package:clinic_care/widgets/appbar.dart';
import 'package:clinic_care/widgets/progress_circle.dart';
import 'package:clinic_care/widgets/snackbar.dart';
import 'package:provider/provider.dart';

class ContactPage extends StatefulWidget {
  @override
  State<ContactPage> createState() => _ContactPageState();
}

class _ContactPageState extends State<ContactPage> {
  final _formKey = GlobalKey<FormState>();
  List<TextEditingController> _phoneControllers = [];
  List<TextEditingController> _emailControllers = [];

  bool _loading = true;
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    fetchContact();
  }

  Future<void> fetchContact() async {
    final authProvider = Provider.of<LoginProvider>(context, listen: false);
    final token = authProvider.token;

    final response = await http.get(
      Uri.parse(
          '${ApiEndpoints.baseUrl}${ApiEndpoints.smallApiV1}${ApiEndpoints.profile}${ApiEndpoints.contact}${ApiEndpoints.show}'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': '$token',
      },
    );

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final phones = List<String>.from(data['phones'] ?? []);
      final emails = List<String>.from(data['emails'] ?? []);

      setState(() {
        _phoneControllers =
            phones.map((p) => TextEditingController(text: p)).toList();
        _emailControllers = [
          TextEditingController(text: emails.isNotEmpty ? emails.first : '')
        ];
        _loading = false;
      });
    } else {
      setState(() => _loading = false);
      showCustomSnackbar(
        context,
        title: 'Error',
        subtitle: 'Failed to fetch contact info!',
        bgColor: Colors.red.shade900,
        icon: Icons.cancel,
      );
    }
  }

  Future<void> updateContact() async {
    final authProvider = Provider.of<LoginProvider>(context, listen: false);
    final token = authProvider.token;

    final phones = _phoneControllers
        .map((c) => c.text.trim())
        .where((p) => p.isNotEmpty)
        .toList();

    final emails = _emailControllers
        .map((c) => c.text.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final body = {
      "phones": phones,
      "emails": emails,
    };

    final uri = Uri.parse(
        '${ApiEndpoints.baseUrl}${ApiEndpoints.smallApiV1}${ApiEndpoints.profile}${ApiEndpoints.contact}${ApiEndpoints.update}');
    final response = await http.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': '$token',
      },
      body: jsonEncode(body),
    );

    if (response.statusCode == 200) {
      showCustomSnackbar(
        context,
        title: 'Success',
        subtitle: 'Contact updated successfully.',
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
        subtitle: 'Failed to update contact info!',
        bgColor: Colors.red.shade900,
        icon: Icons.cancel,
      );
    }
  }

  Widget buildDynamicSection(
    String label,
    List<TextEditingController> controllers, {
    VoidCallback? onAdd,
    VoidCallback Function(int)? onRemove,
    required TextInputType inputType,
    required IconData icon,
    bool allowAdd = true,
    bool allowRemove = true,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              label.toLowerCase() == 'phone' ? Icons.phone : Icons.email,
              size: 20.sp,
              color: label.toLowerCase() == 'phone'
                  ? Colors.green.shade900
                  : Colors.red,
            ),
            SizedBox(width: 6.w),
            Text(
              label,
              style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        ...controllers.asMap().entries.map((entry) {
          final index = entry.key;
          final controller = entry.value;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 8.h),
                  child: TextFormField(
                    controller: controller,
                    enabled: _isEditing,
                    keyboardType: inputType,
                    inputFormatters: label == 'Phone'
                        ? [FilteringTextInputFormatter.digitsOnly]
                        : null,
                    style: TextStyle(fontSize: 12.sp),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return '$label cannot be empty';
                      }
                      if (label == 'Email' &&
                          !RegExp(r"^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$")
                              .hasMatch(val.trim())) {
                        return 'Enter a valid email address';
                      }
                      return null;
                    },
                    decoration: InputDecoration(
                      labelText: '$label ${index + 1}',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
              ),
              if (controllers.length > 1 && allowRemove)
                Padding(
                  padding: EdgeInsets.only(left: 8.w, top: 12.h),
                  child: IconButton(
                    icon: Icon(
                      Icons.remove_circle,
                      color: Colors.red.shade900,
                      size: 20.w,
                    ),
                    onPressed: onRemove!(index),
                  ),
                ),
            ],
          );
        }).toList(),
        if (allowAdd)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: onAdd,
              icon: Icon(
                icon,
                color: Colors.white,
                size: 16.w,
              ),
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
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(titleText: 'Contact'),
      resizeToAvoidBottomInset: true,
      backgroundColor: Colors.white,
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
                        Card(
                          color: Colors.white,
                          surfaceTintColor:
                              const Color.fromRGBO(242, 242, 242, 1.0),
                          elevation: 0.2,
                          child: Padding(
                            padding: EdgeInsets.all(8.0.w),
                            child: buildDynamicSection(
                              'Phone',
                              _phoneControllers,
                              onAdd: _isEditing
                                  ? () => setState(() => _phoneControllers
                                      .add(TextEditingController()))
                                  : null,
                              onRemove: _isEditing
                                  ? (index) => () => setState(
                                      () => _phoneControllers.removeAt(index))
                                  : null,
                              inputType: TextInputType.phone,
                              icon: Icons.add_ic_call_rounded,
                              allowAdd: _isEditing,
                              allowRemove: _isEditing,
                            ),
                          ),
                        ),
                        SizedBox(height: 20.h),
                        Card(
                          color: Colors.white,
                          surfaceTintColor:
                              const Color.fromRGBO(242, 242, 242, 1.0),
                          elevation: 0.2,
                          child: Padding(
                            padding: EdgeInsets.all(8.0.w),
                            child: buildDynamicSection(
                              'Email',
                              _emailControllers,
                              inputType: TextInputType.emailAddress,
                              icon: Icons.mark_email_unread,
                              allowAdd: false,
                              allowRemove: false,
                            ),
                          ),
                        ),
                        SizedBox(height: 20.h),
                        if (_isEditing)
                          ElevatedButton(
                            onPressed: () {
                              if (_formKey.currentState!.validate()) {
                                updateContact();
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
                    child: Center(
                      child: IconButton(
                        icon: Icon(
                          _isEditing ? Icons.close : Icons.edit,
                          color: Colors.white,
                          size: 16.w,
                        ),
                        onPressed: () {
                          setState(() {
                            _isEditing = !_isEditing;
                          });
                        },
                      ),
                    ),
                  ),
                )
              ],
            ),
    );
  }
}
