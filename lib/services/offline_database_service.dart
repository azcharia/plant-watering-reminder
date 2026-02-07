import 'dart:async';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:plant_watering_reminder/models/plant.dart';
import 'package:plant_watering_reminder/models/care_event.dart';
import 'package:plant_watering_reminder/services/logger_service.dart';

/// Offline database service using SQLite for local data storage
class OfflineDatabaseService {
  static final OfflineDatabaseService _instance =
      OfflineDatabaseService._internal();
  factory OfflineDatabaseService() => _instance;
  OfflineDatabaseService._internal();

  static Database? _database;
  final _logger = LoggerService();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    try {
      final databasesPath = await getDatabasesPath();
      final path = join(databasesPath, 'plant_care_offline.db');

      _logger.info('Initializing offline database at: $path');

      return await openDatabase(
        path,
        version: 1,
        onCreate: _createTables,
        onUpgrade: _upgradeDatabase,
      );
    } catch (e) {
      _logger.error('Error initializing offline database: $e');
      rethrow;
    }
  }

  Future<void> _createTables(Database db, int version) async {
    try {
      _logger.info('Creating offline database tables');

      // Plants table
      await db.execute('''
        CREATE TABLE plants (
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          type TEXT NOT NULL,
          last_watered TEXT NOT NULL,
          created_at TEXT NOT NULL,
          local_image_path TEXT,
          notes TEXT,
          watering_interval INTEGER,
          user_id TEXT,
          sync_status TEXT DEFAULT 'pending',
          last_modified TEXT NOT NULL,
          is_deleted INTEGER DEFAULT 0
        )
      ''');

      // Care events table
      await db.execute('''
        CREATE TABLE care_events (
          id TEXT PRIMARY KEY,
          plant_id TEXT NOT NULL,
          type TEXT NOT NULL,
          timestamp TEXT NOT NULL,
          note TEXT,
          user_id TEXT,
          sync_status TEXT DEFAULT 'pending',
          last_modified TEXT NOT NULL,
          is_deleted INTEGER DEFAULT 0,
          FOREIGN KEY (plant_id) REFERENCES plants (id)
        )
      ''');

      // Sync queue table for tracking changes
      await db.execute('''
        CREATE TABLE sync_queue (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          table_name TEXT NOT NULL,
          record_id TEXT NOT NULL,
          operation TEXT NOT NULL,
          data TEXT,
          created_at TEXT NOT NULL,
          retry_count INTEGER DEFAULT 0
        )
      ''');

      _logger.info('Offline database tables created successfully');
    } catch (e) {
      _logger.error('Error creating database tables: $e');
      rethrow;
    }
  }

  Future<void> _upgradeDatabase(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    _logger.info('Upgrading database from version $oldVersion to $newVersion');
    // Handle database upgrades here when needed
  }

  // PLANT OPERATIONS

  /// Get all plants from local database
  Future<List<Plant>> getAllPlants({bool includeDeleted = false}) async {
    return await getPlants(includeDeleted: includeDeleted);
  }

  /// Get all plants from local database
  Future<List<Plant>> getPlants({bool includeDeleted = false}) async {
    try {
      final db = await database;
      final whereClause = includeDeleted ? '' : 'WHERE is_deleted = 0';
      final List<Map<String, dynamic>> maps = await db.rawQuery(
        'SELECT * FROM plants $whereClause ORDER BY created_at DESC',
      );

      return maps.map((map) => _plantFromMap(map)).toList();
    } catch (e) {
      _logger.error('Error getting plants from offline database: $e');
      return [];
    }
  }

  /// Get a specific plant by ID
  Future<Plant?> getPlant(String id) async {
    return await getPlantById(id);
  }

  /// Get a specific plant by ID
  Future<Plant?> getPlantById(String id) async {
    try {
      final db = await database;
      final List<Map<String, dynamic>> maps = await db.query(
        'plants',
        where: 'id = ? AND is_deleted = 0',
        whereArgs: [id],
      );

      if (maps.isNotEmpty) {
        return _plantFromMap(maps.first);
      }
      return null;
    } catch (e) {
      _logger.error('Error getting plant by ID from offline database: $e');
      return null;
    }
  }

  /// Insert a plant in local database
  Future<void> insertPlant(Plant plant, {String syncStatus = 'pending'}) async {
    return await savePlant(plant, syncStatus: syncStatus);
  }

  /// Insert or update a plant in local database
  Future<void> savePlant(Plant plant, {String syncStatus = 'pending'}) async {
    try {
      final db = await database;
      final now = DateTime.now().toIso8601String();

      final plantMap = _plantToMap(plant);
      plantMap['sync_status'] = syncStatus;
      plantMap['last_modified'] = now;

      await db.insert(
        'plants',
        plantMap,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      // Add to sync queue if not already synced
      if (syncStatus == 'pending') {
        await _addToSyncQueue('plants', plant.id, 'upsert', plantMap);
      }

      _logger.info('Plant saved to offline database: ${plant.name}');
    } catch (e) {
      _logger.error('Error saving plant to offline database: $e');
      rethrow;
    }
  }

  /// Mark a plant as deleted (soft delete)
  Future<void> deletePlant(String plantId) async {
    try {
      final db = await database;
      final now = DateTime.now().toIso8601String();

      await db.update(
        'plants',
        {'is_deleted': 1, 'sync_status': 'pending', 'last_modified': now},
        where: 'id = ?',
        whereArgs: [plantId],
      );

      // Add to sync queue
      await _addToSyncQueue('plants', plantId, 'delete', {'id': plantId});

      _logger.info('Plant marked as deleted in offline database: $plantId');
    } catch (e) {
      _logger.error('Error deleting plant from offline database: $e');
      rethrow;
    }
  }

  // CARE EVENT OPERATIONS

  /// Get all care events from local database
  Future<List<CareEvent>> getAllCareEvents({
    bool includeDeleted = false,
  }) async {
    try {
      final db = await database;
      final whereClause = includeDeleted ? '' : 'WHERE is_deleted = 0';
      final List<Map<String, dynamic>> maps = await db.rawQuery(
        'SELECT * FROM care_events $whereClause ORDER BY timestamp DESC',
      );

      return maps.map((map) => _careEventFromMap(map)).toList();
    } catch (e) {
      _logger.error('Error getting care events from offline database: $e');
      return [];
    }
  }

  /// Get care events for a specific plant
  Future<List<CareEvent>> getCareEventsForPlant(String plantId) async {
    try {
      final db = await database;
      final List<Map<String, dynamic>> maps = await db.query(
        'care_events',
        where: 'plant_id = ? AND is_deleted = 0',
        whereArgs: [plantId],
        orderBy: 'timestamp DESC',
      );

      return maps.map((map) => _careEventFromMap(map)).toList();
    } catch (e) {
      _logger.error(
        'Error getting care events for plant from offline database: $e',
      );
      return [];
    }
  }

  /// Insert a care event to local database
  Future<void> insertCareEvent(
    CareEvent event, {
    String syncStatus = 'pending',
  }) async {
    return await saveCareEvent(event, syncStatus: syncStatus);
  }

  /// Save a care event to local database
  Future<void> saveCareEvent(
    CareEvent event, {
    String syncStatus = 'pending',
  }) async {
    try {
      final db = await database;
      final now = DateTime.now().toIso8601String();

      final eventMap = _careEventToMap(event);
      eventMap['sync_status'] = syncStatus;
      eventMap['last_modified'] = now;

      await db.insert(
        'care_events',
        eventMap,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      // Add to sync queue if not already synced
      if (syncStatus == 'pending') {
        await _addToSyncQueue(
          'care_events',
          event.id ?? '',
          'upsert',
          eventMap,
        );
      }

      _logger.info('Care event saved to offline database: ${event.type}');
    } catch (e) {
      _logger.error('Error saving care event to offline database: $e');
      rethrow;
    }
  }

  // SYNC OPERATIONS

  /// Get all pending sync operations
  Future<List<Map<String, dynamic>>> getPendingSyncOperations() async {
    try {
      final db = await database;
      final List<Map<String, dynamic>> maps = await db.query(
        'sync_queue',
        orderBy: 'created_at ASC',
      );

      return maps;
    } catch (e) {
      _logger.error('Error getting pending sync operations: $e');
      return [];
    }
  }

  /// Add an operation to the sync queue
  Future<void> _addToSyncQueue(
    String tableName,
    String recordId,
    String operation,
    Map<String, dynamic>? data,
  ) async {
    try {
      final db = await database;
      await db.insert('sync_queue', {
        'table_name': tableName,
        'record_id': recordId,
        'operation': operation,
        'data': data != null ? data.toString() : null,
        'created_at': DateTime.now().toIso8601String(),
        'retry_count': 0,
      });
    } catch (e) {
      _logger.error('Error adding to sync queue: $e');
    }
  }

  /// Remove a sync operation from the queue
  Future<void> removeSyncOperation(int syncId) async {
    try {
      final db = await database;
      await db.delete('sync_queue', where: 'id = ?', whereArgs: [syncId]);
    } catch (e) {
      _logger.error('Error removing sync operation: $e');
    }
  }

  /// Update sync status for a record
  Future<void> updateSyncStatus(
    String tableName,
    String recordId,
    String status,
  ) async {
    try {
      final db = await database;
      await db.update(
        tableName,
        {'sync_status': status},
        where: 'id = ?',
        whereArgs: [recordId],
      );
    } catch (e) {
      _logger.error('Error updating sync status: $e');
    }
  }

  /// Get records that need to be synced
  Future<List<Map<String, dynamic>>> getRecordsToSync(String tableName) async {
    try {
      final db = await database;
      return await db.query(
        tableName,
        where: 'sync_status = ?',
        whereArgs: ['pending'],
      );
    } catch (e) {
      _logger.error('Error getting records to sync: $e');
      return [];
    }
  }

  // UTILITY METHODS

  Plant _plantFromMap(Map<String, dynamic> map) {
    return Plant(
      id: map['id'],
      name: map['name'],
      type: map['type'],
      lastWatered: DateTime.parse(map['last_watered']),
      createdAt: DateTime.parse(map['created_at']),
      localImagePath: map['local_image_path'],
      notes: map['notes'],
      wateringInterval: map['watering_interval'],
      userId: map['user_id'],
    );
  }

  Map<String, dynamic> _plantToMap(Plant plant) {
    return {
      'id': plant.id,
      'name': plant.name,
      'type': plant.type,
      'last_watered': plant.lastWatered.toIso8601String(),
      'created_at': plant.createdAt.toIso8601String(),
      'local_image_path': plant.localImagePath,
      'notes': plant.notes,
      'watering_interval': plant.wateringInterval,
      'user_id': plant.userId,
    };
  }

  CareEvent _careEventFromMap(Map<String, dynamic> map) {
    return CareEvent(
      id: map['id'],
      plantId: map['plant_id'],
      type: map['type'],
      timestamp: DateTime.parse(map['timestamp']),
      note: map['note'],
      userId: map['user_id'],
    );
  }

  Map<String, dynamic> _careEventToMap(CareEvent event) {
    return {
      'id': event.id,
      'plant_id': event.plantId,
      'type': event.type,
      'timestamp': event.timestamp.toIso8601String(),
      'note': event.note,
      'user_id': event.userId,
    };
  }

  /// Clear all data (for testing or reset)
  Future<void> clearAllData() async {
    try {
      final db = await database;
      await db.delete('plants');
      await db.delete('care_events');
      await db.delete('sync_queue');
      _logger.info('All offline data cleared');
    } catch (e) {
      _logger.error('Error clearing offline data: $e');
    }
  }

  /// Close the database
  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
    }
  }
}
