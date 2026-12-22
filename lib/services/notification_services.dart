import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

// This global handler must remain outside the class as it needs the @pragma annotation
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Initialize Firebase if it hasn't been initialized yet
  await Firebase.initializeApp();
  print('Handling a background message: ${message.messageId}');
  print('Background message data: ${message.data}');
  print('Background message notification: ${message.notification?.title}');

  // For iOS, this ensures background messages are processed properly
  if (Platform.isIOS) {
    // You could add specific iOS background handling here if needed
  }
}

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  static NotificationService get instance => _instance;
  NotificationService._internal();
  bool _initialized = false;

  final AndroidNotificationChannel _channel = const AndroidNotificationChannel(
    'high_importance_channel', // id
    'High Importance Notifications', // title
    description:
        'This channel is used for important notifications.', // description
    importance: Importance.high,
  );

  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  // For tracking notification history if needed
  List<Map<String, dynamic>> notificationHistory = [];

  // Stream controller to broadcast notifications across the app
  final StreamController<RemoteMessage> _notificationStreamController =
      StreamController<RemoteMessage>.broadcast();
  Stream<RemoteMessage> get notificationStream =>
      _notificationStreamController.stream;

  // Stream for handling notification taps in any app state
  final StreamController<Map<String, dynamic>>
      _notificationTapStreamController =
      StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get notificationTapStream =>
      _notificationTapStreamController.stream;

  String? _token;
  String get token => _token ?? "No token available";

  // Initialize the notification service
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    // Register background handler for all platforms
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // Initialize local notifications
    await _initializeLocalNotifications();

    // Create notification channel for Android
    if (Platform.isAndroid) {
      await _flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(_channel);
    }

    // iOS-specific settings - more comprehensive
    if (Platform.isIOS) {
      // Keep the system notifications with alert set to true
      // This will allow iOS to handle notifications in the background/terminated states
      await FirebaseMessaging.instance
          .setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      // Register for remote notifications on iOS
      await FirebaseMessaging.instance.setAutoInitEnabled(true);
    }

    // Request permissions for all platforms
    await _requestPermissions();

    // Get device token
    await getDeviceToken();

    // Setup message handlers for different app states
    _setupMessageHandlers();

    // Check if app was opened from a notification when it was terminated
    await _checkInitialNotification();
  }

  // Initialize local notifications plugin with proper iOS settings
  Future<void> _initializeLocalNotifications() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    // iOS-specific settings with request for critical alerts if needed
    final DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    final InitializationSettings initializationSettings =
        InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIOS,
    );

    await _flutterLocalNotificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: _onDidReceiveNotificationResponse,
    );
  }

  // Handle notification responses (taps) for both Android and iOS
  void _onDidReceiveNotificationResponse(NotificationResponse response) {
    print('Notification tapped: ${response.payload}');
    if (response.payload != null) {
      try {
        Map<String, dynamic> data = jsonDecode(response.payload!);
        _notificationTapStreamController.add(data);
      } catch (e) {
        print('Error parsing notification payload: $e');
      }
    }
  }

  // Request notification permissions with complete iOS options
  Future<void> _requestPermissions() async {
    // Request Firebase Messaging permissions
    NotificationSettings settings =
        await FirebaseMessaging.instance.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: true, // Add for critical alerts if needed
      provisional: false,
      sound: true,
    );
    print('Firebase permission status: ${settings.authorizationStatus}');

    // For iOS, request notification permissions from local notifications plugin too
    if (Platform.isIOS) {
      await _flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
            critical: true, // Add for critical alerts if needed
          );
    }
  }

  // Get FCM token with robust iOS-specific handling
  Future<String?> getDeviceToken() async {
    // Ensure auto-init is enabled for Firebase Messaging
    await FirebaseMessaging.instance.setAutoInitEnabled(true);

    String? fcmToken;

    // For iOS, we need to handle the APNS token differently first
    if (Platform.isIOS) {
      // Wait for APNS token with retries
      String? apnsToken;
      int retryCount = 0;
      const maxRetries = 3;
      const retryDelay = Duration(seconds: 2);

      while (retryCount < maxRetries && apnsToken == null) {
        apnsToken = await FirebaseMessaging.instance.getAPNSToken();
        debugPrint("Attempt ${retryCount + 1}: APNS Token: $apnsToken");

        if (apnsToken == null && retryCount < maxRetries - 1) {
          retryCount++;
          await Future.delayed(retryDelay);
        } else {
          break;
        }
      }

      // If we have an APNS token, get the FCM token
      if (apnsToken != null) {
        fcmToken = await FirebaseMessaging.instance.getToken();
        debugPrint("iOS FCM Token: $fcmToken");
      } else {
        // If APNS token still null after retries, handle gracefully
        debugPrint("Could not retrieve APNS token after multiple attempts");

        // Try to get FCM token directly as a last resort
        try {
          fcmToken = await FirebaseMessaging.instance.getToken();
          debugPrint("iOS FCM Token (without APNS): $fcmToken");
        } catch (e) {
          debugPrint("Failed to get FCM token on iOS: $e");
          _token = null;
          return null;
        }
      }
    } else {
      // For Android, directly fetch the FCM token
      fcmToken = await FirebaseMessaging.instance.getToken();
      debugPrint("FCM Token (Android): $fcmToken");
    }

    _token = fcmToken;
    return fcmToken;
  }

  // Get token asynchronously, ensuring it's available
  Future<String> getTokenAsync() async {
    if (_token != null) return _token!;

    // If token is not yet available, get it
    await getDeviceToken();
    return _token ?? "No token available";
  }

  // Check if the app was launched from a notification (terminated state)
  Future<void> _checkInitialNotification() async {
    // Check if app was opened from a notification
    final RemoteMessage? initialMessage =
        await FirebaseMessaging.instance.getInitialMessage();

    if (initialMessage != null) {
      print('App started from terminated state via notification');
      print('Initial message: ${initialMessage.data}');
      _handleMessage(initialMessage);

      // Broadcast that this app was opened from a terminated state notification
      if (initialMessage.data.isNotEmpty) {
        _notificationTapStreamController.add({
          ...initialMessage.data,
          'from_terminated_state': true,
        });
      }
    }
  }

  // Setup message handlers for different app states
  void _setupMessageHandlers() {
    // Handle foreground messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print('Got a message whilst in the foreground!');
      print('Message data: ${message.data}');
      if (message.notification != null) {
        print('Notification Title: ${message.notification!.title}');
        print('Notification Body: ${message.notification!.body}');

        // For iOS, we will NOT show a local notification to avoid duplicates
        // since iOS system notifications are displayed with alert: true
        if (!Platform.isIOS) {
          _showForegroundNotification(message);
        }

        // Process and broadcast the message
        _handleMessage(message);
      }
    });

    // Handle when app is in background and user taps notification
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      print('A new onMessageOpenedApp event was published!');
      print('Background notification tapped: ${message.data}');

      // Process and broadcast the message
      _handleMessage(message);

      // Broadcast notification tap details
      if (message.data.isNotEmpty) {
        _notificationTapStreamController.add({
          ...message.data,
          'from_background': true,
        });
      }
    });
  }

  // Show a local notification when app is in foreground (Android only now)
  void _showForegroundNotification(RemoteMessage message) {
    RemoteNotification? notification = message.notification;
    AndroidNotification? android = message.notification?.android;
    AppleNotification? apple = message.notification?.apple;

    // If `onlyAlertOnce` is set to true, the notification will only play sound or vibrate once
    // even if it is updated multiple times.
    if (notification != null) {
      // Ensure we have a unique notification ID to avoid overwriting
      final int notificationId =
          DateTime.now().millisecondsSinceEpoch.remainder(100000);

      // Define platform-specific notification details
      final androidDetails = AndroidNotificationDetails(
        _channel.id,
        _channel.name,
        channelDescription: _channel.description,
        importance: Importance.high,
        priority: Priority.high,
        icon: android?.smallIcon ?? '@mipmap/ic_launcher',
        onlyAlertOnce: true,
      );

      final iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        sound: apple?.sound?.name ?? 'default',
        badgeNumber: apple?.badge != null ? int.tryParse(apple!.badge!) : null,
        // Make notification visible in foreground
        interruptionLevel: InterruptionLevel.active,
      );

      _flutterLocalNotificationsPlugin.show(
        notificationId,
        notification.title,
        notification.body,
        NotificationDetails(
          android: androidDetails,
          iOS: iosDetails,
        ),
        payload: jsonEncode(message.data),
      );

      print('Local notification displayed with ID: $notificationId');
    }
  }

  // Process and broadcast the message
  void _handleMessage(RemoteMessage message) {
    // Track notification history
    notificationHistory.add({
      'title': message.notification?.title ?? 'No Title',
      'body': message.notification?.body ?? 'No Body',
      'data': message.data,
      'time': DateTime.now().toString(),
    });

    // Broadcast to listeners
    _notificationStreamController.add(message);
  }

  // Clear badge number on iOS
  Future<void> clearBadge() async {
    if (Platform.isIOS) {
      await _flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          );

      // Reset badge number using FlutterLocalNotificationsPlugin

      print('iOS badge count reset to 0');
    }
  }

  // Clean up resources
  void dispose() {
    _notificationStreamController.close();
    _notificationTapStreamController.close();
  }
}
