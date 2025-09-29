import 'dart:async';
import 'dart:convert';
import 'dart:io';
import '../models/session.dart';
import '../models/host.dart';
import '../models/credential.dart';
import '../utils/logger.dart';

/// WinRM守护进程管理器 - 实例化版本，解决静态变量问题
class WinRMDaemonManager {
  static const String _pythonScript = 'python/winrm_client.py';
  
  // 实例变量代替静态变量
  Process? _daemonProcess;
  final Map<String, WinRMSession> _sessions = {};
  final Map<String, String> _sessionDirectories = {};
  StreamController<String>? _responseController;
  bool _isInitialized = false;
  final Map<String, StreamController<String>> _activeStreams = {};
  
  // 并发控制
  final Completer<void> _initCompleter = Completer<void>();
  bool _isInitializing = false;
  
  /// 单例模式确保每个应用实例只有一个管理器
  static WinRMDaemonManager? _instance;
  static WinRMDaemonManager get instance {
    _instance ??= WinRMDaemonManager._internal();
    return _instance!;
  }
  
  WinRMDaemonManager._internal();

  /// 初始化守护进程
  Future<void> initialize() async {
    if (_isInitialized) return;
    
    if (_isInitializing) {
      await _initCompleter.future;
      return;
    }
    
    _isInitializing = true;
    
    try {
      AppLogger.info('初始化WinRM守护进程管理器...');
      
      // 检查Python脚本存在性
      final scriptFile = File(_pythonScript);
      if (!scriptFile.existsSync()) {
        throw Exception('Python脚本不存在: $_pythonScript');
      }
      
      // 启动守护进程
      _daemonProcess = await Process.start(
        'python',
        [_pythonScript],
        mode: ProcessStartMode.normal,
        environment: {'PYTHONIOENCODING': 'utf-8'},
      ).timeout(const Duration(seconds: 10));
      
      // 初始化响应控制器
      _responseController = StreamController<String>.broadcast();
      
      // 监听守护进程输出
      _setupDaemonListeners();
      
      // 等待ready信号
      await _waitForReady();
      
      _isInitialized = true;
      _initCompleter.complete();
      
      AppLogger.info('WinRM守护进程管理器初始化完成');
      
    } catch (e) {
      AppLogger.error('守护进程初始化失败: $e');
      await _cleanup();
      _initCompleter.completeError(e);
      rethrow;
    } finally {
      _isInitializing = false;
    }
  }
  
  /// 设置守护进程监听器
  void _setupDaemonListeners() {
    if (_daemonProcess == null || _responseController == null) return;
    
    // 监听标准输出
    _daemonProcess!.stdout
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen(
          (line) {
            if (line.trim().isNotEmpty) {
              _responseController!.add(line);
            }
          },
          onError: (error) {
            AppLogger.error('守护进程stdout错误: $error');
          },
        );
    
    // 监听错误输出
    _daemonProcess!.stderr
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen(
          (line) {
            if (line.trim().isNotEmpty) {
              AppLogger.warning('守护进程stderr: $line');
            }
          },
          onError: (error) {
            AppLogger.error('守护进程stderr监听错误: $error');
          },
        );
    
    // 监听进程退出
    _daemonProcess!.exitCode.then((exitCode) {
      AppLogger.warning('守护进程退出，退出码: $exitCode');
      _markAsUninitialized();
    });
  }
  
  /// 等待守护进程ready信号
  Future<void> _waitForReady() async {
    if (_responseController == null) {
      throw Exception('响应控制器未初始化');
    }
    
    final completer = Completer<void>();
    late StreamSubscription subscription;
    
    subscription = _responseController!.stream.listen((line) {
      try {
        final response = jsonDecode(line) as Map<String, dynamic>;
        if (response['action'] == 'ready' && response['success'] == true) {
          subscription.cancel();
          completer.complete();
        }
      } catch (e) {
        // 忽略解析错误，等待正确的ready消息
      }
    });
    
    // 超时处理
    Timer(const Duration(seconds: 5), () {
      if (!completer.isCompleted) {
        subscription.cancel();
        completer.completeError('等待ready信号超时');
      }
    });
    
    await completer.future;
  }
  
  /// 发送命令到守护进程
  Future<Map<String, dynamic>> sendCommand(Map<String, dynamic> command) async {
    await initialize();
    
    if (_daemonProcess == null || _responseController == null) {
      throw Exception('守护进程不可用');
    }
    
    final completer = Completer<Map<String, dynamic>>();
    late StreamSubscription subscription;
    final commandId = DateTime.now().millisecondsSinceEpoch.toString();
    
    // 为命令添加ID以避免响应混乱
    command['command_id'] = commandId;
    
    try {
      // 发送命令
      final commandJson = jsonEncode(command);
      _daemonProcess!.stdin.writeln(commandJson);
      await _daemonProcess!.stdin.flush();
      
      // 监听响应
      subscription = _responseController!.stream.listen((line) {
        try {
          final response = jsonDecode(line) as Map<String, dynamic>;
          final responseCommandId = response['command_id'] as String?;
          
          // 只处理对应的响应
          if (responseCommandId == commandId || 
              response['action'] == command['action']) {
            subscription.cancel();
            completer.complete(response);
          }
        } catch (e) {
          AppLogger.warning('解析守护进程响应失败: $line');
        }
      });
      
      // 超时处理
      Timer(const Duration(seconds: 30), () {
        if (!completer.isCompleted) {
          subscription.cancel();
          completer.complete({
            'success': false,
            'error': '命令执行超时',
          });
        }
      });
      
    } catch (e) {
      subscription.cancel();
      completer.completeError('发送命令失败: $e');
    }
    
    return completer.future;
  }
  
  /// 建立连接
  Future<WinRMSession> connect({
    required Host host,
    required WinRMCredential credential,
  }) async {
    final response = await sendCommand({
      'action': 'connect',
      'host': host.computerName,
      'username': credential.fullUsername,
      'password': credential.password,
      'transport': _getTransportString(credential.authType),
      'port': host.port,
      'use_https': host.useSSL,
    });
    
    if (response['success'] != true) {
      throw Exception(response['error'] ?? '连接失败');
    }
    
    final sessionId = response['session_id'] as String;
    final currentDirectory = response['current_directory'] as String?;
    
    final session = WinRMSession(
      id: sessionId,
      name: 'WinRM会话',
      host: host,
      credential: credential,
      state: SessionState.connected,
      lastConnected: DateTime.now(),
      description: '守护进程会话 @ ${currentDirectory ?? "未知"}',
    );
    
    _sessions[sessionId] = session;
    if (currentDirectory != null) {
      _sessionDirectories[sessionId] = currentDirectory;
    }
    
    AppLogger.info('连接建立成功: $sessionId');
    return session;
  }
  
  /// 执行命令
  Future<String> executeCommand(WinRMSession session, String command) async {
    final response = await sendCommand({
      'action': 'execute',
      'session_id': session.id,
      'command': command,
    });
    
    if (response['success'] != true) {
      throw Exception(response['error'] ?? '命令执行失败');
    }
    
    final stdout = response['stdout'] as String? ?? '';
    final stderr = response['stderr'] as String? ?? '';
    final currentDirectory = response['current_directory'] as String?;
    
    // 更新会话目录
    if (currentDirectory != null) {
      _sessionDirectories[session.id] = currentDirectory;
      _sessions[session.id] = session.copyWith(
        description: '守护进程会话 @ $currentDirectory',
      );
    }
    
    return stdout.isNotEmpty ? stdout : stderr;
  }
  
  /// 断开连接
  Future<void> disconnect(WinRMSession session) async {
    try {
      final response = await sendCommand({
        'action': 'disconnect',
        'session_id': session.id,
      });
      
      if (response['success'] != true) {
        AppLogger.warning('断开连接警告: ${response['error']}');
      }
    } catch (e) {
      AppLogger.error('断开连接错误: $e');
    } finally {
      // 无论如何都要清理本地状态
      _sessions.remove(session.id);
      _sessionDirectories.remove(session.id);
    }
  }
  
  /// 获取当前目录
  String? getCurrentDirectory(String sessionId) {
    return _sessionDirectories[sessionId];
  }
  
  /// 检查是否已初始化
  bool get isInitialized => _isInitialized;
  
  /// 获取活跃会话数量
  int get activeSessionCount => _sessions.length;
  
  /// 标记为未初始化（进程异常退出时调用）
  void _markAsUninitialized() {
    _isInitialized = false;
    _sessions.clear();
    _sessionDirectories.clear();
    _activeStreams.clear();
  }
  
  /// 清理资源
  Future<void> _cleanup() async {
    try {
      // 关闭响应控制器
      if (_responseController != null && !_responseController!.isClosed) {
        await _responseController!.close();
      }
      
      // 关闭活跃流
      for (final stream in _activeStreams.values) {
        if (!stream.isClosed) {
          await stream.close();
        }
      }
      _activeStreams.clear();
      
      // 终止守护进程
      if (_daemonProcess != null) {
        // 尝试优雅退出
        try {
          _daemonProcess!.stdin.writeln(jsonEncode({'action': 'exit'}));
          await _daemonProcess!.stdin.flush();
          await Future.delayed(const Duration(seconds: 1));
        } catch (e) {
          // 忽略退出命令错误
        }
        
        // 强制终止
        _daemonProcess!.kill();
        _daemonProcess = null;
      }
      
    } catch (e) {
      AppLogger.error('清理资源时出错: $e');
    }
    
    _isInitialized = false;
    _sessions.clear();
    _sessionDirectories.clear();
  }
  
  /// 销毁管理器
  Future<void> dispose() async {
    await _cleanup();
    _instance = null;
  }
  
  /// 转换认证类型
  String _getTransportString(AuthType authType) {
    switch (authType) {
      case AuthType.ntlm:
        return 'ntlm';
      case AuthType.kerberos:
        return 'kerberos';
      case AuthType.basic:
        return 'basic';
      default:
        return 'ntlm';
    }
  }
}
