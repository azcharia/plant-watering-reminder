import 'package:flutter/material.dart';
import 'package:plant_watering_reminder/services/ai_plant_care_service.dart';
import 'package:plant_watering_reminder/models/plant.dart';

class PlantHealthIndicator extends StatelessWidget {
  final PlantHealthScore? healthScore;
  final Plant plant;
  final bool showDetails;
  final double size;

  const PlantHealthIndicator({
    super.key,
    required this.healthScore,
    required this.plant,
    this.showDetails = true,
    this.size = 60.0,
  });

  @override
  Widget build(BuildContext context) {
    if (healthScore == null) {
      return _buildUnknownHealthIndicator(context);
    }

    return showDetails
        ? _buildDetailedHealthIndicator(context, healthScore!)
        : _buildCompactHealthIndicator(context, healthScore!);
  }

  Widget _buildDetailedHealthIndicator(
    BuildContext context,
    PlantHealthScore score,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _getHealthColor(score.status).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _getHealthColor(score.status).withValues(alpha: 0.3),
          width: 2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _buildHealthIcon(score),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Plant Health',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: Colors.grey[600],
                      ),
                    ),
                    Text(
                      _formatHealthStatus(score.status),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: _getHealthColor(score.status),
                      ),
                    ),
                  ],
                ),
              ),
              _buildHealthScoreBadge(score),
            ],
          ),
          const SizedBox(height: 12),
          _buildHealthProgressBar(score),
          const SizedBox(height: 8),
          _buildHealthFactors(context, score),
        ],
      ),
    );
  }

  Widget _buildCompactHealthIndicator(
    BuildContext context,
    PlantHealthScore score,
  ) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: _getHealthColor(score.status),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: _getHealthColor(score.status).withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Circular progress indicator
          SizedBox(
            width: size - 8,
            height: size - 8,
            child: CircularProgressIndicator(
              value: score.score,
              strokeWidth: 3,
              backgroundColor: Colors.white.withValues(alpha: 0.3),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
          // Health icon
          Icon(
            _getHealthIcon(score.status),
            color: Colors.white,
            size: size * 0.4,
          ),
          // Score percentage
          Positioned(
            bottom: 2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${(score.score * 100).round()}%',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: size * 0.15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUnknownHealthIndicator(BuildContext context) {
    return Container(
      width: showDetails ? double.infinity : size,
      height: showDetails ? null : size,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(showDetails ? 12 : size / 2),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.3)),
      ),
      child:
          showDetails
              ? Row(
                children: [
                  const Icon(Icons.help_outline, color: Colors.grey),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Plant Health',
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(color: Colors.grey[600]),
                        ),
                        const Text(
                          'Analyzing...',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              )
              : const Icon(Icons.help_outline, color: Colors.grey),
    );
  }

  Widget _buildHealthIcon(PlantHealthScore score) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: _getHealthColor(score.status),
        shape: BoxShape.circle,
      ),
      child: Icon(_getHealthIcon(score.status), color: Colors.white, size: 24),
    );
  }

  Widget _buildHealthScoreBadge(PlantHealthScore score) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: _getHealthColor(score.status),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        '${(score.score * 100).round()}%',
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
      ),
    );
  }

  Widget _buildHealthProgressBar(PlantHealthScore score) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Health Score',
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
            Text(
              '${(score.score * 100).round()}/100',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: _getHealthColor(score.status),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        LinearProgressIndicator(
          value: score.score,
          backgroundColor: Colors.grey.withValues(alpha: 0.3),
          valueColor: AlwaysStoppedAnimation<Color>(
            _getHealthColor(score.status),
          ),
          minHeight: 6,
        ),
      ],
    );
  }

  Widget _buildHealthFactors(BuildContext context, PlantHealthScore score) {
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children:
          score.factors
              .take(3)
              .map(
                (factor) => Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _getHealthColor(score.status).withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    factor,
                    style: TextStyle(
                      fontSize: 10,
                      color: _getHealthColor(score.status),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              )
              .toList(),
    );
  }

  Color _getHealthColor(String status) {
    switch (status.toLowerCase()) {
      case 'excellent':
        return const Color(0xFF4CAF50); // Green
      case 'good':
        return const Color(0xFF8BC34A); // Light Green
      case 'fair':
        return const Color(0xFFFF9800); // Orange
      case 'poor':
        return const Color(0xFFFF5722); // Deep Orange
      case 'critical':
        return const Color(0xFFF44336); // Red
      default:
        return Colors.grey;
    }
  }

  IconData _getHealthIcon(String status) {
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
}

/// Quick health status badge for plant cards
class PlantHealthBadge extends StatelessWidget {
  final PlantHealthScore? healthScore;
  final Plant plant;

  const PlantHealthBadge({
    super.key,
    required this.healthScore,
    required this.plant,
  });

  @override
  Widget build(BuildContext context) {
    if (healthScore == null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.grey.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.help_outline, color: Colors.white, size: 12),
            SizedBox(width: 4),
            Text(
              'Analyzing',
              style: TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      );
    }

    final color = _getHealthColor(healthScore!.status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _getHealthIcon(healthScore!.status),
            color: Colors.white,
            size: 12,
          ),
          const SizedBox(width: 4),
          Text(
            '${(healthScore!.score * 100).round()}%',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Color _getHealthColor(String status) {
    switch (status.toLowerCase()) {
      case 'excellent':
        return const Color(0xFF4CAF50);
      case 'good':
        return const Color(0xFF8BC34A);
      case 'fair':
        return const Color(0xFFFF9800);
      case 'poor':
        return const Color(0xFFFF5722);
      case 'critical':
        return const Color(0xFFF44336);
      default:
        return Colors.grey;
    }
  }

  IconData _getHealthIcon(String status) {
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
}
