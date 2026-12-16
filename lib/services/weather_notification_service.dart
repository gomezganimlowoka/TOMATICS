import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../models/weather_forecast.dart';

/// Initializes notification permissions and sends forecast-change alerts.
class WeatherNotificationService {
  /// Creates a notification service with an optional plugin for testing.
  WeatherNotificationService({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  /// Initializes the notification plugin on supported mobile platforms.
  Future<void> initialize() async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return;
    }
    if (_initialized) return;

    final initialized = await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('tomatic_notification'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    _initialized = initialized == true;
  }

  /// Requests platform permission and reports whether alerts may be shown.
  Future<bool> requestPermission() async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return false;
    }
    await initialize();
    if (!_initialized) return false;

    if (defaultTargetPlatform == TargetPlatform.android) {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                  AndroidFlutterLocalNotificationsPlugin>()
              ?.requestNotificationsPermission() ??
          false;
    }
    return await _plugin
            .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin>()
            ?.requestPermissions(alert: true, badge: true, sound: true) ??
        false;
  }

  /// Removes one weather notification from the platform notification tray.
  Future<void> cancel(int id) async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return;
    }
    await _plugin.cancel(id: id);
  }

  /// Removes all app notifications from the platform notification tray.
  Future<void> cancelAll() async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return;
    }
    await _plugin.cancelAll();
  }

  /// Displays a forecast-change alert, optionally prefixed by its location.
  Future<void> showWeatherChange(
    WeatherChange change, {
    String? locationName,
    int id = 0,
  }) async {
    await _plugin.show(
      id: id,
      title: locationName == null
          ? change.title
          : '$locationName: ${change.title}',
      body: change.message,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'weather_changes',
          'Weather changes',
          channelDescription: 'Important changes to your local forecast.',
          icon: 'tomatic_notification',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }
}
