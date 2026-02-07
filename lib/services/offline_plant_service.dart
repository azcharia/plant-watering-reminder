import 'dart:typed_data';
import 'package:uuid/uuid.dart';
import 'package:plant_watering_reminder/models/plant.dart';
import 'package:plant_watering_reminder/services/offline_database_service.dart';
import 'package:plant_watering_reminder/services/local_storage_service.dart';
import 'package:plant_watering_reminder/services/sync_service.dart';
import 'package:plant_watering_reminder/services/connectivity_service.dart';
import 'package:plant_watering_reminder/services/logger_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Offline-first plant service that prioritizes local storage
class OfflinePlantService {
  final OfflineDatabaseService _offlineDb = OfflineDatabaseService();
  final LocalStorageService _localStorage = LocalStorageService();
  final SyncService _syncService = SyncService();
  final ConnectivityService _connectivity = ConnectivityService();
  final _logger = LoggerService();
  final _uuid = const Uuid();

  /// Get all plants (from local database)
  Future<List<Plant>> getPlants() async {
    try {
      _logger.info('Getting plants from local database');
      final plants = await _offlineDb.getPlants();

      // Trigger background sync if connected
      if (_connectivity.isConnected) {
        _syncService.syncAll().catchError((e) {
          _logger.warning('Background sync failed: $e');
          return false;
        });
      }

      return plants;
    } catch (e) {
      _logger.error('Error getting plants: $e');
      return [];
    }
  }

  /// Get a specific plant by ID
  Future<Plant?> getPlantById(String id) async {
    try {
      return await _offlineDb.getPlantById(id);
    } catch (e) {
      _logger.error('Error getting plant by ID: $e');
      return null;
    }
  }

  /// Add a new plant (offline-first)
  Future<Plant> addPlant(Plant plant, Uint8List? imageData) async {
    try {
      _logger.info('Adding new plant: ${plant.name}');

      // Generate ID if not provided
      if (plant.id.isEmpty) {
        plant.id = _uuid.v4();
      }

      // Set user ID if authenticated
      final currentUser = Supabase.instance.client.auth.currentUser;
      if (currentUser != null) {
        plant.userId = currentUser.id;
      }

      // Save image locally if provided
      if (imageData != null) {
        try {
          final fileName = await _localStorage.saveImage(imageData);
          plant.localImagePath = fileName;
          _logger.info('Plant image saved locally: $fileName');
        } catch (e) {
          _logger.warning('Failed to save plant image: $e');
          // Continue without image
        }
      }

      // Save to local database
      await _offlineDb.savePlant(plant);

      // Trigger background sync if connected
      if (_connectivity.isConnected) {
        _syncService.syncAll().catchError((e) {
          _logger.warning('Background sync after add failed: $e');
          return false;
        });
      } else {
        _logger.info(
          'Plant saved offline, will sync when connection is restored',
        );
      }

      return plant;
    } catch (e) {
      _logger.error('Error adding plant: $e');
      rethrow;
    }
  }

  /// Update an existing plant (offline-first)
  Future<Plant> updatePlant(Plant plant, Uint8List? newImageData) async {
    try {
      _logger.info('Updating plant: ${plant.name}');

      // Set user ID if authenticated
      final currentUser = Supabase.instance.client.auth.currentUser;
      if (currentUser != null) {
        plant.userId = currentUser.id;
      }

      // Handle image update
      if (newImageData != null) {
        try {
          // Delete old image if exists
          if (plant.localImagePath != null) {
            await _localStorage.deleteImage(plant.localImagePath!);
          }

          // Save new image
          final fileName = await _localStorage.saveImage(newImageData);
          plant.localImagePath = fileName;
          _logger.info('Plant image updated locally: $fileName');
        } catch (e) {
          _logger.warning('Failed to update plant image: $e');
          // Continue with update
        }
      }

      // Update in local database
      await _offlineDb.savePlant(plant);

      // Trigger background sync if connected
      if (_connectivity.isConnected) {
        _syncService.syncAll().catchError((e) {
          _logger.warning('Background sync after update failed: $e');
          return false;
        });
      } else {
        _logger.info(
          'Plant updated offline, will sync when connection is restored',
        );
      }

      return plant;
    } catch (e) {
      _logger.error('Error updating plant: $e');
      rethrow;
    }
  }

  /// Delete a plant (offline-first)
  Future<void> deletePlant(Plant plant) async {
    try {
      _logger.info('Deleting plant: ${plant.name}');

      // Delete image if exists
      if (plant.localImagePath != null) {
        try {
          await _localStorage.deleteImage(plant.localImagePath!);
          _logger.info('Plant image deleted locally');
        } catch (e) {
          _logger.warning('Failed to delete plant image: $e');
          // Continue with deletion
        }
      }

      // Mark as deleted in local database (soft delete)
      await _offlineDb.deletePlant(plant.id);

      // Trigger background sync if connected
      if (_connectivity.isConnected) {
        _syncService.syncAll().catchError((e) {
          _logger.warning('Background sync after delete failed: $e');
          return false;
        });
      } else {
        _logger.info(
          'Plant deleted offline, will sync when connection is restored',
        );
      }
    } catch (e) {
      _logger.error('Error deleting plant: $e');
      rethrow;
    }
  }

  /// Delete all plants (offline-first)
  Future<void> deleteAllPlants() async {
    try {
      _logger.info('Deleting all plants');

      final plants = await _offlineDb.getPlants();

      for (final plant in plants) {
        await deletePlant(plant);
      }

      _logger.info('All plants deleted');
    } catch (e) {
      _logger.error('Error deleting all plants: $e');
      rethrow;
    }
  }

  /// Get plant image data
  Future<Uint8List?> getPlantImage(String? imagePath) async {
    if (imagePath == null) return null;

    try {
      return await _localStorage.getImage(imagePath);
    } catch (e) {
      _logger.error('Error getting plant image: $e');
      return null;
    }
  }

  /// Check if there are pending changes to sync
  Future<bool> hasPendingChanges() async {
    try {
      final pendingPlants = await _offlineDb.getRecordsToSync('plants');
      return pendingPlants.isNotEmpty;
    } catch (e) {
      _logger.error('Error checking pending changes: $e');
      return false;
    }
  }

  /// Get sync status for plants
  Future<Map<String, dynamic>> getSyncStatus() async {
    try {
      final pendingPlants = await _offlineDb.getRecordsToSync('plants');
      final totalPlants = await _offlineDb.getPlants();

      return {
        'totalPlants': totalPlants.length,
        'pendingSync': pendingPlants.length,
        'isConnected': _connectivity.isConnected,
        'lastUpdate': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      _logger.error('Error getting sync status: $e');
      return {
        'totalPlants': 0,
        'pendingSync': 0,
        'isConnected': false,
        'error': e.toString(),
      };
    }
  }

  /// Force sync all plants now
  Future<bool> forceSyncNow() async {
    try {
      _logger.info('Force syncing plants');
      return await _syncService.forceSyncNow();
    } catch (e) {
      _logger.error('Error force syncing plants: $e');
      return false;
    }
  }

  /// Import plants from server (useful for initial setup)
  Future<void> importFromServer() async {
    try {
      if (!_connectivity.isConnected) {
        throw Exception('No internet connection available');
      }

      _logger.info('Importing plants from server');
      await _syncService.syncAll();
      _logger.info('Plants imported successfully');
    } catch (e) {
      _logger.error('Error importing plants from server: $e');
      rethrow;
    }
  }

  /// Export local plants to server (useful for backup)
  Future<void> exportToServer() async {
    try {
      if (!_connectivity.isConnected) {
        throw Exception('No internet connection available');
      }

      _logger.info('Exporting plants to server');
      await _syncService.syncAll();
      _logger.info('Plants exported successfully');
    } catch (e) {
      _logger.error('Error exporting plants to server: $e');
      rethrow;
    }
  }

  /// Get offline storage statistics
  Future<Map<String, dynamic>> getStorageStats() async {
    try {
      final plants = await _offlineDb.getPlants(includeDeleted: true);
      final activeCount =
          plants
              .where((p) => !plants.any((deleted) => deleted.id == p.id))
              .length;
      final deletedCount = plants.length - activeCount;

      return {
        'totalPlants': plants.length,
        'activePlants': activeCount,
        'deletedPlants': deletedCount,
        'storageLocation': 'local_sqlite',
        'lastAccessed': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      _logger.error('Error getting storage stats: $e');
      return {
        'totalPlants': 0,
        'activePlants': 0,
        'deletedPlants': 0,
        'error': e.toString(),
      };
    }
  }
}
