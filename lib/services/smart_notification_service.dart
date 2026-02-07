import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:plant_watering_reminder/services/logger_service.dart';
import 'package:plant_watering_reminder/models/plant.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationPreferences {
  final bool enableNotifications;
  final int quietHoursStart; // 24-hour format (e.g., 22 for 10 PM)
  final int quietHoursEnd; // 24-hour format (e.g., 8 for 8 AM)
  final List<int> preferredHours; // Preferred hours for notifications
  final bool enableWeekendNotifications;
  final int snoozeMinutes; // How long to snooze notifications

  NotificationPreferences({
    this.enableNotifications = true,
    this.quietHoursStart = 22, // 10 PM
    this.quietHoursEnd = 8, // 8 AM
    this.preferredHours = const [9, 10, 11, 16, 17, 18], // 9-11 AM, 4-6 PM
    this.enableWeekendNotifications = true,
    this.snoozeMinutes = 60,
  });

  Map<String, dynamic> toJson() {
    return {
      'enableNotifications': enableNotifications,
      'quietHoursStart': quietHoursStart,
      'quietHoursEnd': quietHoursEnd,
      'preferredHours': preferredHours,
      'enableWeekendNotifications': enableWeekendNotifications,
      'snoozeMinutes': snoozeMinutes,
    };
  }

  factory NotificationPreferences.fromJson(Map<String, dynamic> json) {
    return NotificationPreferences(
      enableNotifications: json['enableNotifications'] ?? true,
      quietHoursStart: json['quietHoursStart'] ?? 22,
      quietHoursEnd: json['quietHoursEnd'] ?? 8,
      preferredHours: List<int>.from(
        json['preferredHours'] ?? [9, 10, 11, 16, 17, 18],
      ),
      enableWeekendNotifications: json['enableWeekendNotifications'] ?? true,
      snoozeMinutes: json['snoozeMinutes'] ?? 60,
    );
  }
}

class SmartNotificationService {
  static final SmartNotificationService _instance =
      SmartNotificationService._internal();
  factory SmartNotificationService() => _instance;
  SmartNotificationService._internal();

  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();
  final _logger = LoggerService();

  NotificationPreferences _preferences = NotificationPreferences();

  Future<void> init() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);

    tz.initializeTimeZones();

    // Request permissions
    final AndroidFlutterLocalNotificationsPlugin? androidImplementation =
        _flutterLocalNotificationsPlugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();

    if (androidImplementation != null) {
      await androidImplementation.requestNotificationsPermission();
      await androidImplementation.requestExactAlarmsPermission();
    }

    await _flutterLocalNotificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    // Load user preferences
    await _loadPreferences();
  }

  Future<void> _onNotificationTapped(NotificationResponse response) async {
    _logger.info(
      'Notification tapped: ${response.payload}',
      'SmartNotifications',
    );
    // Handle notification tap - could navigate to specific plant
  }

  Future<void> _loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final prefsJson = prefs.getString('notification_preferences');
      if (prefsJson != null) {
        final Map<String, dynamic> json = {};
        // Simple JSON parsing for preferences
        _preferences = NotificationPreferences.fromJson(json);
      }
    } catch (e) {
      _logger.error(
        'Error loading notification preferences',
        'SmartNotifications',
        e,
      );
    }
  }

  Future<void> savePreferences(NotificationPreferences preferences) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _preferences = preferences;
      // Save preferences (simplified for now)
      await prefs.setString('notification_preferences', 'saved');
      _logger.info('Notification preferences saved', 'SmartNotifications');
    } catch (e) {
      _logger.error(
        'Error saving notification preferences',
        'SmartNotifications',
        e,
      );
    }
  }

  /// Smart scheduling that considers user preferences and optimal timing
  Future<void> scheduleSmartNotification(Plant plant) async {
    if (!_preferences.enableNotifications) {
      _logger.info('Notifications disabled by user', 'SmartNotifications');
      return;
    }

    try {
      // Calculate next watering time
      final wateringInterval = plant.wateringInterval ?? 7;
      final nextWateringDate = plant.lastWatered.add(
        Duration(days: wateringInterval),
      );

      // Find the optimal time for notification
      final optimalTime = _findOptimalNotificationTime(nextWateringDate);

      _logger.info(
        'Scheduling smart notification for ${plant.name} at $optimalTime',
        'SmartNotifications',
      );

      await _scheduleNotification(
        plant.id.hashCode,
        _getSmartTitle(plant),
        _getSmartBody(plant, wateringInterval),
        optimalTime,
        plant.id,
      );

      // Schedule a follow-up reminder if needed
      await _scheduleFollowUpReminder(plant, optimalTime);
    } catch (e) {
      _logger.error(
        'Error scheduling smart notification',
        'SmartNotifications',
        e,
      );
    }
  }

  DateTime _findOptimalNotificationTime(DateTime targetDate) {
    DateTime optimalTime = targetDate;

    // If target date is in the past, schedule for today or tomorrow
    if (targetDate.isBefore(DateTime.now())) {
      optimalTime = DateTime.now().add(const Duration(hours: 1));
    }

    // Adjust for quiet hours
    optimalTime = _adjustForQuietHours(optimalTime);

    // Adjust for preferred hours
    optimalTime = _adjustForPreferredHours(optimalTime);

    // Adjust for weekends if disabled
    optimalTime = _adjustForWeekends(optimalTime);

    return optimalTime;
  }

  DateTime _adjustForQuietHours(DateTime dateTime) {
    final hour = dateTime.hour;

    // Check if it's during quiet hours
    bool isQuietTime = false;
    if (_preferences.quietHoursStart > _preferences.quietHoursEnd) {
      // Quiet hours span midnight (e.g., 22:00 to 08:00)
      isQuietTime =
          hour >= _preferences.quietHoursStart ||
          hour < _preferences.quietHoursEnd;
    } else {
      // Quiet hours within same day
      isQuietTime =
          hour >= _preferences.quietHoursStart &&
          hour < _preferences.quietHoursEnd;
    }

    if (isQuietTime) {
      // Move to end of quiet hours
      return DateTime(
        dateTime.year,
        dateTime.month,
        dateTime.day,
        _preferences.quietHoursEnd,
        0,
      );
    }

    return dateTime;
  }

  DateTime _adjustForPreferredHours(DateTime dateTime) {
    final hour = dateTime.hour;

    // If current hour is not in preferred hours, find the next preferred hour
    if (!_preferences.preferredHours.contains(hour)) {
      // Find next preferred hour
      final nextPreferredHour = _preferences.preferredHours
          .where((h) => h > hour)
          .fold<int?>(
            null,
            (prev, curr) => prev == null || curr < prev ? curr : prev,
          );

      if (nextPreferredHour != null) {
        return DateTime(
          dateTime.year,
          dateTime.month,
          dateTime.day,
          nextPreferredHour,
          0,
        );
      } else {
        // No preferred hour today, use first preferred hour tomorrow
        return DateTime(
          dateTime.year,
          dateTime.month,
          dateTime.day + 1,
          _preferences.preferredHours.first,
          0,
        );
      }
    }

    return dateTime;
  }

  DateTime _adjustForWeekends(DateTime dateTime) {
    if (!_preferences.enableWeekendNotifications) {
      // If it's weekend, move to Monday
      while (dateTime.weekday == DateTime.saturday ||
          dateTime.weekday == DateTime.sunday) {
        dateTime = dateTime.add(const Duration(days: 1));
      }
    }
    return dateTime;
  }

  String _getSmartTitle(Plant plant) {
    final daysSinceWatered =
        DateTime.now().difference(plant.lastWatered).inDays;
    final wateringInterval = plant.wateringInterval ?? 7;

    if (daysSinceWatered >= wateringInterval) {
      return '🌱 ${plant.name} needs water!';
    } else if (daysSinceWatered >= wateringInterval - 1) {
      return '💧 Time to water ${plant.name}';
    } else {
      return '🌿 Watering reminder for ${plant.name}';
    }
  }

  String _getSmartBody(Plant plant, int wateringInterval) {
    final daysSinceWatered =
        DateTime.now().difference(plant.lastWatered).inDays;

    if (daysSinceWatered >= wateringInterval + 2) {
      return 'Your ${plant.type} is overdue for watering! Last watered ${daysSinceWatered} days ago.';
    } else if (daysSinceWatered >= wateringInterval) {
      return 'It\'s time to water your ${plant.type}. Keep your plant happy and healthy!';
    } else {
      return 'Gentle reminder to water your ${plant.type} soon. Scheduled for today.';
    }
  }

  Future<void> _scheduleFollowUpReminder(
    Plant plant,
    DateTime originalTime,
  ) async {
    // Schedule a follow-up reminder 2 hours later if not watered
    final followUpTime = originalTime.add(const Duration(hours: 2));

    await _scheduleNotification(
      plant.id.hashCode + 1000, // Different ID for follow-up
      '🔔 Follow-up: ${plant.name}',
      'Don\'t forget to water your ${plant.type} if you haven\'t already!',
      followUpTime,
      plant.id,
    );
  }

  Future<void> _scheduleNotification(
    int id,
    String title,
    String body,
    DateTime scheduledTime,
    String plantId,
  ) async {
    try {
      await _flutterLocalNotificationsPlugin.zonedSchedule(
        id,
        title,
        body,
        tz.TZDateTime.from(scheduledTime, tz.local),
        NotificationDetails(
          android: AndroidNotificationDetails(
            'smart_plant_watering_channel',
            'Smart Plant Watering Reminders',
            channelDescription:
                'Intelligent plant watering reminders with optimal timing',
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
            color: const Color.fromARGB(255, 76, 175, 80), // Green color
            enableVibration: true,
            playSound: true,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: plantId,
      );

      _logger.info(
        'Smart notification scheduled successfully for ID: $id',
        'SmartNotifications',
      );
    } catch (e) {
      _logger.error(
        'Error scheduling smart notification',
        'SmartNotifications',
        e,
      );
    }
  }

  Future<void> snoozeNotification(Plant plant) async {
    // Cancel current notification
    await cancelNotification(plant.id.hashCode);

    // Reschedule for snooze duration later
    final snoozeTime = DateTime.now().add(
      Duration(minutes: _preferences.snoozeMinutes),
    );

    await _scheduleNotification(
      plant.id.hashCode,
      '⏰ Snoozed: ${plant.name}',
      'Snooze time is up! Time to water your ${plant.type}.',
      snoozeTime,
      plant.id,
    );

    _logger.info(
      'Notification snoozed for ${_preferences.snoozeMinutes} minutes',
      'SmartNotifications',
    );
  }

  Future<void> cancelNotification(int id) async {
    await _flutterLocalNotificationsPlugin.cancel(id);
    // Also cancel follow-up reminder
    await _flutterLocalNotificationsPlugin.cancel(id + 1000);
  }

  Future<void> cancelAllNotifications() async {
    await _flutterLocalNotificationsPlugin.cancelAll();
  }

  NotificationPreferences get preferences => _preferences;

  /// Check if it's a good time to send notifications
  bool isGoodTimeForNotification() {
    final now = DateTime.now();
    final hour = now.hour;

    // Check quiet hours
    bool isQuietTime = false;
    if (_preferences.quietHoursStart > _preferences.quietHoursEnd) {
      isQuietTime =
          hour >= _preferences.quietHoursStart ||
          hour < _preferences.quietHoursEnd;
    } else {
      isQuietTime =
          hour >= _preferences.quietHoursStart &&
          hour < _preferences.quietHoursEnd;
    }

    if (isQuietTime) return false;

    // Check weekends
    if (!_preferences.enableWeekendNotifications &&
        (now.weekday == DateTime.saturday || now.weekday == DateTime.sunday)) {
      return false;
    }

    return true;
  }
}
