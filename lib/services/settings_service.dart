import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsService extends ChangeNotifier {
  static const _kGlassMlKey = 'glass_ml';
  static const _kRemindersEnabledKey = 'reminders_enabled';
  static const _kReminderHoursKey = 'reminder_hours';
  static const _kReminderTimesKey = 'reminder_times';

  int _glassMl = 250;
  bool _remindersEnabled = false;
  int _reminderHours = 1; // hourly by default
  List<String> _reminderTimes = const []; // ['08:00','13:00',...]

  int get glassMl => _glassMl;
  bool get remindersEnabled => _remindersEnabled;
  int get reminderHours => _reminderHours;
  List<String> get reminderTimes => List.unmodifiable(_reminderTimes);

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _glassMl = prefs.getInt(_kGlassMlKey) ?? 250;
    _remindersEnabled = prefs.getBool(_kRemindersEnabledKey) ?? false;
    _reminderHours = prefs.getInt(_kReminderHoursKey) ?? 1;
    _reminderTimes = _validatedSortedTimes(
        prefs.getStringList(_kReminderTimesKey) ?? const []);
    notifyListeners();
  }

  Future<void> setGlassMl(int ml) async {
    _glassMl = ml.clamp(50, 1000);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kGlassMlKey, _glassMl);
    notifyListeners();
  }

  Future<void> setRemindersEnabled(bool enabled) async {
    _remindersEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kRemindersEnabledKey, _remindersEnabled);
    notifyListeners();
  }

  Future<void> setReminderHours(int hours) async {
    _reminderHours = hours.clamp(1, 24);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kReminderHoursKey, _reminderHours);
    notifyListeners();
  }

  Future<void> setReminderTimes(List<String> hhmmList) async {
    // Validate HH:mm 24h format, deduplicate, and sort
    _reminderTimes = _validatedSortedTimes(hhmmList);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_kReminderTimesKey, _reminderTimes);
    notifyListeners();
  }

  Future<void> addReminderTime(String hhmm) async {
    final list = [..._reminderTimes];
    if (!list.contains(hhmm)) list.add(hhmm);
    await setReminderTimes(list);
  }

  Future<void> removeReminderTime(String hhmm) async {
    final list = [..._reminderTimes]..remove(hhmm);
    await setReminderTimes(list);
  }

  List<String> _validatedSortedTimes(Iterable<String> hhmmList) {
    // 24-hour HH:mm, hours 00-23, minutes 00-59
    final regex = RegExp(r'^(?:[01]\d|2[0-3]):[0-5]\d$');
    final set = <String>{};
    for (final e in hhmmList) {
      final s = e.trim();
      if (regex.hasMatch(s)) set.add(s);
    }
    final sorted = set.toList()..sort((a, b) => a.compareTo(b));
    return sorted;
  }
}
