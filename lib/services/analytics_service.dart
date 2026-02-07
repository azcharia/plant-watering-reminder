import 'package:plant_watering_reminder/models/plant.dart';
import 'package:plant_watering_reminder/models/care_event.dart';
import 'package:plant_watering_reminder/services/care_event_service.dart';
import 'package:plant_watering_reminder/services/plant_service.dart';
import 'package:plant_watering_reminder/services/logger_service.dart';

/// Analytics data models
class CareStatistics {
  final int totalPlants;
  final int totalCareEvents;
  final int currentStreak;
  final int longestStreak;
  final double averageHealthScore;
  final Map<String, int> careTypeBreakdown;
  final List<DailyActivity> weeklyActivity;
  final List<PlantPerformance> plantPerformance;
  final List<Achievement> achievements;

  CareStatistics({
    required this.totalPlants,
    required this.totalCareEvents,
    required this.currentStreak,
    required this.longestStreak,
    required this.averageHealthScore,
    required this.careTypeBreakdown,
    required this.weeklyActivity,
    required this.plantPerformance,
    required this.achievements,
  });
}

class DailyActivity {
  final DateTime date;
  final int eventCount;
  final List<String> eventTypes;

  DailyActivity({
    required this.date,
    required this.eventCount,
    required this.eventTypes,
  });
}

class PlantPerformance {
  final Plant plant;
  final int careEventCount;
  final double healthScore;
  final int daysWithoutCare;
  final DateTime lastCareDate;
  final String status; // 'excellent', 'good', 'needs_attention', 'critical'

  PlantPerformance({
    required this.plant,
    required this.careEventCount,
    required this.healthScore,
    required this.daysWithoutCare,
    required this.lastCareDate,
    required this.status,
  });
}

class Achievement {
  final String id;
  final String title;
  final String description;
  final String iconName;
  final DateTime unlockedDate;
  final bool isUnlocked;
  final int progress;
  final int target;

  Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.iconName,
    required this.unlockedDate,
    required this.isUnlocked,
    required this.progress,
    required this.target,
  });
}

class MonthlyTrend {
  final DateTime month;
  final int careEvents;
  final double averageHealthScore;
  final int plantsAdded;

  MonthlyTrend({
    required this.month,
    required this.careEvents,
    required this.averageHealthScore,
    required this.plantsAdded,
  });
}

/// Service for analyzing plant care data and generating insights
class AnalyticsService {
  final CareEventService _careEventService = CareEventService();
  final PlantService _plantService = PlantService();
  final LoggerService _logger = LoggerService();

  /// Get comprehensive care statistics
  Future<CareStatistics> getCareStatistics() async {
    try {
      _logger.info('Generating care statistics');

      final plants = await _plantService.getPlants();
      final allEvents = await _careEventService.getAllCareEvents();

      final totalPlants = plants.length;
      final totalCareEvents = allEvents.length;
      final currentStreak = _calculateCurrentStreak(allEvents);
      final longestStreak = _calculateLongestStreak(allEvents);
      final averageHealthScore = _calculateAverageHealthScore(plants);
      final careTypeBreakdown = _calculateCareTypeBreakdown(allEvents);
      final weeklyActivity = _calculateWeeklyActivity(allEvents);
      final plantPerformance = await _calculatePlantPerformance(
        plants,
        allEvents,
      );
      final achievements = await _calculateAchievements(
        plants,
        allEvents,
        currentStreak,
      );

      return CareStatistics(
        totalPlants: totalPlants,
        totalCareEvents: totalCareEvents,
        currentStreak: currentStreak,
        longestStreak: longestStreak,
        averageHealthScore: averageHealthScore,
        careTypeBreakdown: careTypeBreakdown,
        weeklyActivity: weeklyActivity,
        plantPerformance: plantPerformance,
        achievements: achievements,
      );
    } catch (e) {
      _logger.error('Error generating care statistics: $e');
      rethrow;
    }
  }

  /// Calculate current care streak (consecutive days with care events)
  int _calculateCurrentStreak(List<CareEvent> events) {
    if (events.isEmpty) return 0;

    final uniqueDays =
        events
            .map(
              (e) => DateTime(
                e.timestamp.year,
                e.timestamp.month,
                e.timestamp.day,
              ),
            )
            .toSet()
            .toList();
    uniqueDays.sort((a, b) => b.compareTo(a)); // Descending order

    int streak = 0;
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);

    for (int i = 0; i < uniqueDays.length; i++) {
      final expectedDate = todayDate.subtract(Duration(days: streak));
      if (uniqueDays[i] == expectedDate) {
        streak++;
      } else if (uniqueDays[i].isBefore(expectedDate)) {
        break;
      }
    }

    return streak;
  }

  /// Calculate longest care streak in history
  int _calculateLongestStreak(List<CareEvent> events) {
    if (events.isEmpty) return 0;

    final uniqueDays =
        events
            .map(
              (e) => DateTime(
                e.timestamp.year,
                e.timestamp.month,
                e.timestamp.day,
              ),
            )
            .toSet()
            .toList();
    uniqueDays.sort();

    int longestStreak = 1;
    int currentStreak = 1;

    for (int i = 1; i < uniqueDays.length; i++) {
      final daysDiff = uniqueDays[i].difference(uniqueDays[i - 1]).inDays;
      if (daysDiff == 1) {
        currentStreak++;
        longestStreak =
            longestStreak > currentStreak ? longestStreak : currentStreak;
      } else {
        currentStreak = 1;
      }
    }

    return longestStreak;
  }

  /// Calculate average health score across all plants
  double _calculateAverageHealthScore(List<Plant> plants) {
    if (plants.isEmpty) return 0.0;

    // For now, return a placeholder. In a real implementation,
    // this would integrate with the AI health scoring system
    return 75.0; // Placeholder average health score
  }

  /// Break down care events by type
  Map<String, int> _calculateCareTypeBreakdown(List<CareEvent> events) {
    final breakdown = <String, int>{};
    for (final event in events) {
      breakdown[event.type] = (breakdown[event.type] ?? 0) + 1;
    }
    return breakdown;
  }

  /// Calculate daily activity for the past week
  List<DailyActivity> _calculateWeeklyActivity(List<CareEvent> events) {
    final weeklyActivity = <DailyActivity>[];
    final today = DateTime.now();

    for (int i = 6; i >= 0; i--) {
      final date = DateTime(
        today.year,
        today.month,
        today.day,
      ).subtract(Duration(days: i));
      final dayEvents =
          events.where((e) {
            final eventDate = DateTime(
              e.timestamp.year,
              e.timestamp.month,
              e.timestamp.day,
            );
            return eventDate == date;
          }).toList();

      final eventTypes = dayEvents.map((e) => e.type).toSet().toList();

      weeklyActivity.add(
        DailyActivity(
          date: date,
          eventCount: dayEvents.length,
          eventTypes: eventTypes,
        ),
      );
    }

    return weeklyActivity;
  }

  /// Calculate performance metrics for each plant
  Future<List<PlantPerformance>> _calculatePlantPerformance(
    List<Plant> plants,
    List<CareEvent> allEvents,
  ) async {
    final performance = <PlantPerformance>[];

    for (final plant in plants) {
      final plantEvents =
          allEvents.where((e) => e.plantId == plant.id).toList();
      final careEventCount = plantEvents.length;

      final lastCareEvent =
          plantEvents.isNotEmpty
              ? plantEvents.reduce(
                (a, b) => a.timestamp.isAfter(b.timestamp) ? a : b,
              )
              : null;

      final lastCareDate = lastCareEvent?.timestamp ?? plant.lastWatered;
      final daysWithoutCare = DateTime.now().difference(lastCareDate).inDays;

      // Calculate health score (placeholder for now)
      final healthScore = _calculatePlantHealthScore(
        plant,
        plantEvents,
        daysWithoutCare,
      );

      // Determine status based on health score and days without care
      String status;
      if (healthScore >= 80 && daysWithoutCare <= 2) {
        status = 'excellent';
      } else if (healthScore >= 60 && daysWithoutCare <= 5) {
        status = 'good';
      } else if (healthScore >= 40 && daysWithoutCare <= 10) {
        status = 'needs_attention';
      } else {
        status = 'critical';
      }

      performance.add(
        PlantPerformance(
          plant: plant,
          careEventCount: careEventCount,
          healthScore: healthScore,
          daysWithoutCare: daysWithoutCare,
          lastCareDate: lastCareDate,
          status: status,
        ),
      );
    }

    return performance;
  }

  /// Calculate health score for a specific plant
  double _calculatePlantHealthScore(
    Plant plant,
    List<CareEvent> events,
    int daysWithoutCare,
  ) {
    double score = 100.0;

    // Reduce score based on days without care
    if (daysWithoutCare > 0) {
      score -= (daysWithoutCare * 5).clamp(0, 50);
    }

    // Increase score based on recent care frequency
    final recentEvents =
        events
            .where((e) => DateTime.now().difference(e.timestamp).inDays <= 30)
            .length;

    if (recentEvents > 10) {
      score += 10;
    } else if (recentEvents > 5) {
      score += 5;
    }

    return score.clamp(0, 100);
  }

  /// Calculate achievements based on user activity
  Future<List<Achievement>> _calculateAchievements(
    List<Plant> plants,
    List<CareEvent> events,
    int currentStreak,
  ) async {
    final achievements = <Achievement>[];
    final now = DateTime.now();

    // First Plant Achievement
    achievements.add(
      Achievement(
        id: 'first_plant',
        title: 'Green Thumb Beginner',
        description: 'Add your first plant',
        iconName: 'eco',
        unlockedDate: plants.isNotEmpty ? plants.first.createdAt : now,
        isUnlocked: plants.isNotEmpty,
        progress: plants.isNotEmpty ? 1 : 0,
        target: 1,
      ),
    );

    // Plant Collection Achievements
    achievements.add(
      Achievement(
        id: 'plant_collector',
        title: 'Plant Collector',
        description: 'Own 5 plants',
        iconName: 'local_florist',
        unlockedDate: plants.length >= 5 ? now : now,
        isUnlocked: plants.length >= 5,
        progress: plants.length,
        target: 5,
      ),
    );

    achievements.add(
      Achievement(
        id: 'plant_master',
        title: 'Plant Master',
        description: 'Own 10 plants',
        iconName: 'park',
        unlockedDate: plants.length >= 10 ? now : now,
        isUnlocked: plants.length >= 10,
        progress: plants.length,
        target: 10,
      ),
    );

    // Care Streak Achievements
    achievements.add(
      Achievement(
        id: 'consistent_carer',
        title: 'Consistent Carer',
        description: 'Maintain a 7-day care streak',
        iconName: 'local_fire_department',
        unlockedDate: currentStreak >= 7 ? now : now,
        isUnlocked: currentStreak >= 7,
        progress: currentStreak,
        target: 7,
      ),
    );

    achievements.add(
      Achievement(
        id: 'dedication_master',
        title: 'Dedication Master',
        description: 'Maintain a 30-day care streak',
        iconName: 'emoji_events',
        unlockedDate: currentStreak >= 30 ? now : now,
        isUnlocked: currentStreak >= 30,
        progress: currentStreak,
        target: 30,
      ),
    );

    // Care Event Achievements
    final totalEvents = events.length;
    achievements.add(
      Achievement(
        id: 'care_enthusiast',
        title: 'Care Enthusiast',
        description: 'Complete 50 care actions',
        iconName: 'favorite',
        unlockedDate: totalEvents >= 50 ? now : now,
        isUnlocked: totalEvents >= 50,
        progress: totalEvents,
        target: 50,
      ),
    );

    achievements.add(
      Achievement(
        id: 'plant_whisperer',
        title: 'Plant Whisperer',
        description: 'Complete 100 care actions',
        iconName: 'psychology',
        unlockedDate: totalEvents >= 100 ? now : now,
        isUnlocked: totalEvents >= 100,
        progress: totalEvents,
        target: 100,
      ),
    );

    return achievements;
  }

  /// Get monthly trends for the past 6 months
  Future<List<MonthlyTrend>> getMonthlyTrends() async {
    try {
      _logger.info('Calculating monthly trends');

      final events = await _careEventService.getAllCareEvents();
      final plants = await _plantService.getPlants();
      final trends = <MonthlyTrend>[];

      final now = DateTime.now();

      for (int i = 5; i >= 0; i--) {
        final month = DateTime(now.year, now.month - i, 1);
        final nextMonth = DateTime(now.year, now.month - i + 1, 1);

        final monthEvents =
            events
                .where(
                  (e) =>
                      e.timestamp.isAfter(month) &&
                      e.timestamp.isBefore(nextMonth),
                )
                .toList();

        final plantsAddedInMonth =
            plants
                .where(
                  (p) =>
                      p.createdAt.isAfter(month) &&
                      p.createdAt.isBefore(nextMonth),
                )
                .length;

        trends.add(
          MonthlyTrend(
            month: month,
            careEvents: monthEvents.length,
            averageHealthScore: 75.0, // Placeholder
            plantsAdded: plantsAddedInMonth,
          ),
        );
      }

      return trends;
    } catch (e) {
      _logger.error('Error calculating monthly trends: $e');
      return [];
    }
  }

  /// Get care frequency recommendations
  Future<Map<String, dynamic>> getCareRecommendations() async {
    try {
      final plants = await _plantService.getPlants();
      final events = await _careEventService.getAllCareEvents();

      final recommendations = <String, dynamic>{};

      // Calculate average days between watering for each plant
      for (final plant in plants) {
        final plantEvents =
            events
                .where((e) => e.plantId == plant.id && e.type == 'Watered')
                .toList();

        if (plantEvents.length >= 2) {
          plantEvents.sort((a, b) => a.timestamp.compareTo(b.timestamp));

          int totalDays = 0;
          for (int i = 1; i < plantEvents.length; i++) {
            totalDays +=
                plantEvents[i].timestamp
                    .difference(plantEvents[i - 1].timestamp)
                    .inDays;
          }

          final averageDays = totalDays / (plantEvents.length - 1);
          recommendations[plant.id] = {
            'plantName': plant.name,
            'recommendedInterval': averageDays.round(),
            'currentInterval': plant.wateringInterval ?? 7,
            'needsAdjustment':
                (averageDays - (plant.wateringInterval ?? 7)).abs() > 2,
          };
        }
      }

      return recommendations;
    } catch (e) {
      _logger.error('Error generating care recommendations: $e');
      return {};
    }
  }
}
