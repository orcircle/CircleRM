import '../utils/logger.dart';
import '../models/credential.dart';
import '../models/host.dart';
import '../models/session.dart';
import '../winrm/connection_factory.dart';
import '../winrm/connection_strategy.dart';
import 'session_manager.dart';

/// 连接服务 - 使用成熟的 Session 管理器
class ConnectionService {
  static final ConnectionService _instance = ConnectionService._internal();
  factory ConnectionService() => _instance;
  ConnectionService._internal();

  final SessionManager _sessionManager = SessionManager();
  final ConnectionFactory _connectionFactory = ConnectionFactory();
  WinRMConnectionStrategy? _currentStrategy;
  WinRMSession? _currentSession;

  /// 初始化连接服务
  Future<void> initialize() async {
    try {
      await _sessionManager.initialize();
      AppLogger.info('ConnectionService initialized successfully');
    } catch (e) {
      AppLogger.error('Failed to initialize ConnectionService: $e');
      rethrow;
    }
  }

  /// 连接到远程主机
  Future<WinRMSession> connect({
    required Host host,
    required WinRMCredential credential,
    required String strategyType,
  }) async {
    try {
      AppLogger.info('Establishing $strategyType connection to ${host.computerName}');

      // 创建连接策略
      _currentStrategy = _connectionFactory.createStrategy(strategyType);

      // 建立连接
      _currentSession = await _currentStrategy!.connect(
        host: host,
        credential: credential,
      );

      AppLogger.info('Connection established successfully. Session ID: ${_currentSession!.id}');
      return _currentSession!;
    } catch (e) {
      AppLogger.error('Connection failed: $e');
      rethrow;
    }
  }

  /// 执行命令
  Future<String> executeCommand(String command) async {
    if (_currentStrategy == null || _currentSession == null) {
      throw Exception('No active connection. Please connect first.');
    }

    try {
      AppLogger.info('Executing command via ${_currentStrategy!.runtimeType}: $command');

      // 执行命令
      final result = await _currentStrategy!.executeCommand(_currentSession!, command);

      AppLogger.info('Command executed successfully');
      return result;
    } catch (e) {
      AppLogger.error('Command execution failed: $e');
      rethrow;
    }
  }

  /// 断开连接
  Future<void> disconnect() async {
    try {
      if (_currentStrategy != null && _currentSession != null) {
        // 断开连接
        await _currentStrategy!.disconnect(_currentSession!);

        AppLogger.info('Connection disconnected successfully');
      }

      _currentStrategy = null;
      _currentSession = null;
    } catch (e) {
      AppLogger.error('Failed to disconnect: $e');
      rethrow;
  }
  }

  /// 获取当前会话
  WinRMSession? get currentSession => _currentSession;

  /// 获取当前连接策略
  WinRMConnectionStrategy? get currentStrategy => _currentStrategy;

  /// 关闭连接服务
  Future<void> dispose() async {
    try {
      await disconnect();
      await _sessionManager.dispose();
      AppLogger.info('ConnectionService disposed');
    } catch (e) {
      AppLogger.error('Failed to dispose ConnectionService: $e');
    }
  }
} 