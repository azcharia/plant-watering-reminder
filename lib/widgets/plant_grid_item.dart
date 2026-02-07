import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:plant_watering_reminder/models/plant.dart';
import 'package:plant_watering_reminder/screens/plant_detail_screen.dart';
import 'package:plant_watering_reminder/services/plant_service.dart';
import 'package:plant_watering_reminder/services/ai_plant_care_service.dart';
import 'package:plant_watering_reminder/widgets/plant_health_indicator.dart';
import 'package:plant_watering_reminder/utils/animation_utils.dart';

class PlantGridItem extends StatelessWidget {
  final Plant plant;
  final Future<void> Function() onDelete;
  final VoidCallback onShowTip;
  final PlantHealthScore? healthScore;
  final PlantService _plantService;

  PlantGridItem({
    super.key,
    required this.plant,
    required this.onDelete,
    required this.onShowTip,
    this.healthScore,
  }) : _plantService = PlantService();

  Widget _buildImageWidget() {
    if (plant.imageData != null) {
      // Show image from memory if available (newly taken/picked image)
      return Image.memory(
        Uint8List.fromList(plant.imageData!),
        fit: BoxFit.cover,
        width: double.infinity,
        errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
      );
    } else if (plant.localImagePath != null) {
      // Load image from local storage
      return FutureBuilder<Uint8List?>(
        future: _plantService.getPlantImage(plant.localImagePath),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return _buildPlaceholder();
          }
          return Image.memory(
            snapshot.data!,
            fit: BoxFit.cover,
            width: double.infinity,
            errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
          );
        },
      );
    }
    return _buildPlaceholder();
  }

  Widget _buildPlaceholder() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.image, size: 48),
          SizedBox(height: 8),
          Text('No image available'),
        ],
      ),
    );
  }

  String _getWateringStatus() {
    final now = DateTime.now();
    final difference = now.difference(plant.lastWatered);
    final interval = plant.wateringInterval ?? 7;

    if (difference.inDays == 0) {
      return 'Watered today';
    } else if (difference.inDays < 0) {
      return 'Needs water soon';
    } else {
      final daysSinceWatering = difference.inDays;
      final daysUntilNextWatering = interval - daysSinceWatering % interval;

      if (daysUntilNextWatering <= 0) {
        return 'Needs water today';
      } else if (daysUntilNextWatering == 1) {
        return 'Needs water in 1 day';
      } else {
        return 'Needs water in $daysUntilNextWatering days';
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final wateringStatus = _getWateringStatus();
    final isNeedsWater = wateringStatus.contains('Needs water today');
    final isNeedsWaterSoon = wateringStatus.contains('Needs water in 1 day');

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () async {
        await Navigator.push(
          context,
          AnimationUtils.slideRoute(
            PlantDetailScreen(plant: plant, onDelete: onDelete),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Hero(
                        tag: 'plant_image_${plant.id}',
                        child: _buildImageWidget(),
                      ),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color:
                              isNeedsWater
                                  ? Colors.red.withOpacity(0.9)
                                  : isNeedsWaterSoon
                                  ? Colors.orange.withOpacity(0.9)
                                  : Colors.green.withOpacity(0.9),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          isNeedsWater
                              ? Icons.water_drop
                              : isNeedsWaterSoon
                              ? Icons.schedule
                              : Icons.check_circle,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                    ),
                    Positioned(
                      top: 8,
                      left: 8,
                      child: GestureDetector(
                        onTap: onShowTip,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.amber.withOpacity(0.9),
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.amber.withOpacity(0.3),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.tips_and_updates,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ),
                    ),
                    // Health indicator badge
                    Positioned(
                      bottom: 8,
                      left: 8,
                      child: PlantHealthBadge(
                        healthScore: healthScore,
                        plant: plant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 4.0,
                vertical: 8.0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    plant.name,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    plant.type,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withOpacity(0.6),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color:
                          isNeedsWater
                              ? Colors.red.withOpacity(0.1)
                              : isNeedsWaterSoon
                              ? Colors.orange.withOpacity(0.1)
                              : Colors.green.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color:
                            isNeedsWater
                                ? Colors.red.withOpacity(0.3)
                                : isNeedsWaterSoon
                                ? Colors.orange.withOpacity(0.3)
                                : Colors.green.withOpacity(0.3),
                      ),
                    ),
                    child: Text(
                      wateringStatus,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color:
                            isNeedsWater
                                ? Colors.red
                                : isNeedsWaterSoon
                                ? Colors.orange
                                : Colors.green,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
