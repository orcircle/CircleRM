import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as path;

/// 配置工具类
class AppConfig {
  static final AppConfig _instance = AppConfig._internal();
  static late Map<String, dynamic> _config;
  static late File _configFile;
  static const String _configFileName = 'config.json';

  factory AppConfig() {
    return _instance;
  }

  AppConfig._internal();

  /// 初始化配置
  static Future<void> init({String? configDir}) async {
    // 设置配置目录
    final directory = configDir ?? _getDefaultConfigDirectory();
    await Directory(directory).create(recursive: true);
    _configFile = File(path.join(directory, _configFileName));

    // 加载配置
    if (await _configFile.exists()) {
      final content = await _configFile.readAsString();
      _config = json.decode(content) as Map<String, dynamic>;
    } else {
      _config = _getDefaultConfig();
      await saveConfig();
    }
  }

  /// 获取默认配置目录
  static String _getDefaultConfigDirectory() {
    if (Platform.isWindows) {
      return path.join(Platform.environment['APPDATA']!, 'CircleRM');
    } else {
      return path.join(Platform.environment['HOME']!, '.circle_rm');
    }
  }

  /// 获取默认配置
  static Map<String, dynamic> _getDefaultConfig() {
    return {
      'app': {
        'name': 'CircleRM',
        'version': '1.0.0',
        'environment': 'production'
      },
      'connection': {
        'defaultStrategy': 'PowerShell',
        'timeout': 30000,
        'retries': 3,
        'useHttps': false,
        'defaultPort': 5985
      },
      'security': {
        'useHttps': true,
        'validateCertificates': true,
        'encryptCredentials': true
      },
      'logging': {
        'level': 'INFO',
        'file': 'circle_rm.log',
        'maxSize': '10MB',
        'maxFiles': 5,
        'enableConsole': true
      },
      'ui': {
        'theme': 'system',
        'language': 'en',
        'fontSize': 14,
        'showLineNumbers': true
      }
    };
  }

  /// 保存配置
  static Future<void> saveConfig() async {
    await _configFile.writeAsString(
      const JsonEncoder.withIndent('  ').convert(_config),
    );
  }

  /// 获取配置值
  static T? get<T>(String key, [T? defaultValue]) {
    final keys = key.split('.');
    dynamic value = _config;

    for (final k in keys) {
      if (value is Map<String, dynamic> && value.containsKey(k)) {
        value = value[k];
      } else {
        return defaultValue;
      }
    }

    return value as T?;
  }

  /// 设置配置值
  static Future<void> set<T>(String key, T value) async {
    final keys = key.split('.');
    final lastKey = keys.removeLast();
    Map<String, dynamic> current = _config;

    for (final k in keys) {
      if (!current.containsKey(k)) {
        current[k] = <String, dynamic>{};
      }
      current = current[k] as Map<String, dynamic>;
    }

    current[lastKey] = value;
    await saveConfig();
  }

  /// 删除配置值
  static Future<void> remove(String key) async {
    final keys = key.split('.');
    final lastKey = keys.removeLast();
    Map<String, dynamic> current = _config;

    for (final k in keys) {
      if (!current.containsKey(k)) {
        return;
      }
      current = current[k] as Map<String, dynamic>;
    }

    current.remove(lastKey);
    await saveConfig();
  }

  /// 重置配置
  static Future<void> reset() async {
    _config = _getDefaultConfig();
    await saveConfig();
  }

  /// 获取所有配置
  static Map<String, dynamic> get all => Map<String, dynamic>.from(_config);

  /// 获取配置文件路径
  static String get configFilePath => _configFile.path;

  /// 检查配置是否存在
  static bool exists(String key) {
    final keys = key.split('.');
    dynamic value = _config;

    for (final k in keys) {
      if (value is Map<String, dynamic> && value.containsKey(k)) {
        value = value[k];
      } else {
        return false;
      }
    }

    return true;
  }
} 