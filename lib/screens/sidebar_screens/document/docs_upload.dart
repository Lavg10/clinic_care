import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:clinic_care/services/constants.dart';
import 'package:clinic_care/provider/login_provider.dart';
import 'package:clinic_care/widgets/appbar.dart';
import 'package:clinic_care/widgets/no_internet.dart';
import 'package:clinic_care/widgets/progress_circle.dart';
import 'package:clinic_care/widgets/snackbar.dart';
import 'package:provider/provider.dart';
import 'package:mime/mime.dart';
import 'package:path/path.dart';

class DocumentUploadPage extends StatefulWidget {
  @override
  _DocumentUploadPageState createState() => _DocumentUploadPageState();
}

class _DocumentUploadPageState extends State<DocumentUploadPage> {
  final picker = ImagePicker();
  bool isLoading = false;
  String? selectedType;
  Map<String, File> selectedImages = {};
  final List<String> documentTypes = [
    'Citizenship',
    'License',
    'Passport',
    'NID',
    'Pancard',
  ];

  final Map<String, List<String>> docFields = {
    'Citizenship': ['citizenship_front', 'citizenship_back'],
    'License': ['license_front', 'license_back'],
    'Passport': ['passport_first', 'passport_last'],
    'NID': ['nid_front', 'nid_back'],
    'Pancard': ['pancard'],
  };

  Future<void> pickImage(String field) async {
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      final file = File(pickedFile.path);
      final bytes = await file.length();
      if (bytes > 10 * 1024 * 1024) {
        print('Each file must be less than 10MB.');
        return;
      }
      setState(() {
        selectedImages[field] = file;
      });
      print('[Documents] Picked image for $field: ${file.path} ($bytes bytes)');
    } else {
      print('[Documents] Image pick cancelled for $field');
    }
  }

  Future<void> uploadDocuments(BuildContext context) async {
    if (selectedType == null) return;

    setState(() {
      isLoading = true;
    });

    try {
      final authProvider = Provider.of<LoginProvider>(context, listen: false);
      final token = authProvider.token;
      final url =
          '${ApiEndpoints.baseUrl}${ApiEndpoints.smallApiV1}${ApiEndpoints.profile}${ApiEndpoints.document}${ApiEndpoints.update}';

      print('[Documents] Uploading documents to: $url');
      print('[Documents] Selected type: $selectedType');
      print('[Documents] Selected fields: ${selectedImages.keys.toList()}');

      var request = http.MultipartRequest(
        'POST',
        Uri.parse(url),
      );
      request.headers['Authorization'] = '$token';

      for (var entry in selectedImages.entries) {
        final mimeType = lookupMimeType(entry.value.path) ?? 'image/jpeg';
        print('[Documents] Attaching ${entry.key}: ${entry.value.path} ($mimeType)');
        final fileStream = await http.MultipartFile.fromPath(
          entry.key,
          entry.value.path,
          contentType: MediaType.parse(mimeType),
          filename: basename(entry.value.path),
        );
        request.files.add(fileStream);
      }

      final streamedResponse = await request.send();
      final responseBody = await streamedResponse.stream.bytesToString();
      print('[Documents] Upload status: ${streamedResponse.statusCode}');
      print('[Documents] Upload response: $responseBody');

      if (streamedResponse.statusCode == 200) {
        showCustomSnackbar(context,
            title: 'Success',
            subtitle: 'Documents uploaded successfully.',
            bgColor: Colors.green.shade900,
            icon: Icons.check_circle);
        Navigator.pop(context);
      } else {
        showCustomSnackbar(context,
            title: 'Upload Failed',
            subtitle: '500 Server Error!',
            bgColor: Colors.red.shade900,
            icon: Icons.cancel_rounded);
      }
    } catch (e) {
      print('[Documents] Upload error: $e');
      showCustomSnackbar(context,
          title: 'Error',
          subtitle: e.toString(),
          bgColor: Colors.red.shade900,
          icon: Icons.error);
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(titleText: 'Upload'),
      backgroundColor: Colors.white,
      body: Padding(
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DropdownButtonFormField<String>(
              dropdownColor: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(8.r),
              decoration: InputDecoration(
                labelText: 'Document Type',
                labelStyle: TextStyle(fontSize: 12.sp),
                border: const OutlineInputBorder(),
              ),
              value: selectedType,
              items: documentTypes
                  .map((type) => DropdownMenuItem(
                        value: type,
                        child: Text(type,
                            style: TextStyle(
                                fontSize: 12.sp, fontWeight: FontWeight.w600)),
                      ))
                  .toList(),
              onChanged: (value) {
                setState(() {
                  selectedType = value;
                  selectedImages.clear();
                });
              },
            ),
            if (selectedType != null) ...[
              SizedBox(height: 20.h),
              ...docFields[selectedType!]!.map(
                (field) => Card(
                  color: Colors.white,
                  surfaceTintColor: const Color.fromRGBO(242, 242, 242, 1.0),
                  elevation: 0.2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: EdgeInsets.all(8.0.w),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(formatUnderScoreString(field),
                                style: TextStyle(
                                    fontSize: 12.sp,
                                    fontWeight: FontWeight.bold)),
                            TextButton.icon(
                              onPressed: () => pickImage(field),
                              icon: Icon(
                                Icons.image_search_rounded,
                                color: Colors.white,
                                size: 16.w,
                              ),
                              label: Text(
                                'Browse',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12.sp,
                                    fontWeight: FontWeight.bold),
                              ),
                              style: TextButton.styleFrom(
                                backgroundColor: ApiEndpoints.nccsColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (selectedImages[field] != null)
                        Center(
                          child: SizedBox(
                            height: 150.h,
                            width: double.infinity,
                            child: Image.file(
                              selectedImages[field]!,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                      SizedBox(height: 10.h),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 20.h),
              Center(
                child: isLoading
                    ? const ProgressCircle()
                    : ElevatedButton(
                        onPressed: () {
                          uploadDocuments(context);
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
              ),
            ],
            if (selectedType == null)
              Column(
                children: [
                  SizedBox(height: 80.h),
                  const LottieUploadFile(animationPath: 'upload.json'),
                ],
              )
          ],
        ),
      ),
    );
  }
}

String formatUnderScoreString(String input) {
  List<String> parts = input.split('_');
  String formattedString = parts.map((part) {
    return part[0].toUpperCase() + part.substring(1).toLowerCase();
  }).join(' ');
  return formattedString;
}
