import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:plant_watering_reminder/models/plant.dart';
import 'package:plant_watering_reminder/models/care_event.dart';
import 'package:plant_watering_reminder/services/logger_service.dart';

class PlantCareRecommendation {
  final String plantId;
  final String plantName;
  final String recommendation;
  final String category; // 'watering', 'health', 'seasonal', 'problem'
  final int priority; // 1-5, 5 being most urgent
  final DateTime generatedAt;

  PlantCareRecommendation({
    required this.plantId,
    required this.plantName,
    required this.recommendation,
    required this.category,
    required this.priority,
    required this.generatedAt,
  });
}

class PlantHealthScore {
  final String plantId;
  final double score; // 0.0 to 1.0
  final String status; // 'excellent', 'good', 'fair', 'poor', 'critical'
  final List<String> factors; // What contributed to this score
  final DateTime calculatedAt;

  PlantHealthScore({
    required this.plantId,
    required this.score,
    required this.status,
    required this.factors,
    required this.calculatedAt,
  });
}

class AIPlantCareService {
  late final GenerativeModel _model;
  final _logger = LoggerService();

  AIPlantCareService() {
    _model = GenerativeModel(
      model: 'gemini-2.5-flash',
      apiKey: dotenv.env['GEMINI_API_KEY']!,
    );
  }

  /// Get comprehensive care recommendations for a plant
  Future<List<PlantCareRecommendation>> getPlantCareRecommendations(
    Plant plant,
    List<CareEvent> recentCareEvents,
  ) async {
    try {
      _logger.info(
        'Generating care recommendations for plant: ${plant.name}',
        'AIPlantCare',
      );

      final prompt = _buildCareRecommendationPrompt(plant, recentCareEvents);
      final content = [Content.text(prompt)];
      final response = await _model.generateContent(content);

      return _parseCareRecommendations(response.text ?? '', plant);
    } catch (e) {
      _logger.error('Error generating care recommendations', 'AIPlantCare', e);
      return [];
    }
  }

  /// Calculate plant health score based on care history
  Future<PlantHealthScore> calculatePlantHealthScore(
    Plant plant,
    List<CareEvent> careHistory,
  ) async {
    try {
      _logger.info(
        'Calculating health score for plant: ${plant.name}',
        'AIPlantCare',
      );

      final prompt = _buildHealthScorePrompt(plant, careHistory);
      final content = [Content.text(prompt)];
      final response = await _model.generateContent(content);

      return _parseHealthScore(response.text ?? '', plant);
    } catch (e) {
      _logger.error('Error calculating health score', 'AIPlantCare', e);
      return PlantHealthScore(
        plantId: plant.id,
        score: 0.5,
        status: 'unknown',
        factors: ['Unable to calculate due to error'],
        calculatedAt: DateTime.now(),
      );
    }
  }

  /// Get optimal watering interval recommendation
  Future<int?> getOptimalWateringInterval(
    Plant plant,
    List<CareEvent> careHistory,
  ) async {
    try {
      _logger.info(
        'Getting optimal watering interval for: ${plant.name}',
        'AIPlantCare',
      );

      final prompt = _buildWateringIntervalPrompt(plant, careHistory);
      final content = [Content.text(prompt)];
      final response = await _model.generateContent(content);

      return _parseWateringInterval(response.text ?? '');
    } catch (e) {
      _logger.error('Error getting watering interval', 'AIPlantCare', e);
      return null;
    }
  }

  /// Get seasonal care advice
  Future<String> getSeasonalCareAdvice(Plant plant) async {
    try {
      final currentSeason = _getCurrentSeason();
      _logger.info(
        'Getting seasonal care advice for: $plant.name ($currentSeason)',
        'AIPlantCare',
      );

      final prompt = '''
      Provide seasonal care advice for a $plant.type plant named "$plant.name" during $currentSeason.
      Focus on:
      - Watering adjustments for this season
      - Light requirements changes
      - Temperature considerations
      - Any special care needed
      
      Keep the advice practical and concise (2-3 sentences).
      ''';

      final content = [Content.text(prompt)];
      final response = await _model.generateContent(content);

      return response.text?.trim() ??
          'No seasonal advice available at this time.';
    } catch (e) {
      _logger.error('Error getting seasonal advice', 'AIPlantCare', e);
      return 'Unable to provide seasonal advice at this time.';
    }
  }

  String _buildCareRecommendationPrompt(
    Plant plant,
    List<CareEvent> recentEvents,
  ) {
    final daysSinceLastWatering =
        DateTime.now().difference(plant.lastWatered).inDays;
    final wateringInterval = plant.wateringInterval ?? 7;
    final recentEventsSummary = recentEvents
        .take(5)
        .map((e) => '${e.type} on ${e.timestamp.toString().split(' ')[0]}')
        .join(', ');

    return '''
    Analyze this plant and provide care recommendations:
    
    Plant Details:
    - Name: $plant.name
    - Type: $plant.type
    - Last watered: $daysSinceLastWatering days ago
    - Watering interval: $wateringInterval days
    - Recent care events: ${recentEventsSummary.isEmpty ? 'None' : recentEventsSummary}
    
    Provide 2-3 specific recommendations in this format:
    CATEGORY|PRIORITY|RECOMMENDATION
    
    Categories: watering, health, seasonal, problem
    Priority: 1-5 (5 most urgent)
    
    Example:
    watering|3|Your plant needs watering soon - it's been $daysSinceLastWatering days
    health|2|Consider checking for pests on the leaves
    ''';
  }

  String _buildHealthScorePrompt(Plant plant, List<CareEvent> careHistory) {
    final daysSinceLastWatering =
        DateTime.now().difference(plant.lastWatered).inDays;
    final wateringInterval = plant.wateringInterval ?? 7;
    final totalCareEvents = careHistory.length;
    final wateringEvents = careHistory.where((e) => e.type == 'watered').length;

    return '''
    Calculate a health score (0.0-1.0) for this plant:
    
    Plant: $plant.name ($plant.type)
    Days since last watering: $daysSinceLastWatering
    Expected watering interval: $wateringInterval days
    Total care events: $totalCareEvents
    Watering events: $wateringEvents
    
    Consider:
    - Watering consistency
    - Care frequency
    - Plant type requirements
    
    Respond in format:
    SCORE|STATUS|FACTOR1,FACTOR2,FACTOR3
    
    Status options: excellent, good, fair, poor, critical
    Example: 0.8|good|Regular watering,Good care frequency,Healthy schedule
    ''';
  }

  String _buildWateringIntervalPrompt(
    Plant plant,
    List<CareEvent> careHistory,
  ) {
    final currentSeason = _getCurrentSeason();

    return '''
    Recommend optimal watering interval in days for:
    Plant: $plant.name ($plant.type)
    Current season: $currentSeason
    Care history: ${careHistory.length} events
    
    Consider the plant type, season, and care patterns.
    Respond with only the number of days (e.g., "7").
    ''';
  }

  List<PlantCareRecommendation> _parseCareRecommendations(
    String response,
    Plant plant,
  ) {
    final recommendations = <PlantCareRecommendation>[];
    final lines = response.split('\n');

    for (final line in lines) {
      if (line.contains('|')) {
        final parts = line.split('|');
        if (parts.length >= 3) {
          recommendations.add(
            PlantCareRecommendation(
              plantId: plant.id,
              plantName: plant.name,
              category: parts[0].trim().toLowerCase(),
              priority: int.tryParse(parts[1].trim()) ?? 3,
              recommendation: parts[2].trim(),
              generatedAt: DateTime.now(),
            ),
          );
        }
      }
    }

    return recommendations;
  }

  PlantHealthScore _parseHealthScore(String response, Plant plant) {
    final parts = response.split('|');
    if (parts.length >= 3) {
      final score = double.tryParse(parts[0].trim()) ?? 0.5;
      final status = parts[1].trim().toLowerCase();
      final factors = parts[2].split(',').map((f) => f.trim()).toList();

      return PlantHealthScore(
        plantId: plant.id,
        score: score,
        status: status,
        factors: factors,
        calculatedAt: DateTime.now(),
      );
    }

    return PlantHealthScore(
      plantId: plant.id,
      score: 0.5,
      status: 'unknown',
      factors: ['Unable to parse health data'],
      calculatedAt: DateTime.now(),
    );
  }

  int? _parseWateringInterval(String response) {
    final match = RegExp(r'(\d+)').firstMatch(response.trim());
    return match != null ? int.tryParse(match.group(1)!) : null;
  }

  String _getCurrentSeason() {
    final month = DateTime.now().month;
    if (month >= 3 && month <= 5) return 'spring';
    if (month >= 6 && month <= 8) return 'summer';
    if (month >= 9 && month <= 11) return 'autumn';
    return 'winter';
  }
}
