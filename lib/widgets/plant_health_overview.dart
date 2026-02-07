import 'package:flutter/material.dart';
import 'package:plant_watering_reminder/services/ai_plant_care_service.dart';
import 'package:plant_watering_reminder/models/plant.dart';

class PlantHealthOverview extends StatelessWidget {
  final List<Plant> plants;
  final Map<String, PlantHealthScore> healthScores;

  const PlantHealthOverview({
    super.key,
    required this.plants,
    required this.healthScores,
  });

  @override
  Widget build(BuildContext context) {
    if (plants.isEmpty) {
      return const SizedBox.shrink();
    }

    final stats = _calculateHealthStats();

    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.analytics, color: Colors.green),
                const SizedBox(width: 8),
                Text(
                  'Plant Health Overview',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildHealthStat(
                    context,
                    'Excellent',
                    stats['excellent']!,
                    const Color(0xFF4CAF50),
                    Icons.favorite,
                  ),
                ),
                Expanded(
                  child: _buildHealthStat(
                    context,
                    'Good',
                    stats['good']!,
                    const Color(0xFF8BC34A),
                    Icons.thumb_up,
                  ),
                ),
                Expanded(
                  child: _buildHealthStat(
                    context,
                    'Needs Care',
                    stats['needsCare']!,
                    const Color(0xFFFF9800),
                    Icons.warning_amber,
                  ),
                ),
              ],
            ),
            if (stats['needsCare']! > 0) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Colors.orange.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline,
                      color: Colors.orange,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${stats['needsCare']} plant${stats['needsCare']! > 1 ? 's' : ''} need${stats['needsCare']! > 1 ? '' : 's'} attention',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.orange,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHealthStat(
    BuildContext context,
    String label,
    int count,
    Color color,
    IconData icon,
  ) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(height: 8),
        Text(
          count.toString(),
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Map<String, int> _calculateHealthStats() {
    int excellent = 0;
    int good = 0;
    int needsCare = 0;

    for (final plant in plants) {
      final healthScore = healthScores[plant.id];
      if (healthScore != null) {
        switch (healthScore.status.toLowerCase()) {
          case 'excellent':
            excellent++;
            break;
          case 'good':
            good++;
            break;
          case 'fair':
          case 'poor':
          case 'critical':
            needsCare++;
            break;
        }
      }
    }

    return {'excellent': excellent, 'good': good, 'needsCare': needsCare};
  }
}
