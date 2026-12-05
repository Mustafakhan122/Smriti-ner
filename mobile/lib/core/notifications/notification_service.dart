import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Handles local offline notifications separately from optional FCM push alerts.
class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    try {
      const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
      const initSettings = InitializationSettings(android: androidSettings);
      await _plugin.initialize(initSettings);
      _initialized = true;
    } catch (_) {
      // Safe fallback in headless tests / unsupported platforms
    }
  }

  Future<void> showLocalReminder({
    required int id,
    required String title,
    required String body,
  }) async {
    await init();
    try {
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'smriti_reminders',
          'Daily Reminders',
          channelDescription: 'Offline medicine and daily task reminders',
          importance: Importance.high,
          priority: Priority.high,
        ),
      );
      await _plugin.show(id, title, body, details);
    } catch (_) {}
  }
}
