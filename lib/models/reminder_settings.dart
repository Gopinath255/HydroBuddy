import 'package:flutter/material.dart';

enum VibrationStyle {
  gentleTap('Gentle Tap', [0, 200]),
  doublePulse('Double Pulse', [0, 250, 200, 250]),
  wave('Hydration Wave', [0, 150, 100, 250, 100, 400]),
  strongBuzz('Strong Alert', [0, 700, 300, 700]),
  thirtySecondsAlert('30-Second Alarm (Continuous Pulse)', []); // Populated dynamically

  final String title;
  final List<int> pattern;
  const VibrationStyle(this.title, this.pattern);

  List<int> get effectivePattern {
    if (this == VibrationStyle.thirtySecondsAlert) {
      // 30 seconds total: 20 repetitions of 1000ms buzz + 500ms pause = 30,000ms
      List<int> p = [0];
      for (int i = 0; i < 20; i++) {
        p.add(1000);
        p.add(500);
      }
      return p;
    }
    return pattern;
  }

  static VibrationStyle fromString(String? key) {
    return VibrationStyle.values.firstWhere(
      (e) => e.name == key,
      orElse: () => VibrationStyle.thirtySecondsAlert,
    );
  }
}

class ReminderSettings {
  final TimeOfDay startTime;
  final TimeOfDay endTime;
  final int intervalMinutes; // default: 60 (1 hour)
  final bool isEnabled;
  final VibrationStyle vibrationStyle;
  final bool soundEnabled;
  final int dailyGoalMl; // default: 2000 ml
  final int vibrationDurationSeconds; // 30 seconds

  const ReminderSettings({
    this.startTime = const TimeOfDay(hour: 8, minute: 0),
    this.endTime = const TimeOfDay(hour: 22, minute: 0),
    this.intervalMinutes = 60,
    this.isEnabled = true,
    this.vibrationStyle = VibrationStyle.thirtySecondsAlert,
    this.soundEnabled = false,
    this.dailyGoalMl = 2000,
    this.vibrationDurationSeconds = 30,
  });

  ReminderSettings copyWith({
    TimeOfDay? startTime,
    TimeOfDay? endTime,
    int? intervalMinutes,
    bool? isEnabled,
    VibrationStyle? vibrationStyle,
    bool? soundEnabled,
    int? dailyGoalMl,
    int? vibrationDurationSeconds,
  }) {
    return ReminderSettings(
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      intervalMinutes: intervalMinutes ?? this.intervalMinutes,
      isEnabled: isEnabled ?? this.isEnabled,
      vibrationStyle: vibrationStyle ?? this.vibrationStyle,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      dailyGoalMl: dailyGoalMl ?? this.dailyGoalMl,
      vibrationDurationSeconds: vibrationDurationSeconds ?? this.vibrationDurationSeconds,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'startHour': startTime.hour,
      'startMinute': startTime.minute,
      'endHour': endTime.hour,
      'endMinute': endTime.minute,
      'intervalMinutes': intervalMinutes,
      'isEnabled': isEnabled,
      'vibrationStyle': vibrationStyle.name,
      'soundEnabled': soundEnabled,
      'dailyGoalMl': dailyGoalMl,
      'vibrationDurationSeconds': vibrationDurationSeconds,
    };
  }

  factory ReminderSettings.fromJson(Map<String, dynamic> json) {
    return ReminderSettings(
      startTime: TimeOfDay(
        hour: json['startHour'] ?? 8,
        minute: json['startMinute'] ?? 0,
      ),
      endTime: TimeOfDay(
        hour: json['endHour'] ?? 22,
        minute: json['endMinute'] ?? 0,
      ),
      intervalMinutes: json['intervalMinutes'] ?? 60,
      isEnabled: json['isEnabled'] ?? true,
      vibrationStyle: VibrationStyle.fromString(json['vibrationStyle']),
      soundEnabled: json['soundEnabled'] ?? false,
      dailyGoalMl: json['dailyGoalMl'] ?? 2000,
      vibrationDurationSeconds: json['vibrationDurationSeconds'] ?? 30,
    );
  }
}
