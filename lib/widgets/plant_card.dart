import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../models/plant.dart';
import '../services/plant_service.dart';

class PlantCard extends StatefulWidget {
  final Plant plant;
  final VoidCallback onWaterPressed;
  final VoidCallback onDeletePressed;

  const PlantCard({
    super.key,
    required this.plant,
    required this.onWaterPressed,
    required this.onDeletePressed,
  });

  @override
  State<PlantCard> createState() => _PlantCardState();
}

class _PlantCardState extends State<PlantCard> {
  final PlantService _plantService = PlantService();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image section
          SizedBox(
            height: 200,
            width: double.infinity,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(8),
              ),
              child: _buildImage(),
            ),
          ),
          // Info section
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.plant.name,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text('Type: ${widget.plant.type}'),
                Text(
                  'Last Watered: ${widget.plant.lastWatered.toString().split(' ')[0]}',
                ),
                if (widget.plant.notes != null &&
                    widget.plant.notes!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Text('Notes: ${widget.plant.notes}'),
                  ),
              ],
            ),
          ),
          // Action buttons
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: widget.onWaterPressed,
                  icon: const Icon(Icons.water_drop, color: Colors.blue),
                  label: const Text(
                    'Watered!',
                    style: TextStyle(color: Colors.blue),
                  ),
                ),
                TextButton.icon(
                  onPressed: widget.onDeletePressed,
                  icon: const Icon(Icons.delete, color: Colors.red),
                  label: const Text(
                    'Delete',
                    style: TextStyle(color: Colors.red),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImage() {
    if (widget.plant.imageData != null) {
      return Image.memory(
        Uint8List.fromList(widget.plant.imageData!),
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
      );
    } else if (widget.plant.localImagePath != null) {
      return FutureBuilder<Uint8List?>(
        future: _plantService.getPlantImage(widget.plant.localImagePath),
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
            errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
          );
        },
      );
    }
    return _buildPlaceholder();
  }

  Widget _buildPlaceholder() {
    return Container(
      color: Colors.grey[200],
      child: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.image, size: 48),
            SizedBox(height: 8),
            Text('No image available'),
          ],
        ),
      ),
    );
  }
}
