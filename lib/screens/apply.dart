import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:clinic_care/provider/apply_leave.dart';
import 'package:clinic_care/provider/login_provider.dart';
import 'package:clinic_care/screens/dashboard.dart';
import 'package:clinic_care/services/constants.dart';
import 'package:clinic_care/widgets/appbar.dart';
import 'package:clinic_care/widgets/progress_circle.dart';
import 'package:clinic_care/widgets/snackbar.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';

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
  //change this
  bool isApplySuccessful = true;
  // Getter method to access isApplySuccessful
  bool get getIsApplySuccessful => isApplySuccessful;
  final TextEditingController _reasonController = TextEditingController();
  // Setter method to update isApplySuccessful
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

  // Image attachment variables
  File? _selectedImage;
  final ImagePicker _picker = ImagePicker();

  // Maximum file size in bytes (5MB = 5 * 1024 * 1024 bytes)
  static const int maxFileSizeBytes = 1 * 1024 * 1024;

  // Method to check file size
  bool _isFileSizeValid(File file) {
    final fileSizeBytes = file.lengthSync();
    return fileSizeBytes <= maxFileSizeBytes;
  }

  // Method to format file size for display
  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  //todo blank select date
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
        _endDate = null; // Clear end date when start date changes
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

  // Method to pick image from gallery or camera with size validation
  Future<void> _pickImage() async {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Gallery Option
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
                      final fileSize = _formatFileSize(imageFile.lengthSync());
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

              ///Todo: fix camera on ios add permission on plist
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
                        final fileSize =
                            _formatFileSize(imageFile.lengthSync());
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

              // Remove Image Option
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
      return DateFormat('EEE, d MMMM').format(date); // Example: Wed, 13 March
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
      backgroundColor: Colors.white,
      body: Padding(
        padding: EdgeInsets.all(20.0.w),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Card(
                color: Colors.white,
                surfaceTintColor: const Color.fromRGBO(242, 242, 242, 1.0),
                elevation: 0.2,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Padding(
                      padding: EdgeInsets.all(8.0.w),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            "Start Date :",
                            style: TextStyle(
                                fontSize: 14.sp, fontWeight: FontWeight.bold),
                          ),
                          InkWell(
                            onTap: () => _selectStartDate(context),
                            child: Padding(
                              padding: EdgeInsets.all(8.0.w),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.calendar_month,
                                    color: Colors.green.shade900,
                                    size: 18.w,
                                  ),
                                  SizedBox(width: 8.w),
                                  Text(
                                    _startDate != null
                                        ? DateFormat('yyyy-MM-dd')
                                            .format(_startDate!)
                                        : 'YYYY-MM-DD',
                                    style: TextStyle(
                                      fontSize: 14.sp,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.all(8.0.w),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            "End Date :",
                            style: TextStyle(
                                fontSize: 14.sp, fontWeight: FontWeight.bold),
                          ),
                          InkWell(
                            onTap: () => _selectEndDate(context),
                            child: Padding(
                              padding: EdgeInsets.all(8.0.w),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.calendar_month,
                                    color: Colors.red.shade900,
                                    size: 18.w,
                                  ),
                                  SizedBox(width: 8.w),
                                  Text(
                                    _endDate != null
                                        ? DateFormat('yyyy-MM-dd')
                                            .format(_endDate!)
                                        : 'YYYY-MM-DD',
                                    style: TextStyle(
                                      fontSize: 14.sp,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 20.h),
              Card(
                color: Colors.white,
                surfaceTintColor: const Color.fromRGBO(242, 242, 242, 1.0),
                elevation: 0.2,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(8.0.w, 18.0.h, 8.0.w, 18.0.h),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Days: ',
                        style: TextStyle(
                            fontSize: 14.sp, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        '$daysSelected',
                        style: TextStyle(
                            fontSize: 14.sp,
                            color: Colors.grey.shade700,
                            fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 20.h),
              Card(
                color: Colors.white,
                surfaceTintColor: const Color.fromRGBO(242, 242, 242, 1.0),
                elevation: 0.2,
                child: Padding(
                  padding: EdgeInsets.all(8.0.w),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Type :',
                          style: TextStyle(
                              fontSize: 14.sp, fontWeight: FontWeight.bold),
                        ),
                      ),
                      DropdownButton<String>(
                        value: _selectedReason,
                        dropdownColor: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(8.r),
                        onChanged: (newValue) {
                          setState(() {
                            _selectedReason = newValue!;
                          });
                        },
                        items: _reasons
                            .map<DropdownMenuItem<String>>((String value) {
                          return DropdownMenuItem<String>(
                            value: value,
                            child: Text(
                              value,
                              style: TextStyle(fontSize: 14.sp),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
              // if (_startDate.isAtSameMomentAs(_endDate))
              if (daysSelected == 1)
                Column(
                  children: [
                    SizedBox(height: 20.h),
                    Card(
                      color: Colors.white,
                      surfaceTintColor:
                          const Color.fromRGBO(242, 242, 242, 1.0),
                      elevation: 0.2,
                      child: Padding(
                        padding: EdgeInsets.all(8.0.w),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Day Type:',
                                style: TextStyle(
                                    fontSize: 14.sp,
                                    fontWeight: FontWeight.bold),
                              ),
                            ),
                            DropdownButton<String>(
                              value: _selectedLeaveType,
                              dropdownColor: Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(8.r),
                              onChanged: (newValue) {
                                setState(() {
                                  _selectedLeaveType = newValue!;
                                });
                              },
                              items: _leaveTypes.map<DropdownMenuItem<String>>(
                                  (String value) {
                                return DropdownMenuItem<String>(
                                  value: value,
                                  child: Text(
                                    value,
                                    style: TextStyle(fontSize: 14.sp),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              SizedBox(height: 20.h),
              // Reason TextField
              Padding(
                padding: EdgeInsets.all(4.0.w),
                child: TextField(
                  controller: _reasonController,
                  maxLines: null,
                  keyboardType: TextInputType.multiline,
                  decoration: InputDecoration(
                    labelText: "Reason",
                    labelStyle: TextStyle(fontSize: 14.sp),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                  ),
                ),
              ),
              SizedBox(height: 20.h),
              // Image Attachment Section with size limit info and required indicator
              Card(
                color: Colors.white,
                surfaceTintColor: const Color.fromRGBO(242, 242, 242, 1.0),
                elevation: 0.2,
                child: Padding(
                  padding: EdgeInsets.all(12.0.w),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Attachment:',
                                style: TextStyle(
                                    fontSize: 14.sp,
                                    fontWeight: FontWeight.bold),
                              ),
                              Text(
                                'Max size: 1MB',
                                style: TextStyle(
                                    fontSize: 10.sp,
                                    color: Colors.grey.shade600,
                                    fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                          ElevatedButton.icon(
                            onPressed: _pickImage,
                            icon: Icon(
                              _selectedImage != null
                                  ? Icons.edit
                                  : Icons.attach_file,
                              size: 18.w,
                              color: Colors.white,
                            ),
                            label: Text(
                              _selectedImage != null ? 'Edit' : 'Attach',
                              style: TextStyle(
                                  fontSize: 12.sp,
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                                  ApiEndpoints.nccsColor, // Text color
                              shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(6.r), // Border radius
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_selectedImage != null) ...[
                        SizedBox(height: 10.h),
                        GestureDetector(
                          onTap: () => _showImageViewer(_selectedImage!),
                          child: Container(
                            width: double.infinity,
                            height: 200.h,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8.r),
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8.r),
                              child: Image.file(
                                _selectedImage!,
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: 8.h),
                        Row(
                          children: [
                            Icon(
                              Icons.check_circle,
                              color: Colors.green,
                              size: 16.w,
                            ),
                            SizedBox(width: 4.w),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Image attached successfully',
                                    style: TextStyle(
                                      fontSize: 12.sp,
                                      color: Colors.green.shade700,
                                    ),
                                  ),
                                  Text(
                                    'Size: ${_formatFileSize(_selectedImage!.lengthSync())}',
                                    style: TextStyle(
                                      fontSize: 10.sp,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            TextButton.icon(
                              onPressed: () {
                                setState(() {
                                  _selectedImage = null;
                                });
                              },
                              icon: Icon(Icons.delete_forever_outlined,
                                  color: Colors.red, size: 18.w),
                              label: const SizedBox
                                  .shrink(), // hides the text portion
                              style: TextButton.styleFrom(
                                minimumSize: Size(
                                    0, 36.h), // keep a reasonable tap target
                                padding: EdgeInsets.zero,
                              ),
                            )
                          ],
                        ),
                      ] else ...[
                        SizedBox(height: 10.h),
                        Container(
                          width: double.infinity,
                          height: 80.h,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8.r),
                            border: Border.all(
                              color: Colors.grey
                                  .shade600, // Changed to red to indicate required
                              style: BorderStyle.solid,
                            ),
                          ),
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.image_outlined,
                                  size: 24.w,
                                  color: Colors.grey.shade300, // Changed to red
                                ),
                                SizedBox(height: 4.h),
                                Text(
                                  'No image selected',
                                  style: TextStyle(
                                    fontSize: 12.sp,
                                    color:
                                        Colors.grey.shade600, // Changed to red
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              SizedBox(height: 20.h),
              Center(
                child: _isLoading
                    ? const ProgressCircle()
                    : ElevatedButton(
                        // Replace the onPressed logic in your ElevatedButton with this:
                        onPressed: () async {
                          setState(() {
                            _isLoading = true;
                          });

                          // Validate dates
                          if (_startDate == null || _endDate == null) {
                            print('date');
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

                          // Validate reason
                          if (_reasonController.text.trim().isEmpty) {
                            print('reason');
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

                          // Validate attachment - REQUIRED
                          if (_selectedImage == null) {
                            print('attachment');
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

                          final authProvider = Provider.of<LoginProvider>(
                              context,
                              listen: false);
                          final userData = authProvider.userData;
                          debugPrint('userData is $userData');

                          if (userData != null &&
                              userData['Employee'] != null) {
                            _employeeID =
                                userData['Employee']['employee_id'] ?? '';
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

                          debugPrint(
                              "THE LEAVE TYPE IN THE ELEVATED BUTTON $_leaveTypeDay");
                          debugPrint('ApplyLeaveService('
                              'startDate = ${DateFormat('yyyy-MM-dd').format(_selectedStartDate)}, '
                              'endDate = ${DateFormat('yyyy-MM-dd').format(_selectedEndDate)}, '
                              'reason = ${_reasonController.text}, '
                              'employeeID = $_employeeID, '
                              'leaveTypeDay = $_leaveTypeDay, '
                              'requestDate = ${DateFormat('yyyy-MM-dd').format(_requestDate)}, '
                              'totalLeaveDays = $_totalLeaveDays, '
                              'leaveTypeId = $_leaveTypeId, '
                              'attachmentFile = ${_selectedImage!.path}'
                              ')');

                          // Since we've already validated that _selectedImage is not null,
                          // we can safely pass it to the service
                          ApplyLeaveService service = ApplyLeaveService(
                            startDate: DateFormat('yyyy-MM-dd')
                                .format(_selectedStartDate),
                            endDate: DateFormat('yyyy-MM-dd')
                                .format(_selectedEndDate),
                            reason: _reasonController.text,
                            employeeID: _employeeID,
                            requestDate:
                                DateFormat('yyyy-MM-dd').format(_requestDate),
                            totalLeaveDays: _totalLeaveDays,
                            leaveTypeId: _leaveTypeId,
                            leaveTypeDay: _leaveTypeDay,
                            attachmentFile:
                                _selectedImage!, // Now guaranteed to be non-null
                          );

                          String applyResponse =
                              await service.leaveApply(context);
                          debugPrint('Apply Response: $applyResponse');

                          setState(() {
                            _isLoading = false;
                          });

                          if (applyResponse == "1") {
                            debugPrint('SENT');
                            debugPrint(
                                '------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------');
                            showCustomSnackbar(context,
                                title: 'Success',
                                subtitle: 'Application sent successfully.',
                                bgColor: Colors.green.shade900,
                                icon: Icons.check_circle);
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                  builder: (context) => const Dashboard()),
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
                          backgroundColor: Colors.green, // Text color
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(6.r), // Border radius
                          ),
                        ),
                        child: Text(
                          'Apply',
                          style: TextStyle(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.bold,
                              color: Colors.white),
                        ),
                      ),
              ),
              SizedBox(height: 20.h),
              // Center(
              //   child: Card(
              //     color: Colors.blue.shade100,
              //     surfaceTintColor: const Color.fromRGBO(242, 242, 242, 1.0),
              //     elevation: 0.0,
              //     shadowColor: Colors.purple,
              //     child: Padding(
              //       padding: EdgeInsets.all(8.0.w),
              //       child: Text.rich(
              //         TextSpan(
              //           style: TextStyle(fontSize: 14.sp),
              //           children: const [
              //             TextSpan(text: 'You have '),
              //             TextSpan(
              //               text: '10',
              //               style: TextStyle(fontWeight: FontWeight.bold),
              //             ),
              //             TextSpan(text: ' leaves remaining out of '),
              //             TextSpan(
              //               text: '15',
              //               style: TextStyle(fontWeight: FontWeight.bold),
              //             ),
              //             TextSpan(text: ' leaves.'),
              //           ],
              //         ),
              //       ),
              //     ),
              //   ),
              // ),
            ],
          ),
        ),
      ),
    );
  }
}
