import 'dart:developer' as developer;
import 'package:flutter/foundation.dart';

/// AppLogger - Comprehensive logging utility for debugging
/// 
/// Usage:
/// - AppLogger.info('ClassName', 'Method message');
/// - AppLogger.error('ClassName', 'Error occurred', error: e, stackTrace: st);
/// - AppLogger.network('API', 'POST /login', data: {'email': 'user@example.com'});
class AppLogger {
  static const bool _enableLogs = kDebugMode; // Only log in debug mode
  
  static const String _resetColor = '\x1B[0m';
  static const String _redColor = '\x1B[31m';
  static const String _greenColor = '\x1B[32m';
  static const String _yellowColor = '\x1B[33m';
  static const String _blueColor = '\x1B[34m';
  static const String _magentaColor = '\x1B[35m';
  static const String _cyanColor = '\x1B[36m';

  /// Log general information
  static void info(String tag, String message, {dynamic data}) {
    if (!_enableLogs) return;
    final logMessage = _formatMessage(tag, message, data);
    developer.log(
      '$_blueColor[INFO]$_resetColor $logMessage',
      name: 'Gizilens',
      time: DateTime.now(),
    );
    if (kDebugMode) {
      print('$_blueColor[INFO]$_resetColor [$tag] $message ${data != null ? '\nData: $data' : ''}');
    }
  }

  /// Log success events
  static void success(String tag, String message, {dynamic data}) {
    if (!_enableLogs) return;
    final logMessage = _formatMessage(tag, message, data);
    developer.log(
      '$_greenColor[SUCCESS]$_resetColor $logMessage',
      name: 'Gizilens',
      time: DateTime.now(),
    );
    if (kDebugMode) {
      print('$_greenColor[SUCCESS]$_resetColor [$tag] $message ${data != null ? '\nData: $data' : ''}');
    }
  }

  /// Log warnings
  static void warning(String tag, String message, {dynamic data}) {
    if (!_enableLogs) return;
    final logMessage = _formatMessage(tag, message, data);
    developer.log(
      '$_yellowColor[WARNING]$_resetColor $logMessage',
      name: 'Gizilens',
      time: DateTime.now(),
      level: 900,
    );
    if (kDebugMode) {
      print('$_yellowColor[WARNING]$_resetColor [$tag] $message ${data != null ? '\nData: $data' : ''}');
    }
  }

  /// Log errors
  static void error(String tag, String message, {dynamic error, StackTrace? stackTrace, dynamic data}) {
    if (!_enableLogs) return;
    final logMessage = _formatMessage(tag, message, data);
    developer.log(
      '$_redColor[ERROR]$_resetColor $logMessage',
      name: 'Gizilens',
      time: DateTime.now(),
      level: 1000,
      error: error,
      stackTrace: stackTrace,
    );
    if (kDebugMode) {
      print('$_redColor[ERROR]$_resetColor [$tag] $message');
      if (data != null) print('Data: $data');
      if (error != null) print('Error: $error');
      if (stackTrace != null) print('StackTrace:\n$stackTrace');
    }
  }

  /// Log network requests/responses
  static void network(String tag, String message, {dynamic data, int? statusCode}) {
    if (!_enableLogs) return;
    final statusInfo = statusCode != null ? ' [Status: $statusCode]' : '';
    final logMessage = _formatMessage(tag, message + statusInfo, data);
    developer.log(
      '$_cyanColor[NETWORK]$_resetColor $logMessage',
      name: 'Gizilens',
      time: DateTime.now(),
    );
    if (kDebugMode) {
      print('$_cyanColor[NETWORK]$_resetColor [$tag] $message$statusInfo ${data != null ? '\nData: $data' : ''}');
    }
  }

  /// Log navigation events
  static void navigation(String from, String to, {dynamic params}) {
    if (!_enableLogs) return;
    final message = 'Navigating: $from → $to';
    final logMessage = _formatMessage('Navigation', message, params);
    developer.log(
      '$_magentaColor[NAVIGATION]$_resetColor $logMessage',
      name: 'Gizilens',
      time: DateTime.now(),
    );
    if (kDebugMode) {
      print('$_magentaColor[NAVIGATION]$_resetColor $message ${params != null ? '\nParams: $params' : ''}');
    }
  }

  /// Log state changes
  static void state(String tag, String message, {dynamic oldState, dynamic newState}) {
    if (!_enableLogs) return;
    developer.log(
      '$_yellowColor[STATE]$_resetColor [$tag] $message',
      name: 'Gizilens',
      time: DateTime.now(),
    );
    if (kDebugMode) {
      print('$_yellowColor[STATE]$_resetColor [$tag] $message');
      if (oldState != null) print('Old State: $oldState');
      if (newState != null) print('New State: $newState');
    }
  }

  /// Log user actions
  static void action(String tag, String action, {dynamic data}) {
    if (!_enableLogs) return;
    final logMessage = _formatMessage(tag, 'Action: $action', data);
    developer.log(
      '$_greenColor[ACTION]$_resetColor $logMessage',
      name: 'Gizilens',
      time: DateTime.now(),
    );
    if (kDebugMode) {
      print('$_greenColor[ACTION]$_resetColor [$tag] $action ${data != null ? '\nData: $data' : ''}');
    }
  }

  /// Log database operations
  static void database(String operation, String table, {dynamic data}) {
    if (!_enableLogs) return;
    final message = '$operation on $table';
    final logMessage = _formatMessage('Database', message, data);
    developer.log(
      '$_magentaColor[DATABASE]$_resetColor $logMessage',
      name: 'Gizilens',
      time: DateTime.now(),
    );
    if (kDebugMode) {
      print('$_magentaColor[DATABASE]$_resetColor $message ${data != null ? '\nData: $data' : ''}');
    }
  }

  /// Format message with data
  static String _formatMessage(String tag, String message, dynamic data) {
    final buffer = StringBuffer();
    buffer.write('[$tag] $message');
    if (data != null) {
      buffer.write(' | Data: ${data.toString()}');
    }
    return buffer.toString();
  }

  /// Print a separator line for better readability
  static void separator() {
    if (!_enableLogs) return;
    if (kDebugMode) {
      print('═' * 80);
    }
  }

  /// Print section header
  static void section(String title) {
    if (!_enableLogs) return;
    if (kDebugMode) {
      separator();
      print('║ $title');
      separator();
    }
  }
}
