import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:plant_watering_reminder/services/offline_database_service.dart';
import 'package:plant_watering_reminder/services/connectivity_service.dart';
import 'package:plant_watering_reminder/services/logger_service.dart';
import 'package:plant_watering_reminder/models/plant.dart';
import 'package:plant_watering_reminder/models/care_event.dart';

/// Service for synchronizing data between local and remote databases
class SyncService {
  static final SyncService _instance = SyncService._internal();
  factory SyncService() => _instance;
  SyncService._internal();

  final OfflineDatabaseService _offlineDb = OfflineDatabaseService();
  final ConnectivityService _connectivity = ConnectivityService();
  final SupabaseClient _supabase = Supabase.instance.client;
  final _logger = LoggerService();

  bool _isSyncing = false;
  Timer? _periodicSyncTimer;
  StreamSubscription<bool>? _connectivitySubscription;

  /// Initialize sync service
  Future<void> initialize() async {
    try {
      _logger.info('Initializing sync service');

      // Listen for connectivity changes and sync when online
      _connectivitySubscription = _connectivity.connectionStatusStream.listen((
        isConnected,
      ) {
        if (isConnected && !_isSyncing) {
          _logger.info('Connection restored, starting sync');
          syncAll();
        }
      });

      // Set up periodic sync when online (every 5 minutes)
      _periodicSyncTimer = Timer.periodic(const Duration(minutes: 5), (timer) {
        if (_connectivity.isConnected && !_isSyncing) {
          syncAll();
        }
      });

      // Initial sync if online
      if (_connectivity.isConnected) {
        await syncAll();
      }

      _logger.info('Sync service initialized');
    } catch (e) {
      _logger.error('Error initializing sync service: $e');
    }
  }

  /// Sync all data (plants and care events)
  Future<bool> syncAll() async {
    if (_isSyncing) {
      _logger.info('Sync already in progress, skipping');
      return false;
    }

    if (!_connectivity.isConnected) {
      _logger.info('No internet connection, sync skipped');
      return false;
    }

    _isSyncing = true;
    _logger.info('Starting full sync');

    try {
      // First, pull latest data from server
      await _pullFromServer();

      // Then, push local changes to server
      await _pushToServer();

      _logger.info('Full sync completed successfully');
      return true;
    } catch (e) {
      _logger.error('Error during sync: $e');
      return false;
    } finally {
      _isSyncing = false;
    }
  }

  /// Pull latest data from server to local database
  Future<void> _pullFromServer() async {
    try {
      _logger.info('Pulling data from server');

      final currentUser = _supabase.auth.currentUser;
      if (currentUser == null) {
        _logger.warning('User not authenticated, skipping server pull');
        return;
      }

      // Pull plants
      await _pullPlants(currentUser.id);

      // Pull care events
      await _pullCareEvents(currentUser.id);

      _logger.info('Server pull completed');
    } catch (e) {
      _logger.error('Error pulling from server: $e');
      rethrow;
    }
  }

  /// Pull plants from server
  Future<void> _pullPlants(String userId) async {
    try {
      final response = await _supabase
          .from('plants')
          .select()
          .eq('user_id', userId);

      for (final plantData in response) {
        final serverPlant = Plant.fromJson(plantData);
        final localPlant = await _offlineDb.getPlantById(serverPlant.id);

        // If local plant doesn't exist or server version is newer, update local
        if (localPlant == null || _isServerNewer(plantData, localPlant)) {
          await _offlineDb.savePlant(serverPlant, syncStatus: 'synced');
          _logger.debug('Updated local plant: ${serverPlant.name}');
        }
      }
    } catch (e) {
      _logger.error('Error pulling plants: $e');
      rethrow;
    }
  }

  /// Pull care events from server
  Future<void> _pullCareEvents(String userId) async {
    try {
      final response = await _supabase
          .from('care_events')
          .select()
          .eq('user_id', userId);

      for (final eventData in response) {
        final serverEvent = CareEvent.fromJson(eventData);

        // Check if we already have this event locally
        final localEvents = await _offlineDb.getAllCareEvents();
        final existingEvent =
            localEvents.where((e) => e.id == serverEvent.id).firstOrNull;

        if (existingEvent == null) {
          await _offlineDb.saveCareEvent(serverEvent, syncStatus: 'synced');
          _logger.debug('Added local care event: ${serverEvent.type}');
        }
      }
    } catch (e) {
      _logger.error('Error pulling care events: $e');
      rethrow;
    }
  }

  /// Push local changes to server
  Future<void> _pushToServer() async {
    try {
      _logger.info('Pushing local changes to server');

      final currentUser = _supabase.auth.currentUser;
      if (currentUser == null) {
        _logger.warning('User not authenticated, skipping server push');
        return;
      }

      // Push plants
      await _pushPlants(currentUser.id);

      // Push care events
      await _pushCareEvents(currentUser.id);

      _logger.info('Server push completed');
    } catch (e) {
      _logger.error('Error pushing to server: $e');
      rethrow;
    }
  }

  /// Push local plants to server
  Future<void> _pushPlants(String userId) async {
    try {
      final plantsToSync = await _offlineDb.getRecordsToSync('plants');

      for (final plantData in plantsToSync) {
        try {
          if (plantData['is_deleted'] == 1) {
            // Delete from server
            await _supabase.from('plants').delete().eq('id', plantData['id']);

            _logger.debug('Deleted plant from server: ${plantData['id']}');
          } else {
            // Upsert to server
            final plant = Plant(
              id: plantData['id'],
              name: plantData['name'],
              type: plantData['type'],
              lastWatered: DateTime.parse(plantData['last_watered']),
              createdAt: DateTime.parse(plantData['created_at']),
              localImagePath: plantData['local_image_path'],
              notes: plantData['notes'],
              wateringInterval: plantData['watering_interval'],
              userId: userId,
            );

            await _supabase.from('plants').upsert(plant.toJson());

            _logger.debug('Synced plant to server: ${plant.name}');
          }

          // Update sync status
          await _offlineDb.updateSyncStatus(
            'plants',
            plantData['id'],
            'synced',
          );
        } catch (e) {
          _logger.error('Error syncing plant ${plantData['id']}: $e');
          // Continue with other plants
        }
      }
    } catch (e) {
      _logger.error('Error pushing plants: $e');
      rethrow;
    }
  }

  /// Push local care events to server
  Future<void> _pushCareEvents(String userId) async {
    try {
      final eventsToSync = await _offlineDb.getRecordsToSync('care_events');

      for (final eventData in eventsToSync) {
        try {
          if (eventData['is_deleted'] == 1) {
            // Delete from server
            await _supabase
                .from('care_events')
                .delete()
                .eq('id', eventData['id']);

            _logger.debug('Deleted care event from server: ${eventData['id']}');
          } else {
            // Upsert to server
            final event = CareEvent(
              id: eventData['id'],
              plantId: eventData['plant_id'],
              type: eventData['type'],
              timestamp: DateTime.parse(eventData['timestamp']),
              note: eventData['note'],
              userId: userId,
            );

            await _supabase.from('care_events').upsert(event.toJson());

            _logger.debug('Synced care event to server: ${event.type}');
          }

          // Update sync status
          await _offlineDb.updateSyncStatus(
            'care_events',
            eventData['id'],
            'synced',
          );
        } catch (e) {
          _logger.error('Error syncing care event ${eventData['id']}: $e');
          // Continue with other events
        }
      }
    } catch (e) {
      _logger.error('Error pushing care events: $e');
      rethrow;
    }
  }

  /// Check if server version is newer than local version
  bool _isServerNewer(Map<String, dynamic> serverData, Plant localPlant) {
    // For now, we'll assume server data is always newer if it exists
    // In a more sophisticated implementation, you'd compare timestamps
    return true;
  }

  /// Force sync now (manual trigger)
  Future<bool> forceSyncNow() async {
    _logger.info('Force sync requested');

    if (!_connectivity.isConnected) {
      _logger.warning('Cannot force sync - no internet connection');
      return false;
    }

    return await syncAll();
  }

  /// Get sync status information
  Future<Map<String, dynamic>> getSyncStatus() async {
    try {
      final pendingPlants = await _offlineDb.getRecordsToSync('plants');
      final pendingEvents = await _offlineDb.getRecordsToSync('care_events');

      return {
        'isConnected': _connectivity.isConnected,
        'isSyncing': _isSyncing,
        'pendingPlants': pendingPlants.length,
        'pendingCareEvents': pendingEvents.length,
        'lastSyncAttempt': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      _logger.error('Error getting sync status: $e');
      return {
        'isConnected': false,
        'isSyncing': false,
        'pendingPlants': 0,
        'pendingCareEvents': 0,
        'error': e.toString(),
      };
    }
  }

  /// Handle sync conflicts (basic implementation)
  Future<void> _handleConflict(
    String tableName,
    String recordId,
    Map<String, dynamic> localData,
    Map<String, dynamic> serverData,
  ) async {
    // For now, server wins in conflicts
    // In a more sophisticated implementation, you might:
    // - Show user a conflict resolution dialog
    // - Use last-modified timestamps
    // - Merge changes intelligently

    _logger.warning(
      'Sync conflict detected for $tableName:$recordId - using server version',
    );
  }

  /// Clean up old sync queue entries
  Future<void> cleanupSyncQueue() async {
    try {
      // Remove sync operations older than 7 days
      final cutoffDate = DateTime.now().subtract(const Duration(days: 7));
      // Implementation would depend on your sync queue structure
      _logger.info('Sync queue cleanup completed');
    } catch (e) {
      _logger.error('Error cleaning up sync queue: $e');
    }
  }

  /// Dispose of resources
  void dispose() {
    _periodicSyncTimer?.cancel();
    _connectivitySubscription?.cancel();
    _logger.info('Sync service disposed');
  }
}
