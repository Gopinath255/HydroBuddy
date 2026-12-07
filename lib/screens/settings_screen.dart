import 'package:flutter/material.dart';
import '../models/reminder_settings.dart';
import '../services/notification_service.dart';
import '../services/storage_service.dart';

class SettingsScreen extends StatefulWidget {
  final ReminderSettings currentSettings;
  final VoidCallback onSettingsUpdated;

  const SettingsScreen({
    super.key,
    required this.currentSettings,
    required this.onSettingsUpdated,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late ReminderSettings _settings;
  final NotificationService _notificationService = NotificationService();

  final List<int> _intervalOptions = [30, 45, 60, 90, 120];

  @override
  void initState() {
    super.initState();
    _settings = widget.currentSettings;
  }

  String _formatTime(TimeOfDay tod) {
    final hour = tod.hourOfPeriod == 0 ? 12 : tod.hourOfPeriod;
    final minute = tod.minute.toString().padLeft(2, '0');
    final period = tod.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  Future<void> _pickStartTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _settings.startTime,
      helpText: 'SELECT START TIME (e.g. 8:00 AM)',
    );
    if (picked != null) {
      setState(() {
        _settings = _settings.copyWith(startTime: picked);
      });
    }
  }

  Future<void> _pickEndTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _settings.endTime,
      helpText: 'SELECT END TIME (e.g. 10:00 PM)',
    );
    if (picked != null) {
      setState(() {
        _settings = _settings.copyWith(endTime: picked);
      });
    }
  }

  Future<void> _saveAndApply() async {
    await StorageService.saveSettings(_settings);
    await _notificationService.scheduleReminders(_settings);
    widget.onSettingsUpdated();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Settings saved! Hourly reminders updated.'),
          backgroundColor: Color(0xFF0288D1),
        ),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reminder Settings'),
        actions: [
          TextButton.icon(
            onPressed: _saveAndApply,
            icon: const Icon(Icons.check, color: Colors.white),
            label: const Text(
              'Save',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Section 1: Active Hours
          Card(
            elevation: 1,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.schedule_rounded, color: Color(0xFF0288D1)),
                      SizedBox(width: 8),
                      Text(
                        'Active Reminder Window',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Reminders vibrate only during this period (Default: 8 AM - 10 PM).',
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _pickStartTime,
                          icon: const Icon(Icons.wb_sunny_outlined),
                          label: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Start Time', style: TextStyle(fontSize: 11)),
                              Text(
                                _formatTime(_settings.startTime),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _pickEndTime,
                          icon: const Icon(Icons.nightlight_outlined),
                          label: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('End Time', style: TextStyle(fontSize: 11)),
                              Text(
                                _formatTime(_settings.endTime),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Section 2: Reminder Interval
          Card(
            elevation: 1,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.timer_outlined, color: Color(0xFF0288D1)),
                      SizedBox(width: 8),
                      Text(
                        'Reminder Frequency',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _intervalOptions.map((mins) {
                      final isSelected = _settings.intervalMinutes == mins;
                      final label = mins == 60
                          ? '1 Hour'
                          : mins == 90
                              ? '1.5 Hours'
                              : mins == 120
                                  ? '2 Hours'
                                  : '$mins Mins';
                      return ChoiceChip(
                        label: Text(label),
                        selected: isSelected,
                        selectedColor: const Color(0xFF0288D1),
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : Colors.black87,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                        onSelected: (selected) {
                          if (selected) {
                            setState(() {
                              _settings = _settings.copyWith(intervalMinutes: mins);
                            });
                          }
                        },
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Section 3: Vibration Patterns & Test Button
          Card(
            elevation: 1,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.vibration_rounded, color: Color(0xFF0288D1)),
                      SizedBox(width: 8),
                      Text(
                        'Vibration Pattern',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Select and preview how your phone will buzz when it is time to drink water.',
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 12),
                  ...VibrationStyle.values.map((style) {
                    final isSelected = _settings.vibrationStyle == style;
                    return Container(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFFE1F5FE) : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected ? const Color(0xFF0288D1) : Colors.grey.shade300,
                          width: isSelected ? 1.5 : 1.0,
                        ),
                      ),
                      child: ListTile(
                        title: Text(
                          style.title,
                          style: TextStyle(
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                            color: isSelected ? const Color(0xFF01579B) : Colors.black87,
                          ),
                        ),
                        leading: Radio<VibrationStyle>(
                          value: style,
                          groupValue: _settings.vibrationStyle,
                          activeColor: const Color(0xFF0288D1),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() {
                                _settings = _settings.copyWith(vibrationStyle: val);
                              });
                            }
                          },
                        ),
                        trailing: IconButton(
                          tooltip: 'Test this vibration',
                          icon: const Icon(Icons.play_circle_outline, color: Color(0xFF0288D1)),
                          onPressed: () => _notificationService.testVibration(style),
                        ),
                        onTap: () {
                          setState(() {
                            _settings = _settings.copyWith(vibrationStyle: style);
                          });
                        },
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Section 4: Daily Goal & Sound Options
          Card(
            elevation: 1,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Daily Goal Target',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        '${_settings.dailyGoalMl} ml',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0288D1),
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: _settings.dailyGoalMl.toDouble(),
                    min: 1000,
                    max: 4000,
                    divisions: 12,
                    activeColor: const Color(0xFF0288D1),
                    label: '${_settings.dailyGoalMl} ml',
                    onChanged: (val) {
                      setState(() {
                        _settings = _settings.copyWith(dailyGoalMl: val.toInt());
                      });
                    },
                  ),
                  const Divider(),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Sound with Vibration'),
                    subtitle: const Text('Play alert chime alongside vibration'),
                    value: _settings.soundEnabled,
                    activeColor: const Color(0xFF0288D1),
                    onChanged: (val) {
                      setState(() {
                        _settings = _settings.copyWith(soundEnabled: val);
                      });
                    },
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _saveAndApply,
            icon: const Icon(Icons.check_circle_outline),
            label: const Text('Save & Apply Settings'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0288D1),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
