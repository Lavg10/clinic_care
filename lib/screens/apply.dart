import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:clinic_care/provider/apply_leave.dart';
import 'package:clinic_care/provider/login_provider.dart';
import 'package:clinic_care/screens/dashboard.dart';
import 'package:clinic_care/widgets/appbar.dart';
import 'package:clinic_care/widgets/snackbar.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';

class ApplyLeave extends StatefulWidget {
  final String employeeID;
  const ApplyLeave({super.key, required this.employeeID});

  @override
  ApplyLeaveState createState() => ApplyLeaveState();
}

class ApplyLeaveState extends State<ApplyLeave> {
  late int _employeeID;
  DateTime? _startDate;
  DateTime? _endDate;
  String _selectedReason = 'Casual';
  String _selectedLeaveType = 'Full Day';
  bool _isLoading = false;
  bool isApplySuccessful = true;
  bool get getIsApplySuccessful => isApplySuccessful;
  final TextEditingController _reasonController = TextEditingController();
  set setIsApplySuccessful(bool value) {
    isApplySuccessful = value;
  }

  late DateTime _selectedStartDate;
  late DateTime _selectedEndDate;
  late String _selectedReasonText;
  DateTime _requestDate = DateTime.now();

  String _totalLeaveDays = '';
  String _leaveTypeDay = '';
  String _leaveTypeId = '';

  File? _selectedImage;
  final ImagePicker _picker = ImagePicker();

  static const int maxFileSizeBytes = 1 * 1024 * 1024;

  bool _isFileSizeValid(File file) {
    final fileSizeBytes = file.lengthSync();
    return fileSizeBytes <= maxFileSizeBytes;
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  void _selectStartDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _startDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 300)),
    );
    if (picked != null) {
      setState(() {
        _startDate = picked;
        _endDate = null;
      });
    }
  }

  void _selectEndDate(BuildContext context) async {
    try {
      final DateTime? picked = await showDatePicker(
        context: context,
        initialDate: _startDate!,
        firstDate: _startDate!,
        lastDate: DateTime.now().add(const Duration(days: 300)),
      );
      if (picked != null) {
        setState(() {
          _endDate = picked;
        });
      }
    } catch (e) {
      showCustomSnackbar(
        context,
        title: 'Empty Field',
        subtitle: 'Choose start date first.',
        bgColor: Colors.red.shade900,
        icon: Icons.warning_amber_rounded,
      );
    }
  }

  Future<void> _pickImage() async {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Gallery'),
                onTap: () async {
                  Navigator.pop(context);
                  final XFile? image = await _picker.pickImage(
                    source: ImageSource.gallery,
                    maxWidth: 1920,
                    maxHeight: 1080,
                    imageQuality: 85,
                  );
                  if (image != null) {
                    final File imageFile = File(image.path);
                    if (_isFileSizeValid(imageFile)) {
                      setState(() {
                        _selectedImage = imageFile;
                      });
                    } else {
                      showCustomSnackbar(
                        context,
                        title: 'Oops',
                        subtitle: 'Image exceeds 1MB limit.',
                        bgColor: Colors.red.shade900,
                        icon: Icons.warning_amber_rounded,
                      );
                    }
                  }
                },
              ),
              if (!Platform.isIOS)
                ListTile(
                  leading: const Icon(Icons.camera_alt),
                  title: const Text('Camera'),
                  onTap: () async {
                    Navigator.pop(context);
                    final XFile? image = await _picker.pickImage(
                      source: ImageSource.camera,
                      maxWidth: 1920,
                      maxHeight: 1080,
                      imageQuality: 85,
                    );
                    if (image != null) {
                      final File imageFile = File(image.path);
                      if (_isFileSizeValid(imageFile)) {
                        setState(() {
                          _selectedImage = imageFile;
                        });
                      } else {
                        showCustomSnackbar(
                          context,
                          title: 'Oops',
                          subtitle: 'Image exceeds 1MB limit.',
                          bgColor: Colors.red.shade900,
                          icon: Icons.warning_amber_rounded,
                        );
                      }
                    }
                  },
                ),
              if (_selectedImage != null)
                ListTile(
                  leading: const Icon(Icons.delete, color: Colors.red),
                  title: const Text('Remove Image'),
                  onTap: () {
                    Navigator.pop(context);
                    setState(() {
                      _selectedImage = null;
                    });
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  void _showImageViewer(File imageFile) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) => GestureDetector(
        onTap: () => Navigator.of(context).pop(),
        child: Container(
          color: Colors.black,
          alignment: Alignment.center,
          child: InteractiveViewer(
            child: Image.file(
              imageFile,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) {
                return Icon(Icons.broken_image,
                    color: Colors.white, size: 60.sp);
              },
            ),
          ),
        ),
      ),
    );
  }

  final List<String> _reasons = [
    'Casual',
    'Sick',
    'Maternity',
    'Unpaid',
  ];

  final List<String> _leaveTypes = ['Full Day', 'Half Day'];

  String formatDays(dynamic dayValue) {
    if (dayValue == null) return 'N/A';
    final dayDouble = double.tryParse(dayValue.toString());
    if (dayDouble == null) return 'N/A';
    if (dayDouble == 0.5) {
      return 'Half Day Application';
    } else if (dayDouble == 1) {
      return 'Full Day Application';
    } else {
      final isWhole = dayDouble == dayDouble.floorToDouble();
      final formatted =
          isWhole ? dayDouble.toInt().toString() : dayDouble.toString();
      return '$formatted Days Application';
    }
  }

  String formatDate(String? dateStr) {
    if (dateStr == null) return 'N/A';
    try {
      final date = DateTime.parse(dateStr);
      return DateFormat('EEE, d MMMM').format(date);
    } catch (e) {
      return 'Invalid Date';
    }
  }

  @override
  Widget build(BuildContext context) {
    final int daysSelected = (_startDate != null && _endDate != null)
        ? _endDate!.difference(_startDate!).inDays + 1
        : 0;
    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: CustomAppBar(
        titleText: "Leave Form",
        showLeadingIcon: true,
        onLeadingIconPressed: () {
          Navigator.pop(context);
        },
      ),
      backgroundColor: const Color(0xFFF7F7FB),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 24.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _buildSection(
              title: 'Leave Period',
              child: Column(
                children: [
                  _buildDateRow(
                    label: 'Start Date',
                    value: _startDate != null
                        ? DateFormat('yyyy-MM-dd').format(_startDate!)
                        : 'Select date',
                    icon: Icons.calendar_today_rounded,
                    iconColor: Colors.green.shade700,
                    onTap: () => _selectStartDate(context),
                    isPlaceholder: _startDate == null,
                  ),
                  SizedBox(height: 10.h),
                  _buildDateRow(
                    label: 'End Date',
                    value: _endDate != null
                        ? DateFormat('yyyy-MM-dd').format(_endDate!)
                        : 'Select date',
                    icon: Icons.event_rounded,
                    iconColor: Colors.red.shade700,
                    onTap: () => _selectEndDate(context),
                    isPlaceholder: _endDate == null,
                  ),
                ],
              ),
            ),
            SizedBox(height: 14.h),
            _buildSection(
              title: 'Leave Details',
              child: Column(
                children: [
                  _buildInfoRow('Total Days', daysSelected > 0 ? '$daysSelected day${daysSelected == 1 ? '' : 's'}' : '-'),
                  SizedBox(height: 12.h),
                  _buildDropdownRow(
                    label: 'Leave Type',
                    value: _selectedReason,
                    items: _reasons,
                    onChanged: (newValue) {
                      setState(() {
                        _selectedReason = newValue!;
                      });
                    },
                  ),
                  if (daysSelected == 1) ...[
                    SizedBox(height: 12.h),
                    _buildDropdownRow(
                      label: 'Day Type',
                      value: _selectedLeaveType,
                      items: _leaveTypes,
                      onChanged: (newValue) {
                        setState(() {
                          _selectedLeaveType = newValue!;
                        });
                      },
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(height: 14.h),
            _buildSection(
              title: 'Reason',
              child: TextField(
                controller: _reasonController,
                maxLines: 4,
                keyboardType: TextInputType.multiline,
                decoration: InputDecoration(
                  hintText: 'Write your reason here',
                  hintStyle: TextStyle(fontSize: 13.sp, color: Colors.grey.shade500),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                  contentPadding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10.r),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10.r),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10.r),
                    borderSide: const BorderSide(color: Color.fromRGBO(155, 102, 252, 1.0)),
                  ),
                ),
              ),
            ),
            SizedBox(height: 14.h),
            _buildSection(
              title: 'Attachment',
              subtitle: 'Required, max 1MB',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _selectedImage != null ? 'Image selected' : 'No image selected',
                          style: TextStyle(
                            fontSize: 13.sp,
                            color: _selectedImage != null ? Colors.green.shade700 : Colors.grey.shade600,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: _pickImage,
                        icon: Icon(
                          _selectedImage != null ? Icons.edit_outlined : Icons.attach_file_rounded,
                          size: 18.w,
                        ),
                        label: Text(_selectedImage != null ? 'Change' : 'Attach'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color.fromRGBO(155, 102, 252, 1.0),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.r)),
                          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 10.h),
                  if (_selectedImage != null) ...[
                    GestureDetector(
                      onTap: () => _showImageViewer(_selectedImage!),
                      child: Container(
                        width: double.infinity,
                        height: 180.h,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10.r),
                          border: Border.all(color: Colors.grey.shade300),
                          color: Colors.grey.shade50,
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10.r),
                          child: Image.file(
                            _selectedImage!,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: 8.h),
                    Row(
                      children: [
                        Icon(Icons.check_circle, color: Colors.green.shade700, size: 16.w),
                        SizedBox(width: 6.w),
                        Expanded(
                          child: Text(
                            'Size: ${_formatFileSize(_selectedImage!.lengthSync())}',
                            style: TextStyle(fontSize: 12.sp, color: Colors.grey.shade700),
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _selectedImage = null;
                            });
                          },
                          child: Text('Remove', style: TextStyle(color: Colors.red.shade700, fontSize: 12.sp)),
                        ),
                      ],
                    ),
                  ] else
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.symmetric(vertical: 22.h),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10.r),
                        border: Border.all(color: Colors.grey.shade300),
                        color: Colors.grey.shade50,
                      ),
                      child: Column(
                        children: [
                          Icon(Icons.cloud_upload_outlined, size: 28.w, color: Colors.grey.shade500),
                          SizedBox(height: 6.h),
                          Text(
                            'Attach supporting image',
                            style: TextStyle(fontSize: 12.sp, color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(height: 20.h),
            SizedBox(
              width: double.infinity,
              height: 48.h,
              child: ElevatedButton(
                onPressed: _isLoading
                    ? null
                    : () async {
                        setState(() {
                          _isLoading = true;
                        });

                        if (_startDate == null || _endDate == null) {
                          showCustomSnackbar(context,
                              title: 'Empty Field',
                              subtitle: 'Date cannot be empty.',
                              bgColor: Colors.red.shade900,
                              icon: Icons.warning_amber_rounded);
                          setState(() {
                            _isLoading = false;
                          });
                          return;
                        }

                        if (_reasonController.text.trim().isEmpty) {
                          showCustomSnackbar(context,
                              title: 'Empty Field',
                              subtitle: 'Reason cannot be empty.',
                              bgColor: Colors.red.shade900,
                              icon: Icons.warning_amber_rounded);
                          setState(() {
                            _isLoading = false;
                          });
                          return;
                        }

                        if (_selectedImage == null) {
                          showCustomSnackbar(context,
                              title: 'Empty Field',
                              subtitle: 'Attachment cannot be empty.',
                              bgColor: Colors.red.shade900,
                              icon: Icons.attachment_outlined);
                          setState(() {
                            _isLoading = false;
                          });
                          return;
                        }

                        final authProvider =
                            Provider.of<LoginProvider>(context, listen: false);
                        final userData = authProvider.userData;
                        debugPrint('userData is $userData');

                        if (userData != null && userData['Employee'] != null) {
                          _employeeID = userData['Employee']['employee_id'] ?? '';
                          debugPrint('Employee ID: $_employeeID');
                        } else {
                          setState(() {
                            _isLoading = false;
                          });
                          debugPrint('Error: Unable to access employee_id');
                          showCustomSnackbar(context,
                              title: 'Error',
                              subtitle: 'Server Error 500',
                              bgColor: Colors.red.shade900,
                              icon: Icons.cancel_rounded);
                          return;
                        }

                        _selectedStartDate = _startDate!;
                        _selectedEndDate = _endDate!;
                        _requestDate = DateTime.now();
                        _leaveTypeDay = _selectedLeaveType;

                        if (_selectedLeaveType == "Half Day") {
                          _totalLeaveDays = "0.5";
                        } else {
                          _totalLeaveDays = daysSelected.toString();
                        }

                        _selectedReasonText = _selectedReason;
                        if (_selectedReasonText == 'Casual') {
                          _leaveTypeId = '1';
                        } else if (_selectedReasonText == 'Sick') {
                          _leaveTypeId = '2';
                        } else if (_selectedReasonText == 'Maternity') {
                          _leaveTypeId = '3';
                        } else if (_selectedReasonText == 'Unpaid') {
                          _leaveTypeId = '4';
                        }

                        debugPrint("THE LEAVE TYPE IN THE ELEVATED BUTTON $_leaveTypeDay");

                        ApplyLeaveService service = ApplyLeaveService(
                          startDate: DateFormat('yyyy-MM-dd').format(_selectedStartDate),
                          endDate: DateFormat('yyyy-MM-dd').format(_selectedEndDate),
                          reason: _reasonController.text,
                          employeeID: _employeeID,
                          requestDate: DateFormat('yyyy-MM-dd').format(_requestDate),
                          totalLeaveDays: _totalLeaveDays,
                          leaveTypeId: _leaveTypeId,
                          leaveTypeDay: _leaveTypeDay,
                          attachmentFile: _selectedImage!,
                        );

                        String applyResponse = await service.leaveApply(context);
                        debugPrint('Apply Response: $applyResponse');

                        setState(() {
                          _isLoading = false;
                        });

                        if (applyResponse == "1") {
                          showCustomSnackbar(context,
                              title: 'Success',
                              subtitle: 'Application sent successfully.',
                              bgColor: Colors.green.shade900,
                              icon: Icons.check_circle);
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(builder: (context) => const Dashboard()),
                          );
                        } else {
                          showCustomSnackbar(context,
                              title: 'Error',
                              subtitle: 'Try again later!',
                              bgColor: Colors.red.shade900,
                              icon: Icons.cancel_rounded);
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color.fromRGBO(155, 102, 252, 1.0),
                  disabledBackgroundColor: const Color.fromRGBO(155, 102, 252, 0.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  elevation: 0,
                ),
                child: _isLoading
                    ? SizedBox(
                        width: 22.w,
                        height: 22.w,
                        child: const CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                      )
                    : Text(
                        'Submit Leave Application',
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection({required String title, required Widget child, String? subtitle}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1F2937),
                  ),
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 11.sp, color: Colors.grey.shade600),
                ),
            ],
          ),
          SizedBox(height: 12.h),
          child,
        ],
      ),
    );
  }

  Widget _buildDateRow({
    required String label,
    required String value,
    required IconData icon,
    required Color iconColor,
    required VoidCallback onTap,
    required bool isPlaceholder,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10.r),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(10.r),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18.sp, color: iconColor),
            SizedBox(width: 10.w),
            Expanded(
              child: Text(
                label,
                style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w600, color: const Color(0xFF374151)),
              ),
            ),
            Text(
              value,
              style: TextStyle(
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
                color: isPlaceholder ? Colors.grey.shade500 : const Color(0xFF111827),
              ),
            ),
            SizedBox(width: 4.w),
            Icon(Icons.chevron_right_rounded, size: 18.sp, color: Colors.grey.shade400),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w600, color: const Color(0xFF374151))),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
          decoration: BoxDecoration(
            color: const Color.fromRGBO(155, 102, 252, 0.08),
            borderRadius: BorderRadius.circular(8.r),
          ),
          child: Text(
            value,
            style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w700, color: const Color.fromRGBO(155, 102, 252, 1.0)),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdownRow({
    required String label,
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w600, color: const Color(0xFF374151)),
          ),
        ),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 10.w),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(10.r),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              dropdownColor: Colors.white,
              borderRadius: BorderRadius.circular(10.r),
              icon: const Icon(Icons.keyboard_arrow_down_rounded),
              style: TextStyle(fontSize: 13.sp, color: const Color(0xFF111827), fontWeight: FontWeight.w500),
              onChanged: onChanged,
              items: items.map<DropdownMenuItem<String>>((String item) {
                return DropdownMenuItem<String>(
                  value: item,
                  child: Text(item),
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }
}
