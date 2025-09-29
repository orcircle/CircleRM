import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:async';
import 'package:path/path.dart' as path;
import 'package:encrypt/encrypt.dart';
import '../utils/logger.dart';

/// 成熟的 Session 管理器
/// 提供加密存储、自动清理、超时机制、会话恢复等功能
class SessionManager {
  static final SessionManager _instance = SessionManager._internal();
  factory SessionManager() => _instance;
  SessionManager._internal();

  static const String _sessionDir = 'sessions';
  static const String _encryptionKey = 'CircleRM_Session_Key_2024'; // 生产环境应从环境变量获取
  static const Duration _sessionTimeout = Duration(hours: 24);
  static const Duration _cleanupInterval = Duration(minutes: 30);
  
  Encrypter? _encrypter;
  IV? _iv;
  Timer? _cleanupTimer;
  final Map<String, Session> _activeSessions = {};
  bool _initialized = false;

  /// 初始化 Session 管理器
  Future<void> initialize() async {
    if (_initialized) {
      AppLogger.info('SessionManager already initialized');
      return;
    }

    try {
      // 初始化加密器
      final key = Key.fromUtf8(_encryptionKey.padRight(32));
      _iv = IV.fromLength(16);
      _encrypter = Encrypter(AES(key));

      // 创建 sessions 目录
      await _ensureSessionDirectory();

      // 启动自动清理定时器
      _startCleanupTimer();

      // 恢复现有会话
      await _restoreSessions();

      _initialized = true;
      AppLogger.info('SessionManager initialized successfully');
    } catch (e) {
      AppLogger.error('Failed to initialize SessionManager: $e');
      rethrow;
    }
  }

  /// 创建新会话
  Future<Session> createSession({
    required String host,
    required String username,
    required String password,
    required String transport,
    int port = 5985,
    bool useHttps = false,
  }) async {
    if (!_initialized) {
      await initialize();
    }

    try {
      final sessionId = _generateSessionId();
      final session = Session(
        id: sessionId,
        host: host,
        username: username,
        password: password,
        transport: transport,
        port: port,
        useHttps: useHttps,
        createdAt: DateTime.now(),
        lastUsed: DateTime.now(),
        status: SessionStatus.connected,
      );

      // 保存到内存和文件
      _activeSessions[sessionId] = session;
      await _saveSession(session);

      AppLogger.info('Session created: $sessionId for $host');
      return session;
    } catch (e) {
      AppLogger.error('Failed to create session: $e');
      rethrow;
    }
  }

  /// 获取会话
  Future<Session?> getSession(String sessionId) async {
    if (!_initialized) {
      await initialize();
    }

    try {
      // 先从内存获取
      var session = _activeSessions[sessionId];
      
      if (session == null) {
        // 从文件恢复
        session = await _loadSession(sessionId);
        if (session != null) {
          _activeSessions[sessionId] = session;
        }
      }

      if (session != null) {
        // 检查是否过期
        if (_isSessionExpired(session)) {
          await deleteSession(sessionId);
          return null;
        }

        // 更新最后使用时间
        session.lastUsed = DateTime.now();
        await _saveSession(session);
      }

      return session;
    } catch (e) {
      AppLogger.error('Failed to get session $sessionId: $e');
      return null;
    }
  }

  /// 更新会话状态
  Future<void> updateSessionStatus(String sessionId, SessionStatus status) async {
    if (!_initialized) {
      await initialize();
    }

    try {
      final session = await getSession(sessionId);
      if (session != null) {
        session.status = status;
        session.lastUsed = DateTime.now();
        await _saveSession(session);
        AppLogger.info('Session $sessionId status updated to: $status');
      }
    } catch (e) {
      AppLogger.error('Failed to update session status: $e');
    }
  }

  /// 删除会话
  Future<void> deleteSession(String sessionId) async {
    try {
      _activeSessions.remove(sessionId);
      await _deleteSessionFile(sessionId);
      AppLogger.info('Session deleted: $sessionId');
    } catch (e) {
      AppLogger.error('Failed to delete session $sessionId: $e');
    }
  }

  /// 获取所有活跃会话
  List<Session> getActiveSessions() {
    return _activeSessions.values.toList();
  }

  /// 清理过期会话
  Future<void> cleanupExpiredSessions() async {
    if (!_initialized) {
      return;
    }

    try {
      final expiredSessions = <String>[];
      
      for (final entry in _activeSessions.entries) {
        if (_isSessionExpired(entry.value)) {
          expiredSessions.add(entry.key);
        }
      }

      for (final sessionId in expiredSessions) {
        await deleteSession(sessionId);
      }

      if (expiredSessions.isNotEmpty) {
        AppLogger.info('Cleaned up ${expiredSessions.length} expired sessions');
      }
    } catch (e) {
      AppLogger.error('Failed to cleanup expired sessions: $e');
    }
  }

  /// 关闭 Session 管理器
  Future<void> dispose() async {
    try {
      _cleanupTimer?.cancel();
      
      // 清理所有会话
      final sessionIds = _activeSessions.keys.toList();
      for (final sessionId in sessionIds) {
        await deleteSession(sessionId);
      }

      _initialized = false;
      AppLogger.info('SessionManager disposed');
    } catch (e) {
      AppLogger.error('Failed to dispose SessionManager: $e');
    }
  }

  // 私有方法

  /// 生成唯一的会话 ID
  String _generateSessionId() {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final random = Random().nextInt(10000);
    return '${timestamp}_$random';
  }

  /// 确保 sessions 目录存在
  Future<void> _ensureSessionDirectory() async {
    final directory = Directory(_sessionDir);
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
  }

  /// 加密数据
  String _encrypt(String data) {
    if (_encrypter == null || _iv == null) {
      throw Exception('Encrypter not initialized');
    }
    return _encrypter!.encrypt(data, iv: _iv!).base64;
  }

  /// 解密数据
  String _decrypt(String encryptedData) {
    if (_encrypter == null || _iv == null) {
      throw Exception('Encrypter not initialized');
    }
    final encrypted = Encrypted.fromBase64(encryptedData);
    return _encrypter!.decrypt(encrypted, iv: _iv!);
  }

  /// 保存会话到文件
  Future<void> _saveSession(Session session) async {
    try {
      final sessionData = session.toJson();
      final encryptedData = _encrypt(jsonEncode(sessionData));
      
      final file = File('$_sessionDir/${session.id}.json');
      await file.writeAsString(encryptedData);
    } catch (e) {
      AppLogger.error('Failed to save session: $e');
      rethrow;
    }
  }

  /// 从文件加载会话
  Future<Session?> _loadSession(String sessionId) async {
    try {
      final file = File('$_sessionDir/$sessionId.json');
      if (!await file.exists()) {
        return null;
      }

      final encryptedData = await file.readAsString();
      final decryptedData = _decrypt(encryptedData);
      final sessionData = jsonDecode(decryptedData);
      
      return Session.fromJson(sessionData);
    } catch (e) {
      AppLogger.error('Failed to load session $sessionId: $e');
      return null;
    }
  }

  /// 删除会话文件
  Future<void> _deleteSessionFile(String sessionId) async {
    try {
      final file = File('$_sessionDir/$sessionId.json');
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      AppLogger.error('Failed to delete session file $sessionId: $e');
    }
  }

  /// 检查会话是否过期
  bool _isSessionExpired(Session session) {
    final now = DateTime.now();
    return now.difference(session.lastUsed) > _sessionTimeout;
  }

  /// 启动自动清理定时器
  void _startCleanupTimer() {
    _cleanupTimer = Timer.periodic(_cleanupInterval, (timer) {
      cleanupExpiredSessions();
    });
  }

  /// 恢复现有会话
  Future<void> _restoreSessions() async {
    try {
      final directory = Directory(_sessionDir);
      if (!await directory.exists()) {
        return;
      }

      final files = await directory.list().where((entity) => 
        entity is File && entity.path.endsWith('.json')
      ).toList();

      for (final file in files) {
        final sessionId = path.basenameWithoutExtension(file.path);
        final session = await _loadSession(sessionId);
        
        if (session != null && !_isSessionExpired(session)) {
          _activeSessions[sessionId] = session;
        } else if (session != null) {
          // 删除过期会话
          await _deleteSessionFile(sessionId);
        }
      }

      AppLogger.info('Restored ${_activeSessions.length} sessions');
    } catch (e) {
      AppLogger.error('Failed to restore sessions: $e');
    }
  }
}

/// 会话状态枚举
enum SessionStatus {
  connected,
  disconnected,
  error,
  expired,
}

/// 会话模型
class Session {
  final String id;
  final String host;
  final String username;
  final String password;
  final String transport;
  final int port;
  final bool useHttps;
  final DateTime createdAt;
  DateTime lastUsed;
  SessionStatus status;

  Session({
    required this.id,
    required this.host,
    required this.username,
    required this.password,
    required this.transport,
    required this.port,
    required this.useHttps,
    required this.createdAt,
    required this.lastUsed,
    required this.status,
  });

  /// 转换为 JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'host': host,
      'username': username,
      'password': password,
      'transport': transport,
      'port': port,
      'useHttps': useHttps,
      'createdAt': createdAt.toIso8601String(),
      'lastUsed': lastUsed.toIso8601String(),
      'status': status.name,
    };
  }

  /// 从 JSON 创建
  factory Session.fromJson(Map<String, dynamic> json) {
    return Session(
      id: json['id'],
      host: json['host'],
      username: json['username'],
      password: json['password'],
      transport: json['transport'],
      port: json['port'],
      useHttps: json['useHttps'],
      createdAt: DateTime.parse(json['createdAt']),
      lastUsed: DateTime.parse(json['lastUsed']),
      status: SessionStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => SessionStatus.disconnected,
      ),
    );
  }

  /// 获取会话信息摘要（不包含敏感信息）
  Map<String, dynamic> getSummary() {
    return {
      'id': id,
      'host': host,
      'username': username,
      'transport': transport,
      'port': port,
      'useHttps': useHttps,
      'createdAt': createdAt.toIso8601String(),
      'lastUsed': lastUsed.toIso8601String(),
      'status': status.name,
      'isExpired': DateTime.now().difference(lastUsed).inHours > 24,
    };
  }
} 