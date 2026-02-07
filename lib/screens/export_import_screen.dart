import 'package:flutter/material.dart';
import '../services/export_import_service.dart';
import '../services/logger_service.dart';
import '../services/offline_database_service.dart';
import '../models/plant.dart';
import '../utils/animation_utils.dart';
import '../utils/feedback_utils.dart';

class ExportImportScreen extends StatefulWidget {
  const ExportImportScreen({super.key});

  @override
  State<ExportImportScreen> createState() => _ExportImportScreenState();
}

class _ExportImportScreenState extends State<ExportImportScreen>
    with TickerProviderStateMixin {
  final ExportImportService _exportImportService = ExportImportService();
  final LoggerService _logger = LoggerService();
  final OfflineDatabaseService _dbService = OfflineDatabaseService();

  late TabController _tabController;
  bool _isLoading = false;

  // Export options
  ExportFormat _selectedFormat = ExportFormat.json;
  ExportDataType _selectedDataType = ExportDataType.both;
  DateTime? _startDate;
  DateTime? _endDate;
  List<Plant> _availablePlants = [];
  List<String> _selectedPlantIds = [];
  List<String> _selectedCareTypes = [];

  // Available care types
  final List<String> _availableCareTypes = [
    'watering',
    'fertilizing',
    'pruning',
    'repotting',
    'pest_control',
    'cleaning',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadAvailablePlants();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAvailablePlants() async {
    try {
      final plants = await _dbService.getAllPlants();
      setState(() {
        _availablePlants = plants;
      });
    } catch (e) {
      _logger.error('Error loading plants: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Export & Import'),
        backgroundColor: Colors.blue.shade50,
        foregroundColor: Colors.blue.shade800,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.blue.shade800,
          unselectedLabelColor: Colors.blue.shade400,
          indicatorColor: Colors.blue.shade600,
          tabs: const [
            Tab(icon: Icon(Icons.file_upload), text: 'Export'),
            Tab(icon: Icon(Icons.file_download), text: 'Import'),
          ],
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.blue.shade50, Colors.white],
          ),
        ),
        child:
            _isLoading
                ? const Center(child: CircularProgressIndicator())
                : TabBarView(
                  controller: _tabController,
                  children: [_buildExportTab(), _buildImportTab()],
                ),
      ),
    );
  }

  Widget _buildExportTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader('Export Options', Icons.settings),
          const SizedBox(height: 16),
          _buildFormatSelection(),
          const SizedBox(height: 16),
          _buildDataTypeSelection(),
          const SizedBox(height: 16),
          _buildDateRangeFilter(),
          const SizedBox(height: 16),
          _buildPlantFilter(),
          const SizedBox(height: 16),
          _buildCareTypeFilter(),
          const SizedBox(height: 24),
          _buildExportActions(),
        ],
      ),
    );
  }

  Widget _buildImportTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader('Import Data', Icons.file_download),
          const SizedBox(height: 16),
          _buildImportInfo(),
          const SizedBox(height: 24),
          _buildImportActions(),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: Colors.blue.shade600, size: 28),
        const SizedBox(width: 12),
        Text(
          title,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            color: Colors.blue.shade800,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildFormatSelection() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Export Format',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildFormatOption(
                    ExportFormat.json,
                    'JSON',
                    'Structured data format, best for backup and restore',
                    Icons.code,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildFormatOption(
                    ExportFormat.csv,
                    'CSV',
                    'Spreadsheet format, best for analysis',
                    Icons.table_chart,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFormatOption(
    ExportFormat format,
    String title,
    String description,
    IconData icon,
  ) {
    final isSelected = _selectedFormat == format;

    return AnimatedButton(
      onPressed: () => setState(() => _selectedFormat = format),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(
            color: isSelected ? Colors.blue.shade600 : Colors.grey.shade300,
            width: 2,
          ),
          borderRadius: BorderRadius.circular(12),
          color: isSelected ? Colors.blue.shade50 : Colors.white,
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: isSelected ? Colors.blue.shade600 : Colors.grey.shade600,
              size: 32,
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: isSelected ? Colors.blue.shade800 : Colors.grey.shade800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              description,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDataTypeSelection() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Data to Export',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildDataTypeOption(
              ExportDataType.both,
              'Plants & Care Events',
              Icons.eco,
            ),
            _buildDataTypeOption(
              ExportDataType.plants,
              'Plants Only',
              Icons.local_florist,
            ),
            _buildDataTypeOption(
              ExportDataType.careEvents,
              'Care Events Only',
              Icons.event_note,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDataTypeOption(
    ExportDataType dataType,
    String title,
    IconData icon,
  ) {
    return RadioListTile<ExportDataType>(
      value: dataType,
      groupValue: _selectedDataType,
      onChanged: (value) => setState(() => _selectedDataType = value!),
      title: Row(
        children: [
          Icon(icon, color: Colors.blue.shade600),
          const SizedBox(width: 8),
          Text(title),
        ],
      ),
      activeColor: Colors.blue.shade600,
    );
  }

  Widget _buildDateRangeFilter() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Date Range Filter (Optional)',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildDateSelector(
                    'Start Date',
                    _startDate,
                    (date) => setState(() => _startDate = date),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildDateSelector(
                    'End Date',
                    _endDate,
                    (date) => setState(() => _endDate = date),
                  ),
                ),
              ],
            ),
            if (_startDate != null || _endDate != null) ...[
              const SizedBox(height: 12),
              AnimatedButton(
                onPressed:
                    () => setState(() {
                      _startDate = null;
                      _endDate = null;
                    }),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.clear, size: 16),
                      SizedBox(width: 4),
                      Text('Clear Dates'),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDateSelector(
    String label,
    DateTime? selectedDate,
    Function(DateTime) onDateSelected,
  ) {
    return AnimatedButton(
      onPressed: () async {
        final date = await showDatePicker(
          context: context,
          initialDate: selectedDate ?? DateTime.now(),
          firstDate: DateTime(2020),
          lastDate: DateTime.now(),
        );
        if (date != null) {
          onDateSelected(date);
        }
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 4),
            Text(
              selectedDate != null
                  ? '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}'
                  : 'Select date',
              style: TextStyle(
                fontWeight:
                    selectedDate != null ? FontWeight.w600 : FontWeight.normal,
                color:
                    selectedDate != null ? Colors.black : Colors.grey.shade500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlantFilter() {
    if (_availablePlants.isEmpty) return const SizedBox.shrink();

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Plant Filter (Optional)',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (_selectedPlantIds.isNotEmpty)
                  TextButton(
                    onPressed: () => setState(() => _selectedPlantIds.clear()),
                    child: const Text('Clear All'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              _selectedPlantIds.isEmpty
                  ? 'All plants will be included'
                  : '${_selectedPlantIds.length} plants selected',
              style: TextStyle(color: Colors.grey.shade600),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children:
                  _availablePlants
                      .map((plant) => _buildPlantChip(plant))
                      .toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlantChip(Plant plant) {
    final isSelected = _selectedPlantIds.contains(plant.id);

    return FilterChip(
      label: Text(plant.name),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          if (selected) {
            _selectedPlantIds.add(plant.id);
          } else {
            _selectedPlantIds.remove(plant.id);
          }
        });
      },
      selectedColor: Colors.blue.shade100,
      checkmarkColor: Colors.blue.shade600,
    );
  }

  Widget _buildCareTypeFilter() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Care Type Filter (Optional)',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (_selectedCareTypes.isNotEmpty)
                  TextButton(
                    onPressed: () => setState(() => _selectedCareTypes.clear()),
                    child: const Text('Clear All'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              _selectedCareTypes.isEmpty
                  ? 'All care types will be included'
                  : '${_selectedCareTypes.length} care types selected',
              style: TextStyle(color: Colors.grey.shade600),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children:
                  _availableCareTypes
                      .map((type) => _buildCareTypeChip(type))
                      .toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCareTypeChip(String careType) {
    final isSelected = _selectedCareTypes.contains(careType);

    return FilterChip(
      label: Text(careType.replaceAll('_', ' ').toUpperCase()),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          if (selected) {
            _selectedCareTypes.add(careType);
          } else {
            _selectedCareTypes.remove(careType);
          }
        });
      },
      selectedColor: Colors.green.shade100,
      checkmarkColor: Colors.green.shade600,
    );
  }

  Widget _buildExportActions() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: AnimatedButton(
                onPressed: _exportData,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.blue.shade600, Colors.blue.shade500],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.save_alt, color: Colors.white),
                      SizedBox(width: 8),
                      Text(
                        'Export to File',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AnimatedButton(
                onPressed: _shareExport,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.blue.shade600, width: 2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.share, color: Colors.blue.shade600),
                      const SizedBox(width: 8),
                      Text(
                        'Share Export',
                        style: TextStyle(
                          color: Colors.blue.shade600,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildImportInfo() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.info_outline, color: Colors.blue.shade600),
                const SizedBox(width: 8),
                Text(
                  'Import Information',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildInfoItem(
              'Supported Formats',
              'JSON and CSV files exported from this app',
              Icons.file_present,
            ),
            _buildInfoItem(
              'Data Safety',
              'Choose to merge with existing data or replace all data',
              Icons.security,
            ),
            _buildInfoItem(
              'Validation',
              'All imported data is validated before being saved',
              Icons.verified,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoItem(String title, String description, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.blue.shade400, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImportActions() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: AnimatedButton(
                onPressed: () => _importData(false),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.green.shade600, Colors.green.shade500],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.merge_type, color: Colors.white),
                      SizedBox(width: 8),
                      Text(
                        'Merge Data',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AnimatedButton(
                onPressed: () => _importData(true),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.red.shade600, width: 2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.restore_page, color: Colors.red.shade600),
                      const SizedBox(width: 8),
                      Text(
                        'Replace All',
                        style: TextStyle(
                          color: Colors.red.shade600,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _exportData() async {
    setState(() => _isLoading = true);

    try {
      final options = ExportOptions(
        format: _selectedFormat,
        dataType: _selectedDataType,
        dateRange:
            (_startDate != null || _endDate != null)
                ? DateRangeFilter(startDate: _startDate, endDate: _endDate)
                : null,
        plantIds: _selectedPlantIds.isEmpty ? null : _selectedPlantIds,
        careTypes: _selectedCareTypes.isEmpty ? null : _selectedCareTypes,
      );

      final filePath = await _exportImportService.exportData(options);

      if (mounted) {
        FeedbackUtils.showSuccessSnackbar(
          context,
          'Data exported successfully!\nSaved to: ${filePath.split('/').last}',
        );
      }
    } catch (e) {
      _logger.error('Export failed: $e');
      if (mounted) {
        FeedbackUtils.showErrorSnackbar(context, 'Export failed: $e');
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _shareExport() async {
    setState(() => _isLoading = true);

    try {
      final options = ExportOptions(
        format: _selectedFormat,
        dataType: _selectedDataType,
        dateRange:
            (_startDate != null || _endDate != null)
                ? DateRangeFilter(startDate: _startDate, endDate: _endDate)
                : null,
        plantIds: _selectedPlantIds.isEmpty ? null : _selectedPlantIds,
        careTypes: _selectedCareTypes.isEmpty ? null : _selectedCareTypes,
      );

      await _exportImportService.shareExport(options);

      if (mounted) {
        FeedbackUtils.showSuccessSnackbar(
          context,
          'Export shared successfully!',
        );
      }
    } catch (e) {
      _logger.error('Share export failed: $e');
      if (mounted) {
        FeedbackUtils.showErrorSnackbar(context, 'Share failed: $e');
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _importData(bool replaceExisting) async {
    // Show confirmation dialog for replace all
    if (replaceExisting) {
      final confirmed = await _showReplaceConfirmation();
      if (!confirmed) return;
    }

    setState(() => _isLoading = true);

    try {
      final result = await _exportImportService.importData(
        replaceExisting: replaceExisting,
      );

      if (mounted) {
        if (result.success) {
          FeedbackUtils.showSuccessSnackbar(
            context,
            'Import completed!\n${result.plantsImported} plants, ${result.careEventsImported} care events imported',
          );
        } else {
          FeedbackUtils.showErrorSnackbar(
            context,
            'Import completed with errors:\n${result.errors.join('\n')}',
          );
        }
      }
    } catch (e) {
      _logger.error('Import failed: $e');
      if (mounted) {
        FeedbackUtils.showErrorSnackbar(context, 'Import failed: $e');
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<bool> _showReplaceConfirmation() async {
    return await showDialog<bool>(
          context: context,
          builder:
              (context) => AlertDialog(
                title: const Text('Replace All Data?'),
                content: const Text(
                  'This will permanently delete all your current plants and care events, replacing them with the imported data. This action cannot be undone.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                    ),
                    child: const Text('Replace All'),
                  ),
                ],
              ),
        ) ??
        false;
  }
}
