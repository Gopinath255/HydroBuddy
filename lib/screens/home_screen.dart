import 'package:flutter/material.dart';
import '../models/reminder_settings.dart';
import '../services/notification_service.dart';
import '../services/storage_service.dart';
import '../widgets/water_progress_indicator.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  ReminderSettings _settings = const ReminderSettings();
  int _currentIntakeMl = 0;
  bool _isLoading = true;

  final NotificationService _notificationService = NotificationService();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
  if (mounted) {
    setState(() => _isLoading = true);
  }

  try {
    final settings = await StorageService.loadSettings();
    final intake = await StorageService.getTodayIntake();

    if (!mounted) return;

    // Show the home screen immediately
    setState(() {
      _settings = settings;
      _currentIntakeMl = intake;
      _isLoading = false;
    });

    // Schedule notifications separately
    try {
      await _notificationService.scheduleReminders(settings);
      debugPrint('[AquaVibe] Reminders scheduled successfully.');
    } catch (e, stackTrace) {
      debugPrint('[AquaVibe] Notification scheduling failed: $e');
      debugPrint('$stackTrace');
    }
  } catch (e, stackTrace) {
    debugPrint('[AquaVibe] Data loading failed: $e');

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }
}

  Future<void> _toggleReminders(bool value) async {
    final updated = _settings.copyWith(isEnabled: value);
    setState(() => _settings = updated);
    await StorageService.saveSettings(updated);
    await _notificationService.scheduleReminders(updated);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            value
                ? 'Hourly vibration reminders activated (8 AM - 10 PM)!'
                : 'Reminders paused.',
          ),
          backgroundColor: value ? const Color(0xFF0288D1) : Colors.grey.shade700,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _addWater(int amountMl) async {
    final updated = await StorageService.addIntake(amountMl);
    setState(() {
      _currentIntakeMl = updated;
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Added +$amountMl ml of water! Good job 💧'),
          duration: const Duration(milliseconds: 1200),
          backgroundColor: const Color(0xFF0288D1),
        ),
      );
    }
  }

  Future<void> _resetWater() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset Today\'s Intake?'),
        content: const Text('This will reset your intake counter to 0 ml.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reset', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await StorageService.resetTodayIntake();
      setState(() {
        _currentIntakeMl = 0;
      });
    }
  }

  void _start30SecondTest() {
    _notificationService.testVibration(_settings.vibrationStyle);

    int remainingSeconds = _settings.vibrationDurationSeconds;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            // Timer for the 30s countdown
            Future.delayed(const Duration(seconds: 1), () {
              if (ctx.mounted && remainingSeconds > 0) {
                setDialogState(() {
                  remainingSeconds--;
                });
                if (remainingSeconds == 0) {
                  _notificationService.stopVibration();
                  Navigator.of(ctx).pop();
                }
              }
            });

            final progress = remainingSeconds / _settings.vibrationDurationSeconds;

            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: const Row(
                children: [
                  Icon(Icons.vibration_rounded, color: Color(0xFF0288D1), size: 28),
                  SizedBox(width: 10),
                  Text('Vibrating for 30s'),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    '💧 Time to drink water! The phone will vibrate for 30 seconds unless stopped.',
                    style: TextStyle(fontSize: 14),
                  ),
                  const SizedBox(height: 18),
                  LinearProgressIndicator(
                    value: progress,
                    color: const Color(0xFF0288D1),
                    backgroundColor: const Color(0xFFE1F5FE),
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '$remainingSeconds seconds left',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ],
              ),
              actions: [
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0288D1),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.stop_circle_outlined),
                  label: const Text('Stop Vibration / Drank Water'),
                  onPressed: () {
                    _notificationService.stopVibration();
                    Navigator.of(ctx).pop();
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  String _formatTime(TimeOfDay tod) {
    final hour = tod.hourOfPeriod == 0 ? 12 : tod.hourOfPeriod;
    final minute = tod.minute.toString().padLeft(2, '0');
    final period = tod.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFF0288D1)),
        ),
      );
    }

    final nextReminder = _notificationService.getNextReminderText(_settings);

    return Scaffold(
      backgroundColor: const Color(0xFFF7FBFE),
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.water_drop_rounded, color: Colors.white),
            SizedBox(width: 8),
            Text(
              'AquaVibe Reminder',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Customize Schedule & Vibration',
            icon: const Icon(Icons.settings_outlined, color: Colors.white),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SettingsScreen(
                    currentSettings: _settings,
                    onSettingsUpdated: _loadData,
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadData,
          color: const Color(0xFF0288D1),
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            children: [
              // Reminder Status & Toggle Card
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: _settings.isEnabled
                                      ? const Color(0xFFE1F5FE)
                                      : Colors.grey.shade100,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.vibration_rounded,
                                  color: _settings.isEnabled
                                      ? const Color(0xFF0288D1)
                                      : Colors.grey,
                                  size: 26,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _settings.isEnabled
                                        ? 'Hourly Reminders Active'
                                        : 'Reminders Paused',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  Text(
                                    '${_formatTime(_settings.startTime)} - ${_formatTime(_settings.endTime)} (${_settings.intervalMinutes}m interval)',
                                    style: TextStyle(
                                      color: Colors.grey.shade600,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          Switch(
                            value: _settings.isEnabled,
                            activeColor: const Color(0xFF0288D1),
                            onChanged: _toggleReminders,
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.access_time_rounded,
                                size: 18,
                                color: Color(0xFF0288D1),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Next alert: $nextReminder',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                            ),
                            icon: const Icon(
                              Icons.play_circle_outline,
                              size: 18,
                              color: Color(0xFF0288D1),
                            ),
                            label: const Text(
                              'Test 30s Buzz',
                              style: TextStyle(
                                fontSize: 13,
                                color: Color(0xFF0288D1),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            onPressed: _start30SecondTest,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Circular Water Tracker
              WaterProgressIndicator(
                currentMl: _currentIntakeMl,
                goalMl: _settings.dailyGoalMl,
              ),

              const SizedBox(height: 28),

              // Quick Log Buttons
              const Text(
                'Quick Log Water Intake',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF01579B),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _addWater(250),
                      icon: const Icon(Icons.local_cafe_outlined),
                      label: const Text('+250 ml\n(1 Glass)', textAlign: TextAlign.center),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF0288D1),
                        elevation: 1,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: const BorderSide(color: Color(0xFFB3E5FC)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _addWater(500),
                      icon: const Icon(Icons.water_rounded),
                      label: const Text('+500 ml\n(1 Bottle)', textAlign: TextAlign.center),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0288D1),
                        foregroundColor: Colors.white,
                        elevation: 2,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton.icon(
                    onPressed: _resetWater,
                    icon: const Icon(Icons.refresh_rounded, size: 18, color: Colors.grey),
                    label: const Text(
                      'Reset today\'s intake',
                      style: TextStyle(color: Colors.grey, fontSize: 13),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Tip Banner
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFE1F5FE),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFB3E5FC)),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.lightbulb_outline_rounded,
                      color: Color(0xFF0288D1),
                      size: 22,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Drink water regularly between 8 AM and 10 PM. Staying hydrated improves focus, energy, and overall health!',
                        style: TextStyle(
                          color: Color(0xFF01579B),
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
