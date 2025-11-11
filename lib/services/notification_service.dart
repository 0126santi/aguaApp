import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:android_intent_plus/android_intent.dart';
import 'package:agua_app/services/native_scheduler.dart';

class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);
    await _plugin.initialize(initSettings);

    _initialized = true;
  }

  Future<void> showTestNotification() async {
    await _ensureInitialized();
    final granted = await _ensurePermission();
    if (!granted) return;
    final androidDetails = AndroidNotificationDetails(
      'agua_alarm_v2',
      'Recordatorios de agua',
      channelDescription: 'Notificaciones para recordar beber agua',
      importance: Importance.high,
      priority: Priority.high,
      category: AndroidNotificationCategory.alarm,
      playSound: true,
      enableVibration: true,
      visibility: NotificationVisibility.public,
      audioAttributesUsage: AudioAttributesUsage.alarm,
    );
    final details = NotificationDetails(android: androidDetails);
    await _plugin.show(0, 'Hidrátate', '¡Hora de beber agua!', details);
  }

  Future<void> enableHourlyReminders() async {
    await _ensureInitialized();
    final granted = await _ensurePermission();
    if (!granted) return;
    // Cancel any existing hourly schedules (native)
    for (int id = 3000; id < 3100; id++) {
      await NativeScheduler.cancel(id);
    }
    // Schedule the next 24 one-shot alarms, one per hour starting in 1 hour
    final now = DateTime.now();
    final first = now.add(const Duration(hours: 1));
    for (int i = 0; i < 24; i++) {
      final when = first.add(Duration(hours: i));
      await NativeScheduler.scheduleExactOneShotMillis(
        when.millisecondsSinceEpoch,
        3000 + i,
        alarmClock: true,
      );
    }
  }

  Future<void> disableReminders() async {
    await _ensureInitialized();
    // Cancel hourly periodic
    await _plugin.cancel(1001);
    // Cancel native scheduled alarms (our id ranges)
    await NativeScheduler.cancel(1999);
    for (int id = 2000; id < 2100; id++) {
      await NativeScheduler.cancel(id);
    }
    for (int id = 3000; id < 3100; id++) {
      await NativeScheduler.cancel(id);
    }
  }

  Future<bool> _ensurePermission() async {
    // Android 13+ needs runtime notification permission
    final status = await Permission.notification.status;
    if (status.isGranted) return true;
    if (status.isPermanentlyDenied) {
      // Open app settings to let the user enable notifications
      await openAppSettings();
      return false;
    }
    final req = await Permission.notification.request();
    return req.isGranted;
  }

  Future<void> scheduleDailyAtTimes(List<String> hhmmList) async {
    await _ensureInitialized();
    final granted = await _ensurePermission();
    if (!granted) return;
    int id = 2000;
    final now = DateTime.now();
    for (final hhmm in hhmmList) {
      final parts = hhmm.split(':');
      if (parts.length != 2) continue;
      final h = int.tryParse(parts[0]) ?? 0;
      final m = int.tryParse(parts[1]) ?? 0;
      var scheduled = DateTime(now.year, now.month, now.day, h, m);
      if (scheduled.isBefore(now)) {
        scheduled = scheduled.add(const Duration(days: 1));
      }
      await NativeScheduler.scheduleExactOneShotMillis(
        scheduled.millisecondsSinceEpoch,
        id,
        alarmClock: true,
      );
      id++;
    }
  }

  // Utilidad para pruebas: programa una notificación única en X minutos
  Future<void> scheduleInMinutes(int minutes) async {
    await _ensureInitialized();
    final granted = await _ensurePermission();
    if (!granted) return;
    final scheduled = DateTime.now().add(Duration(minutes: minutes));
    await NativeScheduler.scheduleExactOneShotMillis(
      scheduled.millisecondsSinceEpoch,
      1999,
      alarmClock: true,
    );
  }

  // Opens the system screen to allow exact alarms for this app (Android 12+)
  Future<void> openExactAlarmSettings() async {
    const intent = AndroidIntent(
      action: 'android.settings.REQUEST_SCHEDULE_EXACT_ALARM',
    );
    await intent.launch();
  }

  // Opens battery optimization screen so user can exclude the app (MIUI/Android)
  Future<void> openBatteryOptimizationSettings() async {
    // Try specific ignore battery optimization screen first
    const tryRequest = AndroidIntent(
      action: 'android.settings.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS',
    );
    try {
      await tryRequest.launch();
      return;
    } catch (_) {
      // Fallback to general optimization settings
      const fallback = AndroidIntent(
        action: 'android.settings.IGNORE_BATTERY_OPTIMIZATION_SETTINGS',
      );
      await fallback.launch();
    }
  }

  // Opens MIUI/HyperOS autostart manager if available
  Future<void> openAutostartSettings() async {
    // Common MIUI intents; will no-op on non-MIUI devices
    const candidates = [
      AndroidIntent(
        action: 'miui.intent.action.OP_AUTO_START',
      ),
      AndroidIntent(
        action: 'android.settings.APPLICATION_DETAILS_SETTINGS',
        data: 'package:com.miui.securitycenter',
      ),
    ];
    for (final intent in candidates) {
      try {
        await intent.launch();
        break;
      } catch (_) {
        // try next
      }
    }
  }
}
