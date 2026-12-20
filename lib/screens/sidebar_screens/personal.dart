import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';
import 'package:clinic_care/provider/login_provider.dart';
import 'package:clinic_care/screens/dashboard.dart';
import 'package:clinic_care/services/constants.dart';
import 'package:clinic_care/widgets/appbar.dart';
import 'package:clinic_care/widgets/progress_circle.dart';
import 'package:clinic_care/widgets/snackbar.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'package:nepali_date_picker/nepali_date_picker.dart';

class ProfilePage extends StatefulWidget {
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _formKey = GlobalKey<FormState>();

  // Controllers
  final _nameController = TextEditingController();
  final _fatherNameController = TextEditingController();
  final _motherNameController = TextEditingController();
  final _grandFatherNameController = TextEditingController();

  String? _selectedGender;
  String? _selectedMaritalStatus;
  String? _imageUrl;
  File? _pickedImage;
  bool _loading = true;
  bool _submitting = false;
  bool _isEditing = false;

  // Nepali date variable
  NepaliDateTime? _selectedNepaliDate;

  final _genders = ['Male', 'Female', 'Others'];
  final _maritalStatuses = ['Single', 'Married', 'Unmarried'];

  String? _normalizeDropdownValue(String? value, List<String> options) {
    if (value == null) return null;
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    for (final option in options) {
      if (option.toLowerCase() == trimmed.toLowerCase()) return option;
    }
    if (options == _maritalStatuses && trimmed.toLowerCase() == 'unmarried') {
      return 'Unmarried';
    }
    if (options == _genders && trimmed.toLowerCase() == 'other') {
      return 'Others';
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    fetchProfile();
  }

  Future<void> fetchProfile() async {
    final authProvider = Provider.of<LoginProvider>(context, listen: false);
    final token = authProvider.token;

    final response = await http.get(
      Uri.parse(
          '${ApiEndpoints.baseUrl}${ApiEndpoints.smallApiV1}${ApiEndpoints.profile}${ApiEndpoints.personal}${ApiEndpoints.show}'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': '$token',
      },
    );

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final emp = data['employee'];

      setState(() {
        _nameController.text = emp['name'] ?? '';
        _selectedGender = _normalizeDropdownValue(emp['gender']?.toString(), _genders);
        _selectedMaritalStatus = _normalizeDropdownValue(
            emp['marital_status']?.toString(), _maritalStatuses);
        _fatherNameController.text = emp['father_name'] ?? '';
        _motherNameController.text = emp['mother_name'] ?? '';
        _grandFatherNameController.text = emp['grand_father_name'] ?? '';
        _imageUrl = emp['profile_image_url'];

        // Parse existing Nepali date if available
        String existingDate = emp['dob_np'] ?? '';
        if (existingDate.isNotEmpty) {
          _parseNepaliDate(existingDate);
        }

        _loading = false;
      });
    } else {
      setState(() => _loading = false);
      showCustomSnackbar(context,
          title: 'Error',
          subtitle: '500 Server Error!',
          bgColor: Colors.red.shade900,
          icon: Icons.cancel_rounded);
    }
  }

  void _parseNepaliDate(String dateString) {
    try {
      // Assuming format like "2080-05-15" or "2080/05/15"
      List<String> parts = dateString.split(RegExp(r'[-/]'));
      if (parts.length == 3) {
        int year = int.parse(parts[0]);
        int month = int.parse(parts[1]);
        int day = int.parse(parts[2]);
        _selectedNepaliDate = NepaliDateTime(year, month, day);
      }
    } catch (e) {
      print('Error parsing Nepali date: $e');
      _selectedNepaliDate = null;
    }
  }

  String _formatNepaliDate() {
    if (_selectedNepaliDate != null) {
      return '${_selectedNepaliDate!.year}-${_selectedNepaliDate!.month.toString().padLeft(2, '0')}-${_selectedNepaliDate!.day.toString().padLeft(2, '0')}';
    }
    return '';
  }

  String _getDisplayDate() {
    if (_selectedNepaliDate != null) {
      return NepaliDateFormat('yyyy-MM-dd').format(_selectedNepaliDate!);
    }
    return '';
  }

  Future<void> _selectNepaliDate() async {
    if (!_isEditing) return;

    final selectedDate = await showMaterialDatePicker(
      context: context,
      initialDate: _selectedNepaliDate ?? NepaliDateTime.now(),
      firstDate: NepaliDateTime(1970, 1, 1),
      lastDate: NepaliDateTime(2100, 12, 30),
      initialDatePickerMode: DatePickerMode.day,
    );

    if (selectedDate != null) {
      setState(() {
        _selectedNepaliDate = selectedDate;
      });
    }
  }

  Future<void> updateProfile() async {
    setState(() => _submitting = true);

    final authProvider = Provider.of<LoginProvider>(context, listen: false);
    final token = authProvider.token;

    final uri = Uri.parse(
        '${ApiEndpoints.baseUrl}${ApiEndpoints.smallApiV1}${ApiEndpoints.profile}${ApiEndpoints.personal}${ApiEndpoints.update}');

    var request = http.MultipartRequest('POST', uri);
    request.headers['Authorization'] = '$token';

    request.fields['name'] = _nameController.text;
    request.fields['dob_en'] = '';
    request.fields['dob_np'] = _formatNepaliDate();
    request.fields['gender'] = _selectedGender ?? '';
    request.fields['marital_status'] = _selectedMaritalStatus ?? '';
    request.fields['father_name'] = _fatherNameController.text;
    request.fields['mother_name'] = _motherNameController.text;
    request.fields['grand_father_name'] = _grandFatherNameController.text;

    if (_pickedImage != null) {
      request.files.add(await http.MultipartFile.fromPath(
        'profile_image',
        _pickedImage!.path,
      ));
    }

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (mounted) {
      setState(() => _submitting = false);
    }

    if (response.statusCode == 200) {
      showCustomSnackbar(context,
          title: 'Success',
          subtitle: 'Profile updated successfully.',
          bgColor: Colors.green.shade900,
          icon: Icons.check_circle);
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => const Dashboard()));
    } else {
      print(response.body);
      print(response.statusCode);
      showCustomSnackbar(context,
          title: 'Error',
          subtitle: 'Try again later!',
          bgColor: Colors.red.shade900,
          icon: Icons.cancel_rounded);
    }
  }

  Future<void> pickImage() async {
    if (!_isEditing) return;

    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() {
        _pickedImage = File(picked.path);
      });
    }
  }

  String? nameValidator(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName cannot be empty';
    }
    if (RegExp(r'[0-9]').hasMatch(value)) {
      return '$fieldName cannot contain numbers';
    }
    return null;
  }

  Widget buildTextField(String label, TextEditingController controller,
      {bool enabled = true, bool requiredValidation = true}) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8.h),
      child: TextFormField(
        controller: controller,
        enabled: enabled && _isEditing,
        style: TextStyle(fontSize: 12.sp),
        validator:
            requiredValidation ? (val) => nameValidator(val, label) : null,
        decoration: InputDecoration(
          labelText: label,
          filled: !enabled,
          fillColor: enabled ? null : Colors.grey[200],
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  Widget buildNepaliDateField() {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8.h),
      child: GestureDetector(
        onTap: _isEditing ? _selectNepaliDate : null,
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: 'DOB (NP)',
            filled: !_isEditing,
            fillColor: !_isEditing ? Colors.white : null,
            enabledBorder: OutlineInputBorder(
              borderSide: BorderSide(
                color:
                    !_isEditing ? Colors.grey.shade300 : Colors.grey.shade700,
              ),
            ),
            border: OutlineInputBorder(), // Default fallback
            suffixIcon: Icon(
              Icons.calendar_month_rounded,
              color: _isEditing ? ApiEndpoints.nccsColor : Colors.grey,
              size: 20.w,
            ),
          ),
          child: Text(
            _selectedNepaliDate != null ? _getDisplayDate() : '',
            style: TextStyle(
              fontSize: 12.sp,
              color: _selectedNepaliDate != null
                  ? (_isEditing ? Colors.black : Colors.grey)
                  : Colors.grey.shade50,
            ),
          ),
        ),
      ),
    );
  }

  Widget buildDropdown<T>(
    String label,
    List<T> items,
    T? selectedValue,
    void Function(T?)? onChanged,
  ) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8.h),
      child: DropdownButtonFormField<T>(
        value: selectedValue,
        dropdownColor: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(8.r),
        decoration: InputDecoration(
          labelText: label,
          filled: !_isEditing,
          fillColor: !_isEditing ? Colors.white : null,
          enabledBorder: OutlineInputBorder(
            borderSide: BorderSide(
              color: !_isEditing ? Colors.grey.shade300 : Colors.grey.shade700,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderSide: BorderSide(
              color: !_isEditing ? Colors.grey.shade300 : Colors.grey.shade700,
              width: 2, // Optional: thicker border on focus
            ),
          ),
          border: const OutlineInputBorder(), // default fallback
        ),
        items: items.map((item) {
          return DropdownMenuItem<T>(
            value: item,
            child: Text(item.toString(), style: TextStyle(fontSize: 12.sp)),
          );
        }).toList(),
        onChanged: _isEditing ? onChanged : null,
        validator: (val) => val == null ? '$label is required' : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(
        titleText: 'Personal',
      ),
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
                        GestureDetector(
                          onTap: pickImage,
                          child: Container(
                            width: 88.r,
                            height: 88.r,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: _isEditing
                                    ? ApiEndpoints.nccsColor
                                    : Colors.grey.shade300,
                                width: 3.0,
                              ),
                            ),
                            child: CircleAvatar(
                              radius: 40.r,
                              backgroundColor: Colors.white,
                              child: ClipOval(
                                child: _pickedImage != null
                                    ? Image.file(
                                        _pickedImage!,
                                        fit: BoxFit.contain,
                                        width: 80.r,
                                        height: 80.r,
                                      )
                                    : ColorFiltered(
                                        colorFilter: ColorFilter.mode(
                                          _isEditing
                                              ? Colors.transparent
                                              : Colors.grey.withAlpha(255),
                                          BlendMode.saturation,
                                        ),
                                        child: Image.network(
                                          _imageUrl ?? '',
                                          fit: BoxFit.contain,
                                          width: 80.r,
                                          height: 80.r,
                                          errorBuilder: (_, __, ___) =>
                                              Image.asset(
                                            'assets/nccs_purple.png',
                                            fit: BoxFit.fill,
                                            width: 80.r,
                                            height: 80.r,
                                          ),
                                        ),
                                      ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: 20.h),
                        buildTextField("Name", _nameController),
                        buildNepaliDateField(),
                        buildDropdown("Gender", _genders, _selectedGender,
                            (val) => setState(() => _selectedGender = val)),
                        buildDropdown(
                            "Marital Status",
                            _maritalStatuses,
                            _selectedMaritalStatus,
                            (val) =>
                                setState(() => _selectedMaritalStatus = val)),
                        buildTextField("Father's Name", _fatherNameController),
                        buildTextField("Mother's Name", _motherNameController),
                        buildTextField(
                            "Grandfather's Name", _grandFatherNameController),
                        SizedBox(height: 20.h),
                        if (_isEditing)
                          _submitting
                              ? const ProgressCircle()
                              : ElevatedButton(
                                  onPressed: () {
                                    if (_formKey.currentState!.validate()) {
                                      updateProfile();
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
                      padding: EdgeInsets.all(0.2.w),
                      child: Center(
                        child: IconButton(
                           icon: Icon(
                             _isEditing ? Icons.close_rounded : Icons.edit,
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
                    )),
              ],
            ),
    );
  }
}
