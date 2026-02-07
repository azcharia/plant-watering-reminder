import 'package:flutter/material.dart';
import 'package:plant_watering_reminder/services/sync_service.dart';
import 'package:plant_watering_reminder/services/connectivity_service.dart';
import 'package:plant_watering_reminder/utils/animation_utils.dart';
import 'package:plant_watering_reminder/utils/feedback_utils.dart';

/// Widget to display sync status and allow manual sync
class SyncStatusWidget extends StatefulWidget {
  final bool showDetails;
  final VoidCallback? onSyncComplete;

  const SyncStatusWidget({
    super.key,
    this.showDetails = false,
    this.onSyncComplete,
  });

  @override
  State<SyncStatusWidget> createState() => _SyncStatusWidgetState();
}

class _SyncStatusWidgetState extends State<SyncStatusWidget> {
  final SyncService _syncService = SyncService();
  final ConnectivityService _connectivity = ConnectivityService();

  bool _isLoading = false;
  Map<String, dynamic>? _syncStatus;

  @override
  void initState() {
    super.initState();
    _loadSyncStatus();

    // Listen for connectivity changes
    _connectivity.connectionStatusStream.listen((_) {
      if (mounted) {
        _loadSyncStatus();
      }
    });
  }

  Future<void> _loadSyncStatus() async {
    if (!mounted) return;

    try {
      final status = await _syncService.getSyncStatus();
      if (mounted) {
        setState(() {
          _syncStatus = status;
        });
      }
    } catch (e) {
      // Handle error silently for status widget
    }
  }

  Future<void> _forceSyncNow() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final success = await _syncService.forceSyncNow();

      if (mounted) {
        if (success) {
          FeedbackUtils.showSuccessSnackbar(
            context,
            'Sync completed successfully!',
          );
          widget.onSyncComplete?.call();
        } else {
          FeedbackUtils.showErrorSnackbar(
            context,
            'Sync failed. Please check your connection.',
          );
        }

        await _loadSyncStatus();
      }
    } catch (e) {
      if (mounted) {
        FeedbackUtils.showErrorSnackbar(context, 'Sync error: ${e.toString()}');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_syncStatus == null) {
      return const SizedBox.shrink();
    }

    final isConnected = _syncStatus!['isConnected'] as bool? ?? false;
    final isSyncing = _syncStatus!['isSyncing'] as bool? ?? false;
    final pendingPlants = _syncStatus!['pendingPlants'] as int? ?? 0;
    final pendingEvents = _syncStatus!['pendingCareEvents'] as int? ?? 0;
    final totalPending = pendingPlants + pendingEvents;

    if (!widget.showDetails && totalPending == 0 && isConnected) {
      return const SizedBox.shrink();
    }

    return AnimationUtils.staggeredListItem(
      Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _getSyncStatusColor(
            isConnected,
            totalPending,
          ).withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _getSyncStatusColor(
              isConnected,
              totalPending,
            ).withOpacity(0.3),
          ),
        ),
        child: Column(
          children: [
            Row(
              children: [
                _buildStatusIcon(isConnected, isSyncing, totalPending),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _getSyncStatusText(
                          isConnected,
                          isSyncing,
                          totalPending,
                        ),
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                          color: _getSyncStatusColor(isConnected, totalPending),
                        ),
                      ),
                      if (widget.showDetails && totalPending > 0) ...[
                        const SizedBox(height: 4),
                        Text(
                          _getPendingDetailsText(pendingPlants, pendingEvents),
                          style: Theme.of(
                            context,
                          ).textTheme.bodySmall?.copyWith(
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurface.withOpacity(0.6),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (isConnected && !isSyncing && totalPending > 0)
                  _buildSyncButton(),
              ],
            ),
            if (widget.showDetails) ...[
              const SizedBox(height: 12),
              _buildDetailedStatus(
                isConnected,
                isSyncing,
                pendingPlants,
                pendingEvents,
              ),
            ],
          ],
        ),
      ),
      0,
    );
  }

  Widget _buildStatusIcon(bool isConnected, bool isSyncing, int totalPending) {
    if (_isLoading || isSyncing) {
      return const PulseLoadingIndicator(size: 20);
    }

    IconData icon;
    Color color;

    if (!isConnected) {
      icon = Icons.cloud_off;
      color = Colors.orange;
    } else if (totalPending > 0) {
      icon = Icons.sync_problem;
      color = Colors.orange;
    } else {
      icon = Icons.cloud_done;
      color = Colors.green;
    }

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: AnimationUtils.normalDuration,
      curve: AnimationUtils.bounceCurve,
      builder: (context, value, child) {
        return Transform.scale(
          scale: value,
          child: Icon(icon, color: color, size: 20),
        );
      },
    );
  }

  Widget _buildSyncButton() {
    return AnimatedButton(
      onPressed: _isLoading ? null : _forceSyncNow,
      backgroundColor: Theme.of(context).colorScheme.primary,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_isLoading) ...[
            const SizedBox(
              width: 12,
              height: 12,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ),
            const SizedBox(width: 6),
          ] else ...[
            const Icon(Icons.sync, size: 14, color: Colors.white),
            const SizedBox(width: 4),
          ],
          Text(
            _isLoading ? 'Syncing...' : 'Sync Now',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailedStatus(
    bool isConnected,
    bool isSyncing,
    int pendingPlants,
    int pendingEvents,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface.withOpacity(0.5),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _buildDetailItem(
                  'Connection',
                  isConnected ? 'Online' : 'Offline',
                  isConnected ? Icons.wifi : Icons.wifi_off,
                  isConnected ? Colors.green : Colors.red,
                ),
              ),
              Expanded(
                child: _buildDetailItem(
                  'Status',
                  isSyncing ? 'Syncing' : 'Ready',
                  isSyncing ? Icons.sync : Icons.check_circle,
                  isSyncing ? Colors.blue : Colors.green,
                ),
              ),
            ],
          ),
          if (pendingPlants > 0 || pendingEvents > 0) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                if (pendingPlants > 0)
                  Expanded(
                    child: _buildDetailItem(
                      'Plants',
                      '$pendingPlants pending',
                      Icons.eco,
                      Colors.orange,
                    ),
                  ),
                if (pendingEvents > 0)
                  Expanded(
                    child: _buildDetailItem(
                      'Events',
                      '$pendingEvents pending',
                      Icons.event,
                      Colors.orange,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDetailItem(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
              ),
            ),
            Text(
              value,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Color _getSyncStatusColor(bool isConnected, int totalPending) {
    if (!isConnected) return Colors.orange;
    if (totalPending > 0) return Colors.orange;
    return Colors.green;
  }

  String _getSyncStatusText(
    bool isConnected,
    bool isSyncing,
    int totalPending,
  ) {
    if (isSyncing) return 'Syncing data...';
    if (!isConnected) return 'Offline mode';
    if (totalPending > 0) return 'Changes pending sync';
    return 'All data synced';
  }

  String _getPendingDetailsText(int pendingPlants, int pendingEvents) {
    final parts = <String>[];
    if (pendingPlants > 0) parts.add('$pendingPlants plants');
    if (pendingEvents > 0) parts.add('$pendingEvents events');
    return parts.join(', ');
  }
}
