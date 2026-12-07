import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:vibration/vibration.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/reminder_settings.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static const String _channelId = 'water_reminder_vibration_channel';
  static const String _channelName = 'Water Drink Reminders';
  static const String _channelDesc =
      'Periodic vibration alerts reminding you to drink water between 8 AM and 10 PM.';

  Future<void> initialize() async {
    tz.initializeTimeZones();

    
    const AndroidInitializationSettings androidSettings =
    AndroidInitializationSettings('@android:drawable/sym_def_app_icon');
    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notificationsPlugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse details) {
        // Handle notification click if needed
      },
    );

    await requestPermissions();
  }

  Future<void> requestPermissions() async {
    // Android 13+ Notification permission
    if (await Permission.notification.isDenied) {
      await Permission.notification.request();
    }

    // Android 12+ Exact alarm permission
    if (await Permission.scheduleExactAlarm.isDenied) {
      await Permission.scheduleExactAlarm.request();
    }
  }

  /// Cancels all existing reminders and sets up the new schedule based on settings
  Future<void> scheduleReminders(ReminderSettings settings) async {
    // 1. Cancel all previous scheduled alerts
    await _notificationsPlugin.cancelAll();

    if (!settings.isEnabled) {
      debugPrint('[WaterReminder] Reminders are disabled by user.');
      return;
    }

    // 2. Prepare vibration pattern for Android channel
    final Int64List vibrationInt64 =
        Int64List.fromList(settings.vibrationStyle.effectivePattern);

    final AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDesc,
      importance: Importance.max,
      priority: Priority.high,
      enableVibration: true,
      vibrationPattern: vibrationInt64,
      playSound: settings.soundEnabled,
      category: AndroidNotificationCategory.alarm,
      fullScreenIntent: true,
    );

    final DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: settings.soundEnabled,
    );

    final NotificationDetails notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    // 3. Compute all time slots between startTime and endTime
    final slots = _calculateSlots(
      settings.startTime,
      settings.endTime,
      settings.intervalMinutes,
    );

    debugPrint(
        '[WaterReminder] Scheduling ${slots.length} daily reminder slots.');

    // 4. Schedule each time slot to recur daily
    for (int i = 0; i < slots.length; i++) {
      final slot = slots[i];
      final scheduledDate = _nextInstanceOfTime(slot.hour, slot.minute);

      await _notificationsPlugin.zonedSchedule(
        i, // unique notification ID
        '💧 Time to Hydrate!',
        'Take a sip of water now to stay refreshed and energized.',
        scheduledDate,
        notificationDetails,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time, // Repeats daily
      );
    }
  }

  /// Calculates list of TimeOfDay from startTime up to endTime spaced by intervalMinutes
  List<TimeOfDay> _calculateSlots(
    TimeOfDay start,
    TimeOfDay end,
    int intervalMinutes,
  ) {
    List<TimeOfDay> slots = [];
    int startTotal = start.hour * 60 + start.minute;
    int endTotal = end.hour * 60 + end.minute;

    // Handle end time on same day
    if (endTotal <= startTotal) {
      // If end time is earlier or equal, at least schedule start time
      slots.add(start);
      return slots;
    }

    for (int current = startTotal;
        current <= endTotal;
        current += intervalMinutes) {
      final hour = current ~/ 60;
      final minute = current % 60;
      slots.add(TimeOfDay(hour: hour, minute: minute));
    }
    return slots;
  }

  /// Calculates the next TZDateTime for a specific hour:minute
  tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    tz.TZDateTime scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }
    return scheduledDate;
  }

  /// Immediate vibration test using device vibrator hardware
  Future<void> testVibration(VibrationStyle style) async {
    final hasVibrator = await Vibration.hasVibrator() ?? false;
    if (!hasVibrator) {
      debugPrint('[WaterReminder] Device has no vibrator hardware.');
      return;
    }

    final pattern = style.effectivePattern;

    if (await Vibration.hasCustomVibrationsSupport() ?? false) {
      Vibration.vibrate(
        pattern: pattern,
        intensities: List.filled(pattern.length, 255),
      );
    } else {
      // Basic fallback
      Vibration.vibrate(duration: 30000); // 30 seconds
    }
  }

  /// Immediately stop any active vibration
  Future<void> stopVibration() async {
    await Vibration.cancel();
  }

  /// Get the next upcoming reminder slot as a readable string
  String getNextReminderText(ReminderSettings settings) {
    if (!settings.isEnabled) return 'Reminders Paused';

    final now = TimeOfDay.now();
    final nowMinutes = now.hour * 60 + now.minute;
    final slots = _calculateSlots(
      settings.startTime,
      settings.endTime,
      settings.intervalMinutes,
    );

    for (final slot in slots) {
      final slotMinutes = slot.hour * 60 + slot.minute;
      if (slotMinutes > nowMinutes) {
        return 'Today at ${_formatTimeOfDay(slot)}';
      }
    }

    // Past last reminder today, next is tomorrow at startTime
    return 'Tomorrow at ${_formatTimeOfDay(settings.startTime)}';
  }

  String _formatTimeOfDay(TimeOfDay tod) {
    final hour = tod.hourOfPeriod == 0 ? 12 : tod.hourOfPeriod;
    final minute = tod.minute.toString().padLeft(2, '0');
    final period = tod.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }
}
