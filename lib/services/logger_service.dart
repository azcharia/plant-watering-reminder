import 'package:flutter/foundation.dart';

enum LogLevel { debug, info, warning, error }

class LoggerService {
  static final LoggerService _instance = LoggerService._internal();
  factory LoggerService() => _instance;
  LoggerService._internal();

  static const String _tag = 'PlantWateringApp';

  void debug(String message, [String? tag]) {
    _log(LogLevel.debug, message, tag);
  }

  void info(String message, [String? tag]) {
    _log(LogLevel.info, message, tag);
  }

  void warning(String message, [String? tag]) {
    _log(LogLevel.warning, message, tag);
  }

  void error(
    String message, [
    String? tag,
    Object? error,
    StackTrace? stackTrace,
  ]) {
    _log(LogLevel.error, message, tag);
    if (error != null) {
      _log(LogLevel.error, 'Error details: $error', tag);
    }
    if (stackTrace != null) {
      _log(LogLevel.error, 'Stack trace: $stackTrace', tag);
    }
  }

  void _log(LogLevel level, String message, [String? tag]) {
    if (kDebugMode) {
      final timestamp = DateTime.now().toIso8601String();
      final logTag = tag ?? _tag;
      final levelStr = level.name.toUpperCase().padRight(7);

      // Use debugPrint for better performance in debug mode
      debugPrint('[$timestamp] [$levelStr] [$logTag] $message');
    }
  }
}
