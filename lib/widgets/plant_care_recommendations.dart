import 'package:flutter/material.dart';
import 'package:plant_watering_reminder/services/ai_plant_care_service.dart';

class PlantCareRecommendationsWidget extends StatelessWidget {
  final List<PlantCareRecommendation> recommendations;
  final PlantHealthScore? healthScore;

  const PlantCareRecommendationsWidget({
    super.key,
    required this.recommendations,
    this.healthScore,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.psychology, color: Colors.green),
                const SizedBox(width: 8),
                Text(
                  'AI Care Assistant',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Health Score Section
            if (healthScore != null) ...[
              _buildHealthScoreSection(context, healthScore!),
              const SizedBox(height: 16),
            ],

            // Recommendations Section
            if (recommendations.isNotEmpty) ...[
              Text(
                'Recommendations',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              ...recommendations.map(
                (rec) => _buildRecommendationItem(context, rec),
              ),
            ] else ...[
              const Center(
                child: Text(
                  'No recommendations available at this time.',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHealthScoreSection(
    BuildContext context,
    PlantHealthScore score,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _getHealthScoreColor(score.status).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: _getHealthScoreColor(score.status).withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _getHealthScoreIcon(score.status),
                color: _getHealthScoreColor(score.status),
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Plant Health: ${_formatHealthStatus(score.status)}',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: _getHealthScoreColor(score.status),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _getHealthScoreColor(score.status),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${(score.score * 100).round()}%',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: score.score,
            backgroundColor: Colors.grey.withValues(alpha: 0.3),
            valueColor: AlwaysStoppedAnimation<Color>(
              _getHealthScoreColor(score.status),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children:
                score.factors
                    .map(
                      (factor) => Chip(
                        label: Text(
                          factor,
                          style: const TextStyle(fontSize: 11),
                        ),
                        backgroundColor: Colors.grey.withValues(alpha: 0.1),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    )
                    .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendationItem(
    BuildContext context,
    PlantCareRecommendation recommendation,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _getCategoryColor(
          recommendation.category,
        ).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: _getCategoryColor(
            recommendation.category,
          ).withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: _getCategoryColor(recommendation.category),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(
              _getCategoryIcon(recommendation.category),
              color: Colors.white,
              size: 16,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      _formatCategory(recommendation.category),
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: _getCategoryColor(recommendation.category),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ...List.generate(
                      recommendation.priority,
                      (index) => Icon(
                        Icons.priority_high,
                        size: 12,
                        color:
                            recommendation.priority >= 4
                                ? Colors.red
                                : Colors.orange,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  recommendation.recommendation,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _getHealthScoreColor(String status) {
    switch (status.toLowerCase()) {
      case 'excellent':
        return Colors.green;
      case 'good':
        return Colors.lightGreen;
      case 'fair':
        return Colors.orange;
      case 'poor':
        return Colors.deepOrange;
      case 'critical':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  IconData _getHealthScoreIcon(String status) {
    switch (status.toLowerCase()) {
      case 'excellent':
        return Icons.favorite;
      case 'good':
        return Icons.thumb_up;
      case 'fair':
        return Icons.warning_amber;
      case 'poor':
        return Icons.error_outline;
      case 'critical':
        return Icons.dangerous;
      default:
        return Icons.help_outline;
    }
  }

  String _formatHealthStatus(String status) {
    return status.substring(0, 1).toUpperCase() + status.substring(1);
  }

  Color _getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'watering':
        return Colors.blue;
      case 'health':
        return Colors.green;
      case 'seasonal':
        return Colors.orange;
      case 'problem':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  IconData _getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'watering':
        return Icons.water_drop;
      case 'health':
        return Icons.local_hospital;
      case 'seasonal':
        return Icons.wb_sunny;
      case 'problem':
        return Icons.bug_report;
      default:
        return Icons.info;
    }
  }

  String _formatCategory(String category) {
    return category.substring(0, 1).toUpperCase() + category.substring(1);
  }
}
