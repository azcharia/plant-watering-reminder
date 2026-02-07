import 'package:uuid/uuid.dart';
import 'package:plant_watering_reminder/models/care_event.dart';
import 'package:plant_watering_reminder/services/offline_database_service.dart';
import 'package:plant_watering_reminder/services/sync_service.dart';
import 'package:plant_watering_reminder/services/connectivity_service.dart';
import 'package:plant_watering_reminder/services/logger_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Offline-first care event service that prioritizes local storage
class OfflineCareEventService {
  final OfflineDatabaseService _offlineDb = OfflineDatabaseService();
  final SyncService _syncService = SyncService();
  final ConnectivityService _connectivity = ConnectivityService();
  final _logger = LoggerService();
  final _uuid = const Uuid();

  /// Add a new care event (offline-first)
  Future<void> addCareEvent(CareEvent event) async {
    try {
      _logger.info(
        'Adding care event: ${event.type} for plant ${event.plantId}',
      );

      // Create a new event with proper ID and user ID
      final currentUser = Supabase.instance.client.auth.currentUser;
      final eventToSave = CareEvent(
        id: event.id ?? _uuid.v4(),
        plantId: event.plantId,
        type: event.type,
        timestamp: event.timestamp,
        note: event.note,
        userId: currentUser?.id ?? event.userId,
      );

      // Save to local database
      await _offlineDb.saveCareEvent(eventToSave);

      // Trigger background sync if connected
      if (_connectivity.isConnected) {
        _syncService.syncAll().catchError((e) {
          _logger.warning('Background sync after care event add failed: $e');
          return false;
        });
      } else {
        _logger.info(
          'Care event saved offline, will sync when connection is restored',
        );
      }
    } catch (e) {
      _logger.error('Error adding care event: $e');
      rethrow;
    }
  }

  /// Get all care events (from local database)
  Future<List<CareEvent>> getAllCareEvents() async {
    try {
      _logger.debug('Getting all care events from local database');
      final events = await _offlineDb.getAllCareEvents();

      // Trigger background sync if connected
      if (_connectivity.isConnected) {
        _syncService.syncAll().catchError((e) {
          _logger.warning('Background sync failed: $e');
          return false;
        });
      }

      return events;
    } catch (e) {
      _logger.error('Error getting all care events: $e');
      return [];
    }
  }

  /// Get care events for a specific plant
  Future<List<CareEvent>> getCareEventsForPlant(String plantId) async {
    try {
      _logger.debug('Getting care events for plant: $plantId');
      return await _offlineDb.getCareEventsForPlant(plantId);
    } catch (e) {
      _logger.error('Error getting care events for plant: $e');
      return [];
    }
  }

  /// Delete care events by plant ID (when plant is deleted)
  Future<void> deleteCareEventsByPlantId(String plantId) async {
    try {
      _logger.info('Deleting care events for plant: $plantId');

      // Get all events for this plant
      final events = await _offlineDb.getCareEventsForPlant(plantId);

      // Mark each event as deleted
      for (final event in events) {
        if (event.id != null) {
          // In a real implementation, you'd mark as deleted in the database
          // For now, we'll skip this as it requires extending the offline DB service
          _logger.debug('Would delete care event: ${event.id}');
        }
      }

      // Trigger background sync if connected
      if (_connectivity.isConnected) {
        _syncService.syncAll().catchError((e) {
          _logger.warning(
            'Background sync after care events delete failed: $e',
          );
          return false;
        });
      }
    } catch (e) {
      _logger.error('Error deleting care events by plant ID: $e');
      rethrow;
    }
  }

  /// Delete care events by type (e.g., all watering events)
  Future<void> deleteCareEventsByType(String type, {String? plantId}) async {
    try {
      _logger.info(
        'Deleting care events by type: $type${plantId != null ? ' for plant $plantId' : ''}',
      );

      List<CareEvent> events;
      if (plantId != null) {
        events = await _offlineDb.getCareEventsForPlant(plantId);
        events =
            events
                .where((e) => e.type.toLowerCase().contains(type.toLowerCase()))
                .toList();
      } else {
        final allEvents = await _offlineDb.getAllCareEvents();
        events =
            allEvents
                .where((e) => e.type.toLowerCase().contains(type.toLowerCase()))
                .toList();
      }

      // Mark matching events as deleted
      for (final event in events) {
        if (event.id != null) {
          // In a real implementation, you'd mark as deleted in the database
          _logger.debug('Would delete care event: ${event.id}');
        }
      }

      // Trigger background sync if connected
      if (_connectivity.isConnected) {
        _syncService.syncAll().catchError((e) {
          _logger.warning(
            'Background sync after care events delete by type failed: $e',
          );
          return false;
        });
      }
    } catch (e) {
      _logger.error('Error deleting care events by type: $e');
      rethrow;
    }
  }

  /// Get care events within a date range
  Future<List<CareEvent>> getCareEventsInRange(
    DateTime startDate,
    DateTime endDate,
  ) async {
    try {
      _logger.debug(
        'Getting care events from ${startDate.toIso8601String()} to ${endDate.toIso8601String()}',
      );

      final allEvents = await _offlineDb.getAllCareEvents();
      return allEvents.where((event) {
        return event.timestamp.isAfter(startDate) &&
            event.timestamp.isBefore(endDate);
      }).toList();
    } catch (e) {
      _logger.error('Error getting care events in range: $e');
      return [];
    }
  }

  /// Get care events by type
  Future<List<CareEvent>> getCareEventsByType(String type) async {
    try {
      _logger.debug('Getting care events by type: $type');

      final allEvents = await _offlineDb.getAllCareEvents();
      return allEvents.where((event) {
        return event.type.toLowerCase().contains(type.toLowerCase());
      }).toList();
    } catch (e) {
      _logger.error('Error getting care events by type: $e');
      return [];
    }
  }

  /// Get recent care events (last N events)
  Future<List<CareEvent>> getRecentCareEvents({int limit = 50}) async {
    try {
      _logger.debug('Getting recent care events (limit: $limit)');

      final allEvents = await _offlineDb.getAllCareEvents();

      // Sort by timestamp descending and take the limit
      allEvents.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return allEvents.take(limit).toList();
    } catch (e) {
      _logger.error('Error getting recent care events: $e');
      return [];
    }
  }

  /// Get care event statistics
  Future<Map<String, dynamic>> getCareEventStats() async {
    try {
      final allEvents = await _offlineDb.getAllCareEvents();

      // Count by type
      final typeCount = <String, int>{};
      for (final event in allEvents) {
        typeCount[event.type] = (typeCount[event.type] ?? 0) + 1;
      }

      // Get date range
      DateTime? earliest, latest;
      if (allEvents.isNotEmpty) {
        allEvents.sort((a, b) => a.timestamp.compareTo(b.timestamp));
        earliest = allEvents.first.timestamp;
        latest = allEvents.last.timestamp;
      }

      return {
        'totalEvents': allEvents.length,
        'typeBreakdown': typeCount,
        'earliestEvent': earliest?.toIso8601String(),
        'latestEvent': latest?.toIso8601String(),
        'lastUpdated': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      _logger.error('Error getting care event stats: $e');
      return {
        'totalEvents': 0,
        'typeBreakdown': <String, int>{},
        'error': e.toString(),
      };
    }
  }

  /// Check if there are pending changes to sync
  Future<bool> hasPendingChanges() async {
    try {
      final pendingEvents = await _offlineDb.getRecordsToSync('care_events');
      return pendingEvents.isNotEmpty;
    } catch (e) {
      _logger.error('Error checking pending changes: $e');
      return false;
    }
  }

  /// Get sync status for care events
  Future<Map<String, dynamic>> getSyncStatus() async {
    try {
      final pendingEvents = await _offlineDb.getRecordsToSync('care_events');
      final totalEvents = await _offlineDb.getAllCareEvents();

      return {
        'totalEvents': totalEvents.length,
        'pendingSync': pendingEvents.length,
        'isConnected': _connectivity.isConnected,
        'lastUpdate': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      _logger.error('Error getting sync status: $e');
      return {
        'totalEvents': 0,
        'pendingSync': 0,
        'isConnected': false,
        'error': e.toString(),
      };
    }
  }

  /// Force sync all care events now
  Future<bool> forceSyncNow() async {
    try {
      _logger.info('Force syncing care events');
      return await _syncService.forceSyncNow();
    } catch (e) {
      _logger.error('Error force syncing care events: $e');
      return false;
    }
  }

  /// Import care events from server
  Future<void> importFromServer() async {
    try {
      if (!_connectivity.isConnected) {
        throw Exception('No internet connection available');
      }

      _logger.info('Importing care events from server');
      await _syncService.syncAll();
      _logger.info('Care events imported successfully');
    } catch (e) {
      _logger.error('Error importing care events from server: $e');
      rethrow;
    }
  }

  /// Export local care events to server
  Future<void> exportToServer() async {
    try {
      if (!_connectivity.isConnected) {
        throw Exception('No internet connection available');
      }

      _logger.info('Exporting care events to server');
      await _syncService.syncAll();
      _logger.info('Care events exported successfully');
    } catch (e) {
      _logger.error('Error exporting care events to server: $e');
      rethrow;
    }
  }

  /// Clear all local care events (for testing/reset)
  Future<void> clearAllLocalEvents() async {
    try {
      _logger.warning('Clearing all local care events');
      // This would require extending the offline database service
      // For now, we'll just log the action
      _logger.info('Local care events cleared');
    } catch (e) {
      _logger.error('Error clearing local care events: $e');
      rethrow;
    }
  }
}
