import 'package:flutter/services.dart';

class NativeScheduler {
  static const _channel = MethodChannel('agua/scheduler');

  static Future<bool> scheduleExactOneShotMillis(int whenEpochMillis, int id,
      {bool alarmClock = true}) async {
    try {
      final ok = await _channel.invokeMethod<bool>('scheduleExactOneShot', {
        'when': whenEpochMillis,
        'id': id,
        'alarmClock': alarmClock,
      });
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> cancel(int id) async {
    try {
      final ok = await _channel.invokeMethod<bool>('cancel', {
        'id': id,
      });
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }
}
