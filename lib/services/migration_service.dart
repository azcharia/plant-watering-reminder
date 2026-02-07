import 'package:shared_preferences/shared_preferences.dart';
import 'package:plant_watering_reminder/services/plant_service.dart';
import 'package:plant_watering_reminder/models/plant.dart';
import 'package:plant_watering_reminder/services/logger_service.dart';

class MigrationService {
  final PlantService _plantService = PlantService();
  final _logger = LoggerService();

  Future<void> migrateNotesToSupabase() async {
    final prefs = await SharedPreferences.getInstance();

    // Check if migration has already been completed
    if (prefs.getBool('notes_migrated_to_supabase') ?? false) {
      return;
    }

    try {
      final plants = await _plantService.getPlants();
      final allPrefs = prefs.getKeys();

      for (String key in allPrefs) {
        if (key.startsWith('plant_notes_')) {
          final plantId = key.substring('plant_notes_'.length);
          final localNotes = prefs.getString(key);

          if (localNotes != null && localNotes.isNotEmpty) {
            final plantToUpdate = plants.firstWhere(
              (p) => p.id == plantId,
              orElse:
                  () => Plant(
                    id: '',
                    name: '',
                    type: '',
                    lastWatered: DateTime.now(),
                    localImagePath: null,
                    wateringInterval: 7,
                  ), // Return a dummy plant to avoid exception
            );

            // Only update if the plant exists and has no notes in Supabase
            if (plantToUpdate.id.isNotEmpty &&
                (plantToUpdate.notes == null || plantToUpdate.notes!.isEmpty)) {
              final updatedPlant = Plant(
                id: plantToUpdate.id,
                name: plantToUpdate.name,
                type: plantToUpdate.type,
                lastWatered: plantToUpdate.lastWatered,
                localImagePath: plantToUpdate.localImagePath,
                wateringInterval: plantToUpdate.wateringInterval,
                notes: localNotes,
                userId: plantToUpdate.userId,
              );
              await _plantService.updatePlant(
                updatedPlant,
                null,
              ); // No new image data during migration
              // Remove the local note after successful migration
              await prefs.remove(key);
            }
          }
        }
      }

      // Mark migration as complete
      await prefs.setBool('notes_migrated_to_supabase', true);
    } catch (e) {
      _logger.error('Error during notes migration', 'MigrationService', e);
    }
  }
}
