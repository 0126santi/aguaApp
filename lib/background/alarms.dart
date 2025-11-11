import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/foundation.dart';

// Top-level callback executed by android_alarm_manager_plus
@pragma('vm:entry-point')
Future<void> waterReminderAlarmCallback([int? id]) async {
  // Re-create the plugin in this background isolate
  final plugin = FlutterLocalNotificationsPlugin();
  const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
  const initSettings = InitializationSettings(android: androidInit);
  try {
    await plugin.initialize(initSettings);
  } catch (_) {
    // ignore re-initialize errors
  }

  final androidDetails = AndroidNotificationDetails(
    'agua_alarm_v2',
    'Recordatorios de agua',
    channelDescription: 'Notificaciones para recordar beber agua',
    importance: Importance.high,
    priority: Priority.high,
    fullScreenIntent: false,
    category: AndroidNotificationCategory.alarm,
    playSound: true,
    enableVibration: true,
    visibility: NotificationVisibility.public,
    audioAttributesUsage: AudioAttributesUsage.alarm,
  );
  final details = NotificationDetails(android: androidDetails);

  try {
    final now = DateTime.now();
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    final ss = now.second.toString().padLeft(2, '0');
    await plugin.show(
      id ?? 2000,
      'Hidrátate',
      'Bebe un vaso de agua • $hh:$mm:$ss',
      details,
    );
  } catch (e) {
    if (kDebugMode) {
      print('Error showing reminder from alarm callback: $e');
    }
  }
}
