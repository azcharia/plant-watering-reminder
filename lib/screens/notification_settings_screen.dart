import 'package:flutter/material.dart';
import 'package:plant_watering_reminder/services/smart_notification_service.dart';
import 'package:plant_watering_reminder/models/plant.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  final SmartNotificationService _notificationService =
      SmartNotificationService();
  late NotificationPreferences _preferences;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  void _loadPreferences() {
    setState(() {
      _preferences = _notificationService.preferences;
      _isLoading = false;
    });
  }

  Future<void> _savePreferences() async {
    await _notificationService.savePreferences(_preferences);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Notification settings saved!'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notification Settings'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        actions: [
          TextButton(
            onPressed: _savePreferences,
            child: const Text(
              'Save',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Enable/Disable Notifications
          Card(
            child: SwitchListTile(
              title: const Text('Enable Notifications'),
              subtitle: const Text(
                'Receive watering reminders for your plants',
              ),
              value: _preferences.enableNotifications,
              onChanged: (value) {
                setState(() {
                  _preferences = NotificationPreferences(
                    enableNotifications: value,
                    quietHoursStart: _preferences.quietHoursStart,
                    quietHoursEnd: _preferences.quietHoursEnd,
                    preferredHours: _preferences.preferredHours,
                    enableWeekendNotifications:
                        _preferences.enableWeekendNotifications,
                    snoozeMinutes: _preferences.snoozeMinutes,
                  );
                });
              },
              activeColor: Colors.green,
            ),
          ),

          const SizedBox(height: 16),

          // Quiet Hours Section
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Quiet Hours',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'No notifications will be sent during these hours',
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Start Time'),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<int>(
                                  value: _preferences.quietHoursStart,
                                  isExpanded: true,
                                  items: List.generate(24, (index) {
                                    return DropdownMenuItem(
                                      value: index,
                                      child: Text(
                                        '${index.toString().padLeft(2, '0')}:00',
                                      ),
                                    );
                                  }),
                                  onChanged: (value) {
                                    if (value != null) {
                                      setState(() {
                                        _preferences = NotificationPreferences(
                                          enableNotifications:
                                              _preferences.enableNotifications,
                                          quietHoursStart: value,
                                          quietHoursEnd:
                                              _preferences.quietHoursEnd,
                                          preferredHours:
                                              _preferences.preferredHours,
                                          enableWeekendNotifications:
                                              _preferences
                                                  .enableWeekendNotifications,
                                          snoozeMinutes:
                                              _preferences.snoozeMinutes,
                                        );
                                      });
                                    }
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('End Time'),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<int>(
                                  value: _preferences.quietHoursEnd,
                                  isExpanded: true,
                                  items: List.generate(24, (index) {
                                    return DropdownMenuItem(
                                      value: index,
                                      child: Text(
                                        '${index.toString().padLeft(2, '0')}:00',
                                      ),
                                    );
                                  }),
                                  onChanged: (value) {
                                    if (value != null) {
                                      setState(() {
                                        _preferences = NotificationPreferences(
                                          enableNotifications:
                                              _preferences.enableNotifications,
                                          quietHoursStart:
                                              _preferences.quietHoursStart,
                                          quietHoursEnd: value,
                                          preferredHours:
                                              _preferences.preferredHours,
                                          enableWeekendNotifications:
                                              _preferences
                                                  .enableWeekendNotifications,
                                          snoozeMinutes:
                                              _preferences.snoozeMinutes,
                                        );
                                      });
                                    }
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Preferred Hours Section
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Preferred Notification Hours',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Select your preferred hours for receiving notifications',
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: List.generate(24, (hour) {
                      final isSelected = _preferences.preferredHours.contains(
                        hour,
                      );
                      return FilterChip(
                        label: Text('${hour.toString().padLeft(2, '0')}:00'),
                        selected: isSelected,
                        onSelected: (selected) {
                          setState(() {
                            List<int> newPreferredHours = List.from(
                              _preferences.preferredHours,
                            );
                            if (selected) {
                              newPreferredHours.add(hour);
                            } else {
                              newPreferredHours.remove(hour);
                            }
                            newPreferredHours.sort();

                            _preferences = NotificationPreferences(
                              enableNotifications:
                                  _preferences.enableNotifications,
                              quietHoursStart: _preferences.quietHoursStart,
                              quietHoursEnd: _preferences.quietHoursEnd,
                              preferredHours: newPreferredHours,
                              enableWeekendNotifications:
                                  _preferences.enableWeekendNotifications,
                              snoozeMinutes: _preferences.snoozeMinutes,
                            );
                          });
                        },
                        selectedColor: Colors.green.withValues(alpha: 0.3),
                        checkmarkColor: Colors.green,
                      );
                    }),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Weekend Notifications
          Card(
            child: SwitchListTile(
              title: const Text('Weekend Notifications'),
              subtitle: const Text('Receive notifications on weekends'),
              value: _preferences.enableWeekendNotifications,
              onChanged: (value) {
                setState(() {
                  _preferences = NotificationPreferences(
                    enableNotifications: _preferences.enableNotifications,
                    quietHoursStart: _preferences.quietHoursStart,
                    quietHoursEnd: _preferences.quietHoursEnd,
                    preferredHours: _preferences.preferredHours,
                    enableWeekendNotifications: value,
                    snoozeMinutes: _preferences.snoozeMinutes,
                  );
                });
              },
              activeColor: Colors.green,
            ),
          ),

          const SizedBox(height: 16),

          // Snooze Duration
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Snooze Duration',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'How long to wait before sending a follow-up reminder',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<int>(
                    value: _preferences.snoozeMinutes,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      labelText: 'Snooze Duration',
                    ),
                    items: const [
                      DropdownMenuItem(value: 15, child: Text('15 minutes')),
                      DropdownMenuItem(value: 30, child: Text('30 minutes')),
                      DropdownMenuItem(value: 60, child: Text('1 hour')),
                      DropdownMenuItem(value: 120, child: Text('2 hours')),
                      DropdownMenuItem(value: 240, child: Text('4 hours')),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _preferences = NotificationPreferences(
                            enableNotifications:
                                _preferences.enableNotifications,
                            quietHoursStart: _preferences.quietHoursStart,
                            quietHoursEnd: _preferences.quietHoursEnd,
                            preferredHours: _preferences.preferredHours,
                            enableWeekendNotifications:
                                _preferences.enableWeekendNotifications,
                            snoozeMinutes: value,
                          );
                        });
                      }
                    },
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Test Notification Button
          ElevatedButton.icon(
            onPressed:
                _preferences.enableNotifications ? _sendTestNotification : null,
            icon: const Icon(Icons.notifications_active),
            label: const Text('Send Test Notification'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _sendTestNotification() async {
    // Create a test plant for notification
    final testTime = DateTime.now().add(const Duration(seconds: 5));

    // Create a test plant for notification
    final testPlant = Plant(
      id: 'test-plant',
      name: 'Test Plant',
      type: 'Test',
      lastWatered: DateTime.now().subtract(const Duration(days: 1)),
      wateringInterval: 1,
    );

    await _notificationService.scheduleSmartNotification(testPlant);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Test notification scheduled for 5 seconds from now!'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }
}
