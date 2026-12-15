import 'package:upgrader/upgrader.dart';

/// Shared Upgrader instance to be used across the entire app
class AppUpgrader {
  // Singleton pattern - only one instance exists
  static final AppUpgrader _instance = AppUpgrader._internal();

  factory AppUpgrader() {
    return _instance;
  }

  AppUpgrader._internal();

  /// The shared upgrader configuration
  final Upgrader upgrader = Upgrader(
    // Check for updates every day
    durationUntilAlertAgain: const Duration(days: 1),

    // Set to true ONLY for testing, false for production
    debugDisplayAlways: false,

    // Enable logging for debugging
    debugLogging: true,
  );

  /// Clear saved settings (use only for testing)
  static Future<void> clearSettings() async {
    await Upgrader.clearSavedSettings();
  }
}
