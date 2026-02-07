import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../models/plant.dart';
import '../models/care_event.dart';
import '../services/logger_service.dart';
import '../services/offline_database_service.dart';

class BackupService {
  static final BackupService _instance = BackupService._internal();
  factory BackupService() => _instance;
  BackupService._internal();

  final LoggerService _logger = LoggerService();
  final OfflineDatabaseService _dbService = OfflineDatabaseService();

  /// Creates a complete backup of all plant and care event data
  Future<Map<String, dynamic>> createBackup() async {
    try {
      _logger.info('Creating complete data backup');

      final plants = await _dbService.getAllPlants();
      final careEvents = await _dbService.getAllCareEvents();

      // Get app version from package info
      final packageInfo = await PackageInfo.fromPlatform();
      final appVersion = packageInfo.version;

      final backup = {
        'version': '1.0',
        'timestamp': DateTime.now().toIso8601String(),
        'app_version': appVersion,
        'data': {
          'plants': plants.map((plant) => plant.toJson()).toList(),
          'care_events': careEvents.map((event) => event.toJson()).toList(),
        },
        'metadata': {
          'total_plants': plants.length,
          'total_care_events': careEvents.length,
          'backup_type': 'complete',
        },
      };

      _logger.info(
        'Backup created successfully: ${plants.length} plants, ${careEvents.length} care events',
      );
      return backup;
    } catch (e) {
      _logger.error('Failed to create backup: $e');
      rethrow;
    }
  }

  /// Exports backup to a local file
  Future<String> exportBackupToFile() async {
    try {
      _logger.info('Exporting backup to file');

      final backup = await createBackup();
      final jsonString = const JsonEncoder.withIndent('  ').convert(backup);

      final directory = await getApplicationDocumentsDirectory();
      final timestamp = DateTime.now().toIso8601String().replaceAll(':', '-');
      final fileName = 'plant_backup_$timestamp.json';
      final file = File('${directory.path}/$fileName');

      await file.writeAsString(jsonString);

      _logger.info('Backup exported to: ${file.path}');
      return file.path;
    } catch (e) {
      _logger.error('Failed to export backup: $e');
      rethrow;
    }
  }

  /// Shares backup file with other apps
  Future<void> shareBackup() async {
    try {
      _logger.info('Sharing backup file');

      final filePath = await exportBackupToFile();
      final file = XFile(filePath);

      await Share.shareXFiles(
        [file],
        text: 'Plant Watering Reminder App - Data Backup',
        subject: 'My Plant Care Data Backup',
      );

      _logger.info('Backup shared successfully');
    } catch (e) {
      _logger.error('Failed to share backup: $e');
      rethrow;
    }
  }

  /// Imports backup from a selected file
  Future<Map<String, dynamic>> importBackupFromFile() async {
    try {
      _logger.info('Importing backup from file');

      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
        allowMultiple: false,
      );

      if (result == null || result.files.isEmpty) {
        throw Exception('No file selected');
      }

      final file = File(result.files.first.path!);
      final jsonString = await file.readAsString();
      final backup = jsonDecode(jsonString) as Map<String, dynamic>;

      // Validate backup format
      if (!_isValidBackup(backup)) {
        throw Exception('Invalid backup file format');
      }

      _logger.info('Backup file imported successfully');
      return backup;
    } catch (e) {
      _logger.error('Failed to import backup: $e');
      rethrow;
    }
  }

  /// Restores data from backup (full restore)
  Future<void> restoreFromBackup(
    Map<String, dynamic> backup, {
    bool clearExisting = false,
  }) async {
    try {
      _logger.info(
        'Restoring data from backup (clearExisting: $clearExisting)',
      );

      if (!_isValidBackup(backup)) {
        throw Exception('Invalid backup format');
      }

      final data = backup['data'] as Map<String, dynamic>;
      final plantsData = data['plants'] as List<dynamic>;
      final careEventsData = data['care_events'] as List<dynamic>;

      // Clear existing data if requested
      if (clearExisting) {
        _logger.info('Clearing existing data before restore');
        await _dbService.clearAllData();
      }

      // Restore plants
      _logger.info('Restoring ${plantsData.length} plants');
      for (final plantData in plantsData) {
        final plant = Plant.fromJson(plantData as Map<String, dynamic>);
        await _dbService.insertPlant(plant);
      }

      // Restore care events
      _logger.info('Restoring ${careEventsData.length} care events');
      for (final eventData in careEventsData) {
        final careEvent = CareEvent.fromJson(eventData as Map<String, dynamic>);
        await _dbService.insertCareEvent(careEvent);
      }

      _logger.info('Data restored successfully');
    } catch (e) {
      _logger.error('Failed to restore from backup: $e');
      rethrow;
    }
  }

  /// Validates backup file format
  bool _isValidBackup(Map<String, dynamic> backup) {
    try {
      // Check required fields
      if (!backup.containsKey('version') ||
          !backup.containsKey('timestamp') ||
          !backup.containsKey('data')) {
        return false;
      }

      final data = backup['data'] as Map<String, dynamic>?;
      if (data == null ||
          !data.containsKey('plants') ||
          !data.containsKey('care_events')) {
        return false;
      }

      // Check data types
      final plants = data['plants'];
      final careEvents = data['care_events'];

      if (plants is! List || careEvents is! List) {
        return false;
      }

      return true;
    } catch (e) {
      _logger.error('Backup validation failed: $e');
      return false;
    }
  }

  /// Gets backup metadata without loading full data
  Map<String, dynamic> getBackupInfo(Map<String, dynamic> backup) {
    if (!_isValidBackup(backup)) {
      throw Exception('Invalid backup format');
    }

    return {
      'version': backup['version'],
      'timestamp': backup['timestamp'],
      'app_version': backup['app_version'],
      'metadata': backup['metadata'],
    };
  }

  /// Creates a selective backup (plants only or care events only)
  Future<Map<String, dynamic>> createSelectiveBackup({
    bool includePlants = true,
    bool includeCareEvents = true,
    List<String>? plantIds,
  }) async {
    try {
      _logger.info(
        'Creating selective backup (plants: $includePlants, events: $includeCareEvents)',
      );

      // Get app version from package info
      final packageInfo = await PackageInfo.fromPlatform();
      final appVersion = packageInfo.version;

      final backup = <String, dynamic>{
        'version': '1.0',
        'timestamp': DateTime.now().toIso8601String(),
        'app_version': appVersion,
        'data': <String, dynamic>{},
        'metadata': <String, dynamic>{'backup_type': 'selective'},
      };

      if (includePlants) {
        List<Plant> plants;
        if (plantIds != null && plantIds.isNotEmpty) {
          plants = [];
          for (final id in plantIds) {
            final plant = await _dbService.getPlant(id);
            if (plant != null) plants.add(plant);
          }
        } else {
          plants = await _dbService.getAllPlants();
        }

        backup['data']['plants'] =
            plants.map((plant) => plant.toJson()).toList();
        backup['metadata']['total_plants'] = plants.length;
      }

      if (includeCareEvents) {
        List<CareEvent> careEvents;
        if (plantIds != null && plantIds.isNotEmpty) {
          careEvents = [];
          for (final id in plantIds) {
            final events = await _dbService.getCareEventsForPlant(id);
            careEvents.addAll(events);
          }
        } else {
          careEvents = await _dbService.getAllCareEvents();
        }

        backup['data']['care_events'] =
            careEvents.map((event) => event.toJson()).toList();
        backup['metadata']['total_care_events'] = careEvents.length;
      }

      _logger.info('Selective backup created successfully');
      return backup;
    } catch (e) {
      _logger.error('Failed to create selective backup: $e');
      rethrow;
    }
  }
}
