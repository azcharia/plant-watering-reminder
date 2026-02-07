import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:plant_watering_reminder/services/logger_service.dart';

/// Service to monitor network connectivity status
class ConnectivityService {
  static final ConnectivityService _instance = ConnectivityService._internal();
  factory ConnectivityService() => _instance;
  ConnectivityService._internal();

  final Connectivity _connectivity = Connectivity();
  final _logger = LoggerService();

  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  final StreamController<bool> _connectionStatusController =
      StreamController<bool>.broadcast();

  bool _isConnected = false;
  bool get isConnected => _isConnected;

  /// Stream of connectivity status changes
  Stream<bool> get connectionStatusStream => _connectionStatusController.stream;

  /// Initialize connectivity monitoring
  Future<void> initialize() async {
    try {
      // Check initial connectivity status
      final connectivityResults = await _connectivity.checkConnectivity();
      _updateConnectionStatus(connectivityResults);

      // Listen for connectivity changes
      _connectivitySubscription = _connectivity.onConnectivityChanged.listen(
        _updateConnectionStatus,
        onError: (error) {
          _logger.error('Connectivity stream error: $error');
        },
      );

      _logger.info('Connectivity service initialized');
    } catch (e) {
      _logger.error('Error initializing connectivity service: $e');
    }
  }

  /// Update connection status based on connectivity results
  void _updateConnectionStatus(List<ConnectivityResult> results) {
    final wasConnected = _isConnected;

    // Check if any of the results indicate connectivity
    _isConnected = results.any(
      (result) =>
          result == ConnectivityResult.mobile ||
          result == ConnectivityResult.wifi ||
          result == ConnectivityResult.ethernet ||
          result == ConnectivityResult.vpn,
    );

    _logger.info(
      'Connectivity status changed: $_isConnected (was: $wasConnected)',
    );

    // Notify listeners if status changed
    if (_isConnected != wasConnected) {
      _connectionStatusController.add(_isConnected);

      if (_isConnected) {
        _logger.info('Device came online');
      } else {
        _logger.info('Device went offline');
      }
    }
  }

  /// Check current connectivity status
  Future<bool> checkConnectivity() async {
    try {
      final connectivityResults = await _connectivity.checkConnectivity();
      _updateConnectionStatus(connectivityResults);
      return _isConnected;
    } catch (e) {
      _logger.error('Error checking connectivity: $e');
      return false;
    }
  }

  /// Wait for internet connection
  Future<void> waitForConnection({
    Duration timeout = const Duration(seconds: 30),
  }) async {
    if (_isConnected) return;

    _logger.info('Waiting for internet connection...');

    final completer = Completer<void>();
    late StreamSubscription<bool> subscription;

    subscription = connectionStatusStream.listen((isConnected) {
      if (isConnected) {
        subscription.cancel();
        completer.complete();
      }
    });

    // Set up timeout
    Timer(timeout, () {
      if (!completer.isCompleted) {
        subscription.cancel();
        completer.completeError(
          TimeoutException('Connection timeout', timeout),
        );
      }
    });

    try {
      await completer.future;
      _logger.info('Internet connection established');
    } catch (e) {
      _logger.warning('Timeout waiting for internet connection');
      rethrow;
    }
  }

  /// Get connectivity type as string
  String getConnectivityType() {
    if (!_isConnected) return 'none';

    // This is a simplified version - in practice you might want to track the actual type
    return 'connected';
  }

  /// Dispose of resources
  void dispose() {
    _connectivitySubscription?.cancel();
    _connectionStatusController.close();
    _logger.info('Connectivity service disposed');
  }
}
