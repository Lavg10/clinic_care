import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:http/http.dart' as http;
import 'package:clinic_care/screens/sidebar_screens/document/docs_upload.dart';
import 'package:clinic_care/services/constants.dart';
import 'package:clinic_care/widgets/appbar.dart';
import 'package:clinic_care/widgets/no_internet.dart';
import 'package:clinic_care/widgets/progress_circle.dart';
import 'package:provider/provider.dart';
import 'package:clinic_care/provider/login_provider.dart';
import 'package:shimmer/shimmer.dart';

class DocumentPage extends StatefulWidget {
  @override
  State<DocumentPage> createState() => _DocumentPageState();
}

class _DocumentPageState extends State<DocumentPage> {
  Map<String, dynamic> documents = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    fetchDocuments();
  }

  Future<void> fetchDocuments() async {
    final authProvider = Provider.of<LoginProvider>(context, listen: false);
    final token = authProvider.token;
    final url =
        '${ApiEndpoints.baseUrl}${ApiEndpoints.smallApiV1}${ApiEndpoints.profile}${ApiEndpoints.document}${ApiEndpoints.show}';

    print('[Documents] Fetching documents from: $url');
    final response = await http.get(
      Uri.parse(url),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': '$token',
      },
    );

    print('[Documents] Fetch status: ${response.statusCode}');
    print('[Documents] Fetch response: ${response.body}');

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final docData = data['documents'] ?? {};

      setState(() {
        documents = docData;
        _loading = false;
      });
      print('[Documents] Parsed documents: $documents');
    } else {
      setState(() => _loading = false);
      print('[Documents] Failed to fetch documents.');
    }
  }

  Widget buildDocumentRow(String label, String? front, String? back) {
    final List<Widget> items = [];

    if (front != null && front.isNotEmpty) {
      items.add(buildImageCard('$label Front', front));
    }

    if (back != null && back.isNotEmpty) {
      items.add(buildImageCard('$label Back', back));
    }

    if (items.isEmpty) {
      return const SizedBox.shrink(); // Skip section entirely
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.bold),
        ),
        SizedBox(height: 8.h),
        Row(
          children: items.map((widget) => Expanded(child: widget)).toList(),
        ),
        SizedBox(height: 20.h),
      ],
    );
  }

  Widget buildImageCard(String? title, String url) {
    return GestureDetector(
      onTap: () {
        showDialog(
          context: context,
          builder: (_) => GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              color: Colors.black,
              alignment: Alignment.center,
              child: InteractiveViewer(
                child: Image.network(
                  url,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return Icon(Icons.broken_image, color: Colors.white, size: 60.sp);
                  },
                ),
              ),
            ),
          ),
        );
      },
      child: Card(
        color: Colors.white,
        surfaceTintColor: const Color.fromRGBO(242, 242, 242, 1.0),
        elevation: 0.2,
        child: Padding(
          padding: EdgeInsets.all(8.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (title != null && title.isNotEmpty) ...[
                Center(
                  child: Text(
                    title,
                    style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w600),
                  ),
                ),
                SizedBox(height: 8.h),
              ],
              url.isEmpty
                  ? Text('No Data', style: TextStyle(fontSize: 12.sp))
                  : ClipRRect(
                borderRadius: BorderRadius.circular(8.r),
                child: Image.network(
                  url,
                  height: 150.h,
                  width: double.infinity,
                  fit: BoxFit.contain,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Shimmer.fromColors(
                      baseColor: Colors.grey[300]!,
                      highlightColor: Colors.grey[100]!,
                      child: Container(
                        height: 150.h,
                        width: double.infinity,
                        color: Colors.white,
                      ),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      height: 150.h,
                      width: double.infinity,
                      color: Colors.grey[200],
                      child: Icon(Icons.broken_image, size: 40.sp),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildSingleDocumentSection(String label, String? url) {
    if (url == null || url.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.bold),
        ),
        SizedBox(height: 8.h),
        buildImageCard(null, url),
        SizedBox(height: 20.h),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    bool allEmpty = documents.values
        .every((value) => value == null || value.toString().isEmpty);

    return Scaffold(
      appBar: const CustomAppBar(titleText: 'Documents'),
      backgroundColor: Colors.white,
      body: _loading
          ? const Center(child: ProgressCircle())
          : allEmpty
              ? Stack(
                  children: [
                    const Center(
                        child:
                            LottieNoDataWidget(animationPath: 'no_data.json')),
                    Positioned(
                      top: 16.h,
                      right: 16.w,
                      child: Container(
                        height: 30.h,
                        width: 30.w,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.green.shade900,
                        ),
                        child: Center(
                          child: IconButton(
                            icon: Icon(
                              Icons.add,
                              color: Colors.white,
                              size: 16.w,
                            ),
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (context) => DocumentUploadPage()),
                              ).then(
                                  (_) => fetchDocuments()); // Refresh on return
                            },
                          ),
                        ),
                      ),
                    )
                  ],
                )
              : Stack(
                  children: [
                    SingleChildScrollView(
                      padding: EdgeInsets.all(16.w),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          buildDocumentRow(
                            'Citizenship',
                            documents['citizenship_front'],
                            documents['citizenship_back'],
                          ),
                          buildDocumentRow(
                            'License',
                            documents['license_front'],
                            documents['license_back'],
                          ),
                          buildDocumentRow(
                            'Passport',
                            documents['passport_first'],
                            documents['passport_last'],
                          ),
                          buildDocumentRow(
                            'NID',
                            documents['nid_front'],
                            documents['nid_back'],
                          ),
                          buildSingleDocumentSection(
                            'Pancard',
                            documents['pancard'],
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      top: 16.h,
                      right: 16.w,
                      child: Container(
                        height: 30.h,
                        width: 30.w,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: ApiEndpoints.nccsColor,
                        ),
                        child: Center(
                          child: IconButton(
                            icon: Icon(
                              Icons.edit,
                              color: Colors.white,
                              size: 16.w,
                            ),
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (context) => DocumentUploadPage()),
                              ).then(
                                  (_) => fetchDocuments()); // Refresh on return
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
