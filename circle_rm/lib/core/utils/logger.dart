import 'dart:io';
import 'package:logging/logging.dart';
import 'package:path/path.dart' as path;

/// 日志工具类
class AppLogger {
  static final AppLogger _instance = AppLogger._internal();
  static late Logger _logger;
  static late File _logFile;
  static const String _logFileName = 'circle_rm.log';
  static bool _enableConsole = false;

  factory AppLogger() {
    return _instance;
  }

  AppLogger._internal();

  /// 初始化日志
  static Future<void> init({
    String? logDir,
    Level logLevel = Level.INFO,
    bool enableConsole = false,
  }) async {
    _enableConsole = enableConsole;
    // 设置日志目录
    final directory = logDir ?? _getDefaultLogDirectory();
    await Directory(directory).create(recursive: true);
    _logFile = File(path.join(directory, _logFileName));

    // 配置日志
    Logger.root.level = logLevel;
    _logger = Logger('CircleRM');

    // 添加处理器
    Logger.root.onRecord.listen((record) {
      final message = '${record.time}: ${record.level.name}: ${record.message}';
      if (_enableConsole) {
        print(message);
      }
      // 文件输出
      _logFile.writeAsStringSync('$message\n', mode: FileMode.append);
    });
  }

  /// 获取默认日志目录
  static String _getDefaultLogDirectory() {
    if (Platform.isWindows) {
      return path.join(Platform.environment['APPDATA']!, 'CircleRM', 'logs');
    } else {
      return path.join(Platform.environment['HOME']!, '.circle_rm', 'logs');
    }
  }

  /// 记录信息日志
  static void info(String message) {
    _logger.info(message);
  }

  /// 记录警告日志
  static void warning(String message) {
    _logger.warning(message);
  }

  /// 记录错误日志
  static void error(String message, [Object? error, StackTrace? stackTrace]) {
    _logger.severe(message, error, stackTrace);
  }

  /// 记录调试日志
  static void debug(String message) {
    _logger.fine(message);
  }

  /// 记录详细日志
  static void verbose(String message) {
    _logger.finest(message);
  }

  /// 记录命令执行日志
  static void logCommand(String sessionId, String command, String output) {
    _logger.info('''
Session: $sessionId
Command: $command
Output:
$output
----------------------------------------''');
  }

  /// 记录会话事件
  static void logSessionEvent(String sessionId, String event, {String? details}) {
    _logger.info('''
Session: $sessionId
Event: $event${details != null ? '\nDetails: $details' : ''}
----------------------------------------''');
  }

  /// 记录异常
  static void logException(String context, Object error, StackTrace stackTrace) {
    _logger.severe('''
Context: $context
Error: $error
Stack trace:
$stackTrace
----------------------------------------''');
  }

  /// 清理旧日志
  static Future<void> cleanOldLogs({Duration maxAge = const Duration(days: 30)}) async {
    try {
      final directory = Directory(path.dirname(_logFile.path));
      final now = DateTime.now();
      
      await for (final entity in directory.list()) {
        if (entity is File && path.extension(entity.path) == '.log') {
          final stat = await entity.stat();
          final age = now.difference(stat.modified);
          
          if (age > maxAge) {
            await entity.delete();
            info('Deleted old log file: ${entity.path}');
          }
        }
      }
    } catch (e, stackTrace) {
      error('Failed to clean old logs', e, stackTrace);
    }
  }

  /// 获取日志文件路径
  static String get logFilePath => _logFile.path;

  /// 获取当前日志级别
  static Level get logLevel => Logger.root.level;

  /// 设置日志级别
  static set logLevel(Level level) {
    Logger.root.level = level;
  }
}