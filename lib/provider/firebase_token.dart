// import 'dart:io';
// import 'package:firebase_messaging/firebase_messaging.dart';
// import 'package:flutter/material.dart';
//
// class FirebaseTokenProvider with ChangeNotifier {
//   String? _firebaseToken;
//   String? _platformDetails;
//
//   String? get firebaseToken => _firebaseToken;
//   String? get platformDetails => _platformDetails;
//
//   Future<void> getDeviceToken() async {
//     debugPrint("Requesting permission for Firebase Messaging...");
//     NotificationSettings settings = await FirebaseMessaging.instance.requestPermission();
//     debugPrint("Permission status: ${settings.authorizationStatus}");
//
//     if (settings.authorizationStatus == AuthorizationStatus.authorized) {
//       FirebaseMessaging fb = FirebaseMessaging.instance;
//       try {
//         _firebaseToken = await fb.getAPNSToken();
//         _platformDetails = Platform.isAndroid ? 'Android' : 'iOS';
//         debugPrint("Firebase Token: $_firebaseToken");
//         debugPrint("Platform Details: $_platformDetails");
//         notifyListeners();
//       } catch (e) {
//         debugPrint("Failed to get Firebase token: $e");
//       }
//     } else {
//       debugPrint("Firebase messaging permission denied");
//     }
//   }
// }