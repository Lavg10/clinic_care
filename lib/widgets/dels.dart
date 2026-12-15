// import 'package:flutter/material.dart';
// import 'package:local_auth/local_auth.dart';
//
// class Tracker extends StatelessWidget {
//    Tracker({Key? key}) : super(key: key);
//
//   // Create an instance of LocalAuthentication.
//   final LocalAuthentication auth = LocalAuthentication();
//
//   Future<void> fetchAttendance(BuildContext context) async {
//     bool isAuthenticated = false;
//     try {
//       // Try to authenticate using the device's available biometrics or credentials.
//       isAuthenticated = await auth.authenticate(
//         localizedReason: 'Please authenticate to mark your attendance',
//         options: const AuthenticationOptions(
//           // Set to false if you want to allow device credentials (PIN, pattern) along with biometrics.
//           biometricOnly: false,
//         ),
//       );
//     } catch (e) {
//       print('Error using biometric authentication: $e');
//     }
//
//     if (isAuthenticated) {
//       print('Biometric is printed');
//       // Proceed with your attendance logic here.
//     } else {
//       // Optionally, notify the user that authentication failed.
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text('Authentication failed.')),
//       );
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Column(
//       children: [
//         Center(
//           child: Padding(
//             padding: const EdgeInsets.all(8.0),
//             child: GestureDetector(
//               // Pass context so that you can show a SnackBar on failure.
//               onTap: () => fetchAttendance(context),
//               child: const Icon(
//                 Icons.scanner,
//                 size: 60,
//               ),
//             ),
//           ),
//         ),
//       ],
//     );
//   }
// }
