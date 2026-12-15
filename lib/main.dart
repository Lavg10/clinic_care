import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:clinic_care/provider/login_provider.dart';
import 'package:clinic_care/screens/splash.dart';
import 'package:clinic_care/services/notification_services.dart';
import 'package:provider/provider.dart';
import 'package:clinic_care/services/constants.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  await Firebase.initializeApp();

  // ✅ ADD THIS: Global error handler for disposed RenderObject errors
  FlutterError.onError = (FlutterErrorDetails details) {
    // Ignore disposed RenderObject errors from Syncfusion charts during navigation
    if (details.exception.toString().contains('disposed RenderObject') ||
        details.exception.toString().contains('RenderChartFadeTransition')) {
      debugPrint('⚠️ Ignoring disposed RenderObject error during navigation/logout');
      return;
    }

    // Log all other errors normally
    FlutterError.presentError(details);
  };

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => LoginProvider()),
      ],
      child: const MyApp(),
    ),
  );

  unawaited(NotificationService.instance.initialize());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Clinic Care',
          color: ApiEndpoints.nccsColor,
          theme: ThemeData(
            fontFamily: 'roboto',
            primaryColor: ApiEndpoints.nccsColor,
          ),
          builder: (context, widget) {
            return MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(1.0),
              ),
              child: widget!,
            );
          },
          home: const SplashScreen(),
        );
      },
    );
  }
}
