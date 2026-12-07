import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/reminder_settings.dart';

class StorageService {
  static const _settingsKey = 'aqua_reminder_settings';
  static const _intakePrefix = 'water_intake_';

  // Save Settings
  static Future<void> saveSettings(ReminderSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_settingsKey, jsonEncode(settings.toJson()));
  }

  // Load Settings
  static Future<ReminderSettings> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_settingsKey);
    if (data == null) {
      return const ReminderSettings();
    }
    try {
      return ReminderSettings.fromJson(jsonDecode(data));
    } catch (_) {
      return const ReminderSettings();
    }
  }

  // Helper to format date string: YYYY-MM-DD
  static String _todayKey() {
    final now = DateTime.now();
    return '$_intakePrefix${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  // Get Today's Intake (ml)
  static Future<int> getTodayIntake() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_todayKey()) ?? 0;
  }

  // Add water intake (ml)
  static Future<int> addIntake(int amountMl) async {
    final prefs = await SharedPreferences.getInstance();
    final current = await getTodayIntake();
    final updated = (current + amountMl).clamp(0, 10000);
    await prefs.setInt(_todayKey(), updated);
    return updated;
  }

  // Reset Today's Intake
  static Future<void> resetTodayIntake() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_todayKey(), 0);
  }
}
