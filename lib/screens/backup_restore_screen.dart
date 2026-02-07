import 'package:flutter/material.dart';
import '../services/backup_service.dart';
import '../services/logger_service.dart';
import '../utils/animation_utils.dart';
import '../utils/feedback_utils.dart';

class BackupRestoreScreen extends StatefulWidget {
  const BackupRestoreScreen({super.key});

  @override
  State<BackupRestoreScreen> createState() => _BackupRestoreScreenState();
}

class _BackupRestoreScreenState extends State<BackupRestoreScreen>
    with TickerProviderStateMixin {
  final BackupService _backupService = BackupService();
  final LoggerService _logger = LoggerService();

  bool _isLoading = false;
  Map<String, dynamic>? _selectedBackup;
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Backup & Restore'),
        backgroundColor: Colors.green.shade50,
        foregroundColor: Colors.green.shade800,
        elevation: 0,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.green.shade50, Colors.white],
          ),
        ),
        child:
            _isLoading
                ? const Center(child: CircularProgressIndicator())
                : SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildBackupSection(),
                      const SizedBox(height: 24),
                      _buildRestoreSection(),
                      if (_selectedBackup != null) ...[
                        const SizedBox(height: 24),
                        _buildBackupPreview(),
                      ],
                    ],
                  ),
                ),
      ),
    );
  }

  Widget _buildBackupSection() {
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
                Icon(Icons.backup, color: Colors.green.shade600, size: 28),
                const SizedBox(width: 12),
                Text(
                  'Create Backup',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Colors.green.shade800,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Export all your plant data to a backup file for safekeeping.',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: Colors.grey.shade600),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: AnimatedButton(
                    onPressed: _createAndExportBackup,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.green.shade600,
                            Colors.green.shade500,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.save_alt, color: Colors.white),
                          SizedBox(width: 8),
                          Text(
                            'Export Backup',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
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
                    onPressed: _shareBackup,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.green.shade600),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.share, color: Colors.green.shade600),
                          const SizedBox(width: 8),
                          Text(
                            'Share Backup',
                            style: TextStyle(
                              color: Colors.green.shade600,
                              fontWeight: FontWeight.bold,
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
        ),
      ),
    );
  }

  Widget _buildRestoreSection() {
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
                Icon(Icons.restore, color: Colors.blue.shade600, size: 28),
                const SizedBox(width: 12),
                Text(
                  'Restore Data',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Colors.blue.shade800,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Import plant data from a backup file to restore your collection.',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: Colors.grey.shade600),
            ),
            const SizedBox(height: 20),
            AnimatedButton(
              onPressed: _selectBackupFile,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.blue.shade600, Colors.blue.shade500],
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.file_open, color: Colors.white),
                    SizedBox(width: 8),
                    Text(
                      'Select Backup File',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBackupPreview() {
    final backupInfo = _backupService.getBackupInfo(_selectedBackup!);
    final metadata = backupInfo['metadata'] as Map<String, dynamic>;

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
                Icon(Icons.preview, color: Colors.orange.shade600, size: 28),
                const SizedBox(width: 12),
                Text(
                  'Backup Preview',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Colors.orange.shade800,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildInfoRow('Version', backupInfo['version']),
            _buildInfoRow('Created', _formatDateTime(backupInfo['timestamp'])),
            _buildInfoRow('App Version', backupInfo['app_version']),
            if (metadata['total_plants'] != null)
              _buildInfoRow('Plants', '${metadata['total_plants']}'),
            if (metadata['total_care_events'] != null)
              _buildInfoRow('Care Events', '${metadata['total_care_events']}'),
            _buildInfoRow('Backup Type', metadata['backup_type'] ?? 'complete'),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: AnimatedButton(
                    onPressed: () => _restoreFromBackup(false),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.orange.shade600,
                            Colors.orange.shade500,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(8),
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
                    onPressed: () => _restoreFromBackup(true),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.red.shade600),
                        borderRadius: BorderRadius.circular(8),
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
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w500,
              color: Colors.grey.shade700,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade800,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDateTime(String isoString) {
    final dateTime = DateTime.parse(isoString);
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _createAndExportBackup() async {
    setState(() => _isLoading = true);

    try {
      final filePath = await _backupService.exportBackupToFile();

      if (mounted) {
        FeedbackUtils.showSuccessSnackbar(
          context,
          'Backup exported successfully!\nSaved to: ${filePath.split('/').last}',
        );
      }
    } catch (e) {
      _logger.error('Failed to create backup: $e');
      if (mounted) {
        FeedbackUtils.showErrorSnackbar(context, 'Failed to create backup: $e');
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _shareBackup() async {
    setState(() => _isLoading = true);

    try {
      await _backupService.shareBackup();

      if (mounted) {
        FeedbackUtils.showSuccessSnackbar(
          context,
          'Backup shared successfully!',
        );
      }
    } catch (e) {
      _logger.error('Failed to share backup: $e');
      if (mounted) {
        FeedbackUtils.showErrorSnackbar(context, 'Failed to share backup: $e');
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _selectBackupFile() async {
    setState(() => _isLoading = true);

    try {
      final backup = await _backupService.importBackupFromFile();

      setState(() {
        _selectedBackup = backup;
      });

      if (mounted) {
        FeedbackUtils.showSuccessSnackbar(
          context,
          'Backup file loaded successfully!',
        );
      }
    } catch (e) {
      _logger.error('Failed to select backup file: $e');
      if (mounted) {
        FeedbackUtils.showErrorSnackbar(
          context,
          'Failed to load backup file: $e',
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _restoreFromBackup(bool clearExisting) async {
    if (_selectedBackup == null) return;

    // Show confirmation dialog
    final confirmed = await _showRestoreConfirmation(clearExisting);
    if (!confirmed) return;

    setState(() => _isLoading = true);

    try {
      await _backupService.restoreFromBackup(
        _selectedBackup!,
        clearExisting: clearExisting,
      );

      if (mounted) {
        FeedbackUtils.showSuccessSnackbar(
          context,
          clearExisting
              ? 'Data restored successfully! All existing data was replaced.'
              : 'Data merged successfully! New data has been added.',
        );

        // Clear the selected backup
        setState(() {
          _selectedBackup = null;
        });
      }
    } catch (e) {
      _logger.error('Failed to restore from backup: $e');
      if (mounted) {
        FeedbackUtils.showErrorSnackbar(context, 'Failed to restore data: $e');
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<bool> _showRestoreConfirmation(bool clearExisting) async {
    return await showDialog<bool>(
          context: context,
          builder:
              (context) => AlertDialog(
                title: Text(
                  clearExisting ? 'Replace All Data?' : 'Merge Data?',
                ),
                content: Text(
                  clearExisting
                      ? 'This will permanently delete all your current plants and care events, replacing them with the backup data. This action cannot be undone.'
                      : 'This will add the backup data to your existing plants and care events. Duplicates may be created.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          clearExisting ? Colors.red : Colors.orange,
                    ),
                    child: Text(clearExisting ? 'Replace All' : 'Merge Data'),
                  ),
                ],
              ),
        ) ??
        false;
  }
}
