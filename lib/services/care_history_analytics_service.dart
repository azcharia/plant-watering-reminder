import '../services/logger_service.dart';
import '../services/offline_database_service.dart';
import '../models/care_event.dart';
import '../models/plant.dart';

/// Data model for care history chart points
class CareHistoryPoint {
  final DateTime date;
  final int careCount;
  final List<String> careTypes;

  CareHistoryPoint({
    required this.date,
    required this.careCount,
    required this.careTypes,
  });
}

/// Data model for growth tracking
class GrowthTrackingData {
  final DateTime date;
  final double healthScore;
  final int daysSinceLastCare;
  final String careType;

  GrowthTrackingData({
    required this.date,
    required this.healthScore,
    required this.daysSinceLastCare,
    required this.careType,
  });
}

/// Data model for care achievements
class CareAchievement {
  final String id;
  final String title;
  final String description;
  final String icon;
  final bool isUnlocked;
  final DateTime? unlockedDate;
  final int progress;
  final int target;

  CareAchievement({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.isUnlocked,
    this.unlockedDate,
    required this.progress,
    required this.target,
  });
}

/// Service for analyzing plant care history and generating insights
class CareHistoryAnalyticsService {
  static final CareHistoryAnalyticsService _instance =
      CareHistoryAnalyticsService._internal();
  factory CareHistoryAnalyticsService() => _instance;
  CareHistoryAnalyticsService._internal();

  final LoggerService _logger = LoggerService();
  final OfflineDatabaseService _dbService = OfflineDatabaseService();

  /// Gets comprehensive care analytics for a specific plant
  Future<Map<String, dynamic>> getPlantAnalytics(String plantId) async {
    try {
      _logger.info('Generating care analytics for plant: $plantId');

      final plant = await _dbService.getPlant(plantId);
      if (plant == null) {
        throw Exception('Plant not found: $plantId');
      }

      final careEvents = await _dbService.getCareEventsForPlant(plantId);

      return {
        'plantId': plantId,
        'plantName': plant.name,
        'totalCareEvents': careEvents.length,
        'lastCareDate':
            careEvents.isNotEmpty ? careEvents.first.timestamp : null,
        'careFrequency': _calculateCareFrequency(careEvents),
        'careTypes': _analyzeCareTypes(careEvents),
        'careHistory': await getCareHistoryChart(plantId),
        'growthTracking': await getGrowthTrackingData(plantId),
        'achievements': await getCareAchievements(plantId),
      };
    } catch (e) {
      _logger.error('Error generating plant analytics: $e');
      rethrow;
    }
  }

  /// Gets care history chart data for the past 30 days
  Future<List<CareHistoryPoint>> getCareHistoryChart(String plantId) async {
    try {
      final careEvents = await _dbService.getCareEventsForPlant(plantId);
      final now = DateTime.now();
      final thirtyDaysAgo = now.subtract(const Duration(days: 30));

      // Group events by date
      final Map<String, List<CareEvent>> eventsByDate = {};

      for (final event in careEvents) {
        if (event.timestamp.isAfter(thirtyDaysAgo)) {
          final dateKey =
              '${event.timestamp.year}-${event.timestamp.month}-${event.timestamp.day}';
          eventsByDate[dateKey] ??= [];
          eventsByDate[dateKey]!.add(event);
        }
      }

      // Create chart points for each day
      final List<CareHistoryPoint> chartPoints = [];
      for (int i = 0; i < 30; i++) {
        final date = now.subtract(Duration(days: i));
        final dateKey = '${date.year}-${date.month}-${date.day}';
        final dayEvents = eventsByDate[dateKey] ?? [];

        chartPoints.add(
          CareHistoryPoint(
            date: date,
            careCount: dayEvents.length,
            careTypes: dayEvents.map((e) => e.type).toSet().toList(),
          ),
        );
      }

      return chartPoints.reversed.toList();
    } catch (e) {
      _logger.error('Error generating care history chart: $e');
      return [];
    }
  }

  /// Gets growth tracking data showing health improvements over time
  Future<List<GrowthTrackingData>> getGrowthTrackingData(String plantId) async {
    try {
      final careEvents = await _dbService.getCareEventsForPlant(plantId);
      final now = DateTime.now();
      final ninetyDaysAgo = now.subtract(const Duration(days: 90));

      final List<GrowthTrackingData> growthData = [];

      // Sort events by date
      careEvents.sort((a, b) => a.timestamp.compareTo(b.timestamp));

      DateTime? lastCareDate;
      for (final event in careEvents) {
        if (event.timestamp.isAfter(ninetyDaysAgo)) {
          final daysSinceLastCare =
              lastCareDate != null
                  ? event.timestamp.difference(lastCareDate).inDays
                  : 0;

          // Calculate health score based on care frequency
          final healthScore = _calculateHealthScoreForDate(
            event.timestamp,
            daysSinceLastCare,
          );

          growthData.add(
            GrowthTrackingData(
              date: event.timestamp,
              healthScore: healthScore,
              daysSinceLastCare: daysSinceLastCare,
              careType: event.type,
            ),
          );

          lastCareDate = event.timestamp;
        }
      }

      return growthData;
    } catch (e) {
      _logger.error('Error generating growth tracking data: $e');
      return [];
    }
  }

  /// Gets care achievements for a plant
  Future<List<CareAchievement>> getCareAchievements(String plantId) async {
    try {
      final careEvents = await _dbService.getCareEventsForPlant(plantId);
      final plant = await _dbService.getPlant(plantId);

      if (plant == null) return [];

      final achievements = <CareAchievement>[];

      // Achievement: First Care
      achievements.add(
        CareAchievement(
          id: 'first_care',
          title: 'First Steps',
          description: 'Give your plant its first care',
          icon: '🌱',
          isUnlocked: careEvents.isNotEmpty,
          unlockedDate:
              careEvents.isNotEmpty ? careEvents.last.timestamp : null,
          progress: careEvents.isNotEmpty ? 1 : 0,
          target: 1,
        ),
      );

      // Achievement: Care Streak
      final currentStreak = _calculateCareStreak(careEvents);
      achievements.add(
        CareAchievement(
          id: 'care_streak_7',
          title: 'Dedicated Caregiver',
          description: 'Maintain a 7-day care streak',
          icon: '🔥',
          isUnlocked: currentStreak >= 7,
          unlockedDate: currentStreak >= 7 ? DateTime.now() : null,
          progress: currentStreak.clamp(0, 7),
          target: 7,
        ),
      );

      // Achievement: Care Variety
      final careTypes = careEvents.map((e) => e.type).toSet();
      achievements.add(
        CareAchievement(
          id: 'care_variety',
          title: 'Well-Rounded Care',
          description: 'Use 3 different types of care',
          icon: '🌈',
          isUnlocked: careTypes.length >= 3,
          unlockedDate: careTypes.length >= 3 ? DateTime.now() : null,
          progress: careTypes.length.clamp(0, 3),
          target: 3,
        ),
      );

      // Achievement: Long-term Care
      final daysSincePlantAdded =
          DateTime.now().difference(plant.createdAt).inDays;
      achievements.add(
        CareAchievement(
          id: 'long_term_care',
          title: 'Plant Parent',
          description: 'Care for your plant for 30 days',
          icon: '👨‍🌾',
          isUnlocked: daysSincePlantAdded >= 30,
          unlockedDate:
              daysSincePlantAdded >= 30
                  ? plant.createdAt.add(const Duration(days: 30))
                  : null,
          progress: daysSincePlantAdded.clamp(0, 30),
          target: 30,
        ),
      );

      // Achievement: Care Master
      achievements.add(
        CareAchievement(
          id: 'care_master',
          title: 'Care Master',
          description: 'Complete 50 care activities',
          icon: '🏆',
          isUnlocked: careEvents.length >= 50,
          unlockedDate: careEvents.length >= 50 ? DateTime.now() : null,
          progress: careEvents.length.clamp(0, 50),
          target: 50,
        ),
      );

      return achievements;
    } catch (e) {
      _logger.error('Error generating care achievements: $e');
      return [];
    }
  }

  /// Gets calendar data for care activities
  Future<Map<DateTime, List<CareEvent>>> getCareCalendarData(
    String plantId,
  ) async {
    try {
      final careEvents = await _dbService.getCareEventsForPlant(plantId);
      final Map<DateTime, List<CareEvent>> calendarData = {};

      for (final event in careEvents) {
        final dateKey = DateTime(
          event.timestamp.year,
          event.timestamp.month,
          event.timestamp.day,
        );

        calendarData[dateKey] ??= [];
        calendarData[dateKey]!.add(event);
      }

      return calendarData;
    } catch (e) {
      _logger.error('Error generating calendar data: $e');
      return {};
    }
  }

  /// Calculates care frequency (events per week)
  double _calculateCareFrequency(List<CareEvent> careEvents) {
    if (careEvents.isEmpty) return 0.0;

    final now = DateTime.now();
    final oneWeekAgo = now.subtract(const Duration(days: 7));
    final recentEvents =
        careEvents.where((event) => event.timestamp.isAfter(oneWeekAgo)).length;

    return recentEvents.toDouble();
  }

  /// Analyzes care types distribution
  Map<String, int> _analyzeCareTypes(List<CareEvent> careEvents) {
    final typeCount = <String, int>{};

    for (final event in careEvents) {
      final type = event.type;
      typeCount[type] = (typeCount[type] ?? 0) + 1;
    }

    return typeCount;
  }

  /// Calculates health score for a specific date
  double _calculateHealthScoreForDate(DateTime date, int daysSinceLastCare) {
    // Base health score starts at 100
    double healthScore = 100.0;

    // Reduce score based on days since last care
    if (daysSinceLastCare > 7) {
      healthScore -=
          (daysSinceLastCare - 7) * 5; // -5 points per day after 7 days
    }

    // Ensure score doesn't go below 0
    return healthScore.clamp(0.0, 100.0);
  }

  /// Calculates current care streak
  int _calculateCareStreak(List<CareEvent> careEvents) {
    if (careEvents.isEmpty) return 0;

    // Sort events by date (most recent first)
    final sortedEvents = List<CareEvent>.from(careEvents)
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

    int streak = 0;
    DateTime? lastDate;

    for (final event in sortedEvents) {
      final eventDate = DateTime(
        event.timestamp.year,
        event.timestamp.month,
        event.timestamp.day,
      );

      if (lastDate == null) {
        // First event
        streak = 1;
        lastDate = eventDate;
      } else {
        final daysDifference = lastDate.difference(eventDate).inDays;

        if (daysDifference == 1) {
          // Consecutive day
          streak++;
          lastDate = eventDate;
        } else if (daysDifference == 0) {
          // Same day, continue
          continue;
        } else {
          // Gap in streak, stop counting
          break;
        }
      }
    }

    return streak;
  }
}
