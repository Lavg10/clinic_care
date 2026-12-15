import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:mime/mime.dart';

class UploadPage extends StatefulWidget {
  @override
  _UploadPageState createState() => _UploadPageState();
}

class _UploadPageState extends State<UploadPage> {
  File? _driverLicenseFile;
  File? _citizenshipFile;
  File? _passportFile;
  final picker = ImagePicker();

  // Function to check if the file type is valid (image files only)
  bool _isValidFileType(File file) {
    final mimeType = lookupMimeType(file.path);
    // Check if the file is an image (JPEG, PNG, GIF, etc.)
    return mimeType?.startsWith('image/') ?? false;
  }

  // Pick a file for a specific document
  Future<void> _pickFile(String documentType) async {
    final pickedFile = await picker.pickImage(source: ImageSource.gallery); // Change to pick other document types if needed.

    if (pickedFile != null) {
      File selectedFile = File(pickedFile.path);

      if (_isValidFileType(selectedFile)) {
        setState(() {
          if (documentType == 'driver_license') {
            _driverLicenseFile = selectedFile;
          } else if (documentType == 'citizenship') {
            _citizenshipFile = selectedFile;
          } else if (documentType == 'passport') {
            _passportFile = selectedFile;
          }
        });
      } else {
        // Show error message if the file is not an image
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Invalid file type. Please select an image.")));
      }
    }
  }

  // Upload all selected files
  Future<void> _uploadFiles() async {
    if (_driverLicenseFile == null || _citizenshipFile == null || _passportFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Please select all required files")));
      return;
    }

    try {
      final uri = Uri.parse('https://your-api-endpoint.com/upload'); // Replace with your API URL
      var request = http.MultipartRequest('POST', uri);

      // Prepare the files
      var driverLicenseBytes = await _driverLicenseFile!.readAsBytes();
      var citizenshipBytes = await _citizenshipFile!.readAsBytes();
      var passportBytes = await _passportFile!.readAsBytes();

      // Get MIME type and file names
      var driverLicenseName = _driverLicenseFile!.path.split('/').last;
      var citizenshipName = _citizenshipFile!.path.split('/').last;
      var passportName = _passportFile!.path.split('/').last;

      var driverLicenseMime = lookupMimeType(_driverLicenseFile!.path) ?? 'application/octet-stream';
      var citizenshipMime = lookupMimeType(_citizenshipFile!.path) ?? 'application/octet-stream';
      var passportMime = lookupMimeType(_passportFile!.path) ?? 'application/octet-stream';

      // Add files to the request
      request.files.add(http.MultipartFile.fromBytes('driver_license', driverLicenseBytes, filename: driverLicenseName, contentType: MediaType.parse(driverLicenseMime)));
      request.files.add(http.MultipartFile.fromBytes('citizenship', citizenshipBytes, filename: citizenshipName, contentType: MediaType.parse(citizenshipMime)));
      request.files.add(http.MultipartFile.fromBytes('passport', passportBytes, filename: passportName, contentType: MediaType.parse(passportMime)));

      var response = await request.send();

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Upload Successful")));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Upload Failed")));
      }
    } catch (e) {
      print(e);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  // Build the UI for each file picker section
  Widget _buildFileSection(String title, File? file, String documentType) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.bold)),
        SizedBox(height: 10.h),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            file == null
                ? Text("Not selected", style: TextStyle(color: Colors.red))
                : SizedBox(
              height: 120.h,
              width: 160.w,
              child: Image.file(file!, fit: BoxFit.cover),
            ),
            IconButton(
              onPressed: () => _pickFile(documentType),
              icon: Icon(Icons.upload_file_rounded,color: Colors.yellow.shade900,size: 18.w,)
            ),
          ],
        ),
        SizedBox(height: 10.h),
        Divider(
          thickness: 0.1.w,
          color: Colors.grey.shade500,
        )
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Upload Documents")),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              // Driver License Section
              _buildFileSection("Driver License", _driverLicenseFile, 'driver_license'),

              // Citizenship Section
              _buildFileSection("Citizenship", _citizenshipFile, 'citizenship'),

              // Passport Section
              _buildFileSection("Passport", _passportFile, 'passport'),

              SizedBox(height: 20),
              ElevatedButton(
                onPressed: _uploadFiles,
                child: Text("Upload Documents"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
