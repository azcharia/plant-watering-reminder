import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';
import '../models/plant.dart';
import '../models/care_event.dart';
import '../services/logger_service.dart';
import '../services/offline_database_service.dart';

/// Export format options
enum ExportFormat { json, csv }

/// Export data type options
enum ExportDataType { plants, careEvents, both }

/// Date range filter for exports
class DateRangeFilter {
  final DateTime? startDate;
  final DateTime? endDate;

  DateRangeFilter({this.startDate, this.endDate});
}

/// Export options configuration
class ExportOptions {
  final ExportFormat format;
  final ExportDataType dataType;
  final DateRangeFilter? dateRange;
  final List<String>? plantIds; // Specific plants to export
  final List<String>? careTypes; // Specific care types to export

  ExportOptions({
    required this.format,
    required this.dataType,
    this.dateRange,
    this.plantIds,
    this.careTypes,
  });
}

/// Import result information
class ImportResult {
  final int plantsImported;
  final int careEventsImported;
  final List<String> errors;
  final bool success;

  ImportResult({
    required this.plantsImported,
    required this.careEventsImported,
    required this.errors,
    required this.success,
  });
}

/// Service for exporting and importing plant and care event data
class ExportImportService {
  static final ExportImportService _instance = ExportImportService._internal();
  factory ExportImportService() => _instance;
  ExportImportService._internal();

  final LoggerService _logger = LoggerService();
  final OfflineDatabaseService _dbService = OfflineDatabaseService();

  /// Exports data based on the provided options
  Future<String> exportData(ExportOptions options) async {
    try {
      _logger.info('Starting data export with format: ${options.format}');

      List<Plant> plants = [];
      List<CareEvent> careEvents = [];

      // Fetch data based on options
      if (options.dataType == ExportDataType.plants ||
          options.dataType == ExportDataType.both) {
        plants = await _getFilteredPlants(options);
      }

      if (options.dataType == ExportDataType.careEvents ||
          options.dataType == ExportDataType.both) {
        careEvents = await _getFilteredCareEvents(options);
      }

      // Generate export content based on format
      String content;
      String fileName;

      switch (options.format) {
        case ExportFormat.json:
          content = _generateJsonExport(plants, careEvents);
          fileName = _generateFileName('json', options);
          break;
        case ExportFormat.csv:
          content = _generateCsvExport(plants, careEvents, options);
          fileName = _generateFileName('csv', options);
          break;
      }

      // Save to file
      final filePath = await _saveExportFile(content, fileName);

      _logger.info('Export completed successfully: $filePath');
      return filePath;
    } catch (e) {
      _logger.error('Export failed: $e');
      rethrow;
    }
  }

  /// Shares exported data file
  Future<void> shareExport(ExportOptions options) async {
    try {
      final filePath = await exportData(options);
      final file = XFile(filePath);

      await Share.shareXFiles(
        [file],
        text: 'Plant Care Data Export',
        subject: 'My Plant Care Data',
      );

      _logger.info('Export shared successfully');
    } catch (e) {
      _logger.error('Failed to share export: $e');
      rethrow;
    }
  }

  /// Imports data from a selected file
  Future<ImportResult> importData({bool replaceExisting = false}) async {
    try {
      _logger.info('Starting data import');

      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json', 'csv'],
        allowMultiple: false,
      );

      if (result == null || result.files.isEmpty) {
        throw Exception('No file selected');
      }

      final file = File(result.files.first.path!);
      final extension = result.files.first.extension?.toLowerCase();

      ImportResult importResult;

      switch (extension) {
        case 'json':
          importResult = await _importFromJson(file, replaceExisting);
          break;
        case 'csv':
          importResult = await _importFromCsv(file, replaceExisting);
          break;
        default:
          throw Exception('Unsupported file format: $extension');
      }

      _logger.info(
        'Import completed: ${importResult.plantsImported} plants, ${importResult.careEventsImported} care events',
      );
      return importResult;
    } catch (e) {
      _logger.error('Import failed: $e');
      return ImportResult(
        plantsImported: 0,
        careEventsImported: 0,
        errors: [e.toString()],
        success: false,
      );
    }
  }

  /// Gets filtered plants based on export options
  Future<List<Plant>> _getFilteredPlants(ExportOptions options) async {
    List<Plant> plants = await _dbService.getAllPlants();

    // Filter by specific plant IDs
    if (options.plantIds != null && options.plantIds!.isNotEmpty) {
      plants =
          plants
              .where((plant) => options.plantIds!.contains(plant.id))
              .toList();
    }

    // Filter by date range (using createdAt)
    if (options.dateRange != null) {
      if (options.dateRange!.startDate != null) {
        plants =
            plants
                .where(
                  (plant) =>
                      plant.createdAt.isAfter(options.dateRange!.startDate!) ||
                      plant.createdAt.isAtSameMomentAs(
                        options.dateRange!.startDate!,
                      ),
                )
                .toList();
      }
      if (options.dateRange!.endDate != null) {
        plants =
            plants
                .where(
                  (plant) =>
                      plant.createdAt.isBefore(options.dateRange!.endDate!) ||
                      plant.createdAt.isAtSameMomentAs(
                        options.dateRange!.endDate!,
                      ),
                )
                .toList();
      }
    }

    return plants;
  }

  /// Gets filtered care events based on export options
  Future<List<CareEvent>> _getFilteredCareEvents(ExportOptions options) async {
    List<CareEvent> careEvents = await _dbService.getAllCareEvents();

    // Filter by specific plant IDs
    if (options.plantIds != null && options.plantIds!.isNotEmpty) {
      careEvents =
          careEvents
              .where((event) => options.plantIds!.contains(event.plantId))
              .toList();
    }

    // Filter by care types
    if (options.careTypes != null && options.careTypes!.isNotEmpty) {
      careEvents =
          careEvents
              .where((event) => options.careTypes!.contains(event.type))
              .toList();
    }

    // Filter by date range
    if (options.dateRange != null) {
      if (options.dateRange!.startDate != null) {
        careEvents =
            careEvents
                .where(
                  (event) =>
                      event.timestamp.isAfter(options.dateRange!.startDate!) ||
                      event.timestamp.isAtSameMomentAs(
                        options.dateRange!.startDate!,
                      ),
                )
                .toList();
      }
      if (options.dateRange!.endDate != null) {
        careEvents =
            careEvents
                .where(
                  (event) =>
                      event.timestamp.isBefore(options.dateRange!.endDate!) ||
                      event.timestamp.isAtSameMomentAs(
                        options.dateRange!.endDate!,
                      ),
                )
                .toList();
      }
    }

    return careEvents;
  }

  /// Generates JSON export content
  String _generateJsonExport(List<Plant> plants, List<CareEvent> careEvents) {
    final exportData = {
      'version': '1.0',
      'timestamp': DateTime.now().toIso8601String(),
      'app_version': '1.0.0',
      'export_type': 'plant_care_data',
      'data': {
        'plants': plants.map((plant) => plant.toJson()).toList(),
        'care_events': careEvents.map((event) => event.toJson()).toList(),
      },
      'metadata': {
        'total_plants': plants.length,
        'total_care_events': careEvents.length,
        'export_format': 'json',
      },
    };

    return const JsonEncoder.withIndent('  ').convert(exportData);
  }

  /// Generates CSV export content
  String _generateCsvExport(
    List<Plant> plants,
    List<CareEvent> careEvents,
    ExportOptions options,
  ) {
    final buffer = StringBuffer();

    if (options.dataType == ExportDataType.plants ||
        options.dataType == ExportDataType.both) {
      // Plants CSV
      buffer.writeln('# PLANTS DATA');
      buffer.writeln(
        'id,name,type,last_watered,created_at,notes,watering_interval,user_id',
      );

      for (final plant in plants) {
        buffer.writeln(
          [
            _escapeCsvField(plant.id),
            _escapeCsvField(plant.name),
            _escapeCsvField(plant.type),
            plant.lastWatered.toIso8601String(),
            plant.createdAt.toIso8601String(),
            _escapeCsvField(plant.notes ?? ''),
            plant.wateringInterval?.toString() ?? '',
            _escapeCsvField(plant.userId ?? ''),
          ].join(','),
        );
      }

      buffer.writeln();
    }

    if (options.dataType == ExportDataType.careEvents ||
        options.dataType == ExportDataType.both) {
      // Care Events CSV
      buffer.writeln('# CARE EVENTS DATA');
      buffer.writeln('id,plant_id,type,timestamp,note,user_id');

      for (final event in careEvents) {
        buffer.writeln(
          [
            _escapeCsvField(event.id ?? ''),
            _escapeCsvField(event.plantId),
            _escapeCsvField(event.type),
            event.timestamp.toIso8601String(),
            _escapeCsvField(event.note ?? ''),
            _escapeCsvField(event.userId ?? ''),
          ].join(','),
        );
      }
    }

    return buffer.toString();
  }

  /// Escapes CSV field content
  String _escapeCsvField(String field) {
    if (field.contains(',') || field.contains('"') || field.contains('\n')) {
      return '"${field.replaceAll('"', '""')}"';
    }
    return field;
  }

  /// Generates filename for export
  String _generateFileName(String extension, ExportOptions options) {
    final timestamp = DateTime.now().toIso8601String().replaceAll(':', '-');
    final dataType = options.dataType.toString().split('.').last;
    return 'plant_care_${dataType}_$timestamp.$extension';
  }

  /// Saves export content to file
  Future<String> _saveExportFile(String content, String fileName) async {
    final directory = await getApplicationDocumentsDirectory();
    final file = File('${directory.path}/$fileName');
    await file.writeAsString(content);
    return file.path;
  }

  /// Imports data from JSON file
  Future<ImportResult> _importFromJson(File file, bool replaceExisting) async {
    try {
      final jsonString = await file.readAsString();
      final data = jsonDecode(jsonString) as Map<String, dynamic>;

      if (!_isValidJsonImport(data)) {
        throw Exception('Invalid JSON import file format');
      }

      final importData = data['data'] as Map<String, dynamic>;
      int plantsImported = 0;
      int careEventsImported = 0;
      final errors = <String>[];

      // Clear existing data if requested
      if (replaceExisting) {
        await _dbService.clearAllData();
      }

      // Import plants
      if (importData.containsKey('plants')) {
        final plantsData = importData['plants'] as List<dynamic>;
        for (final plantData in plantsData) {
          try {
            final plant = Plant.fromJson(plantData as Map<String, dynamic>);
            await _dbService.insertPlant(plant);
            plantsImported++;
          } catch (e) {
            errors.add('Failed to import plant: $e');
          }
        }
      }

      // Import care events
      if (importData.containsKey('care_events')) {
        final eventsData = importData['care_events'] as List<dynamic>;
        for (final eventData in eventsData) {
          try {
            final event = CareEvent.fromJson(eventData as Map<String, dynamic>);
            await _dbService.insertCareEvent(event);
            careEventsImported++;
          } catch (e) {
            errors.add('Failed to import care event: $e');
          }
        }
      }

      return ImportResult(
        plantsImported: plantsImported,
        careEventsImported: careEventsImported,
        errors: errors,
        success: errors.isEmpty,
      );
    } catch (e) {
      return ImportResult(
        plantsImported: 0,
        careEventsImported: 0,
        errors: [e.toString()],
        success: false,
      );
    }
  }

  /// Imports data from CSV file
  Future<ImportResult> _importFromCsv(File file, bool replaceExisting) async {
    try {
      final csvContent = await file.readAsString();
      final lines = csvContent.split('\n');

      int plantsImported = 0;
      int careEventsImported = 0;
      final errors = <String>[];

      // Clear existing data if requested
      if (replaceExisting) {
        await _dbService.clearAllData();
      }

      String currentSection = '';
      List<String> headers = [];

      for (int i = 0; i < lines.length; i++) {
        final line = lines[i].trim();
        if (line.isEmpty) continue;

        if (line.startsWith('# PLANTS DATA')) {
          currentSection = 'plants';
          continue;
        } else if (line.startsWith('# CARE EVENTS DATA')) {
          currentSection = 'care_events';
          continue;
        } else if (line.startsWith('#')) {
          continue; // Skip other comments
        }

        final fields = _parseCsvLine(line);

        if (currentSection == 'plants' && line.contains('id,name,type')) {
          headers = fields;
          continue;
        } else if (currentSection == 'care_events' &&
            line.contains('id,plant_id,type')) {
          headers = fields;
          continue;
        }

        if (headers.isEmpty) continue;

        try {
          if (currentSection == 'plants') {
            final plant = _createPlantFromCsvFields(headers, fields);
            await _dbService.insertPlant(plant);
            plantsImported++;
          } else if (currentSection == 'care_events') {
            final event = _createCareEventFromCsvFields(headers, fields);
            await _dbService.insertCareEvent(event);
            careEventsImported++;
          }
        } catch (e) {
          errors.add('Line ${i + 1}: $e');
        }
      }

      return ImportResult(
        plantsImported: plantsImported,
        careEventsImported: careEventsImported,
        errors: errors,
        success: errors.isEmpty,
      );
    } catch (e) {
      return ImportResult(
        plantsImported: 0,
        careEventsImported: 0,
        errors: [e.toString()],
        success: false,
      );
    }
  }

  /// Parses a CSV line handling quoted fields
  List<String> _parseCsvLine(String line) {
    final fields = <String>[];
    final buffer = StringBuffer();
    bool inQuotes = false;

    for (int i = 0; i < line.length; i++) {
      final char = line[i];

      if (char == '"') {
        if (inQuotes && i + 1 < line.length && line[i + 1] == '"') {
          buffer.write('"');
          i++; // Skip next quote
        } else {
          inQuotes = !inQuotes;
        }
      } else if (char == ',' && !inQuotes) {
        fields.add(buffer.toString());
        buffer.clear();
      } else {
        buffer.write(char);
      }
    }

    fields.add(buffer.toString());
    return fields;
  }

  /// Creates Plant from CSV fields
  Plant _createPlantFromCsvFields(List<String> headers, List<String> fields) {
    final data = <String, String>{};
    for (int i = 0; i < headers.length && i < fields.length; i++) {
      data[headers[i]] = fields[i];
    }

    return Plant(
      id: data['id'] ?? '',
      name: data['name'] ?? '',
      type: data['type'] ?? '',
      lastWatered: DateTime.parse(
        data['last_watered'] ?? DateTime.now().toIso8601String(),
      ),
      createdAt: DateTime.parse(
        data['created_at'] ?? DateTime.now().toIso8601String(),
      ),
      notes: data['notes']?.isEmpty == true ? null : data['notes'],
      wateringInterval:
          data['watering_interval']?.isEmpty == true
              ? null
              : int.tryParse(data['watering_interval']!),
      userId: data['user_id']?.isEmpty == true ? null : data['user_id'],
    );
  }

  /// Creates CareEvent from CSV fields
  CareEvent _createCareEventFromCsvFields(
    List<String> headers,
    List<String> fields,
  ) {
    final data = <String, String>{};
    for (int i = 0; i < headers.length && i < fields.length; i++) {
      data[headers[i]] = fields[i];
    }

    return CareEvent(
      id: data['id']?.isEmpty == true ? null : data['id'],
      plantId: data['plant_id'] ?? '',
      type: data['type'] ?? '',
      timestamp: DateTime.parse(
        data['timestamp'] ?? DateTime.now().toIso8601String(),
      ),
      note: data['note']?.isEmpty == true ? null : data['note'],
      userId: data['user_id']?.isEmpty == true ? null : data['user_id'],
    );
  }

  /// Validates JSON import file format
  bool _isValidJsonImport(Map<String, dynamic> data) {
    return data.containsKey('data') &&
        data['data'] is Map<String, dynamic> &&
        (data['data']['plants'] is List || data['data']['care_events'] is List);
  }
}
