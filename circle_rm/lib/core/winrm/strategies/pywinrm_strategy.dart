import 'dart:convert';
import 'dart:io';
import 'dart:async';
import '../connection_strategy.dart';
import '../../models/host.dart';
import '../../models/credential.dart';
import '../../models/session.dart';
import '../../utils/logger.dart';

/// PyWinRM strategy implementation using daemon mode.
/// 
/// This strategy uses a persistent Python daemon process to maintain
/// true persistent WinRM sessions using pypsrp library.
/// Each session maintains its RunspacePool in memory for maximum performance.
class PyWinRMStrategy implements WinRMConnectionStrategy {
  static const String _pythonScript = 'python/winrm_client_fixed.py';
  
  static Process? _daemonProcess;
  static final Map<String, WinRMSession> _sessions = {};
  static final Map<String, String> _sessionDirectories = {}; // Track session directories
  static StreamController<String> _responseController = StreamController<String>.broadcast();
  static bool _isInitialized = false;
  static final Map<String, StreamController<String>> _activeStreams = {};
  
  
  @override
  String get name => 'PyWinRM Daemon';

  @override
  String get description => '使用 Python pypsrp 守护进程实现真正的持久 WinRM 会话';

  @override
  bool get isAvailable => _checkAvailability();



  /// Check if the PyWinRM strategy is available
  bool _checkAvailability() {
    try {
      // Check if the Python script exists
      final scriptFile = File(_pythonScript);
      if (!scriptFile.existsSync()) {
        AppLogger.warning('PyWinRM script not found: $_pythonScript');
        return false;
      }

      // Test if python command works
      final testResult = Process.runSync('python', ['--version']);
      
      if (testResult.exitCode != 0) {
        AppLogger.warning('WinRM daemon executable test failed');
        return false;
      }

      AppLogger.info('PyWinRM daemon strategy is available');
      return true;
    } catch (e) {
      AppLogger.error('Failed to check PyWinRM availability: $e');
      return false;
    }
  }

  /// Initialize the daemon process
  Future<void> _initializeDaemon() async {
    if (_isInitialized && _daemonProcess != null) {
      return;
    }

    try {
      AppLogger.info('Starting WinRM daemon process...');
      
      _daemonProcess = await Process.start(
        'python',
        [_pythonScript],
        mode: ProcessStartMode.normal,
        environment: {'PYTHONIOENCODING': 'utf-8'},
      ).timeout(const Duration(seconds: 5));

      // Listen to daemon responses
      _daemonProcess!.stdout
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .listen((line) {
        if (line.trim().isNotEmpty) {
          _responseController.add(line);
        }
      });

      // Listen to daemon errors
      _daemonProcess!.stderr
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .listen((line) {
        if (line.trim().isNotEmpty) {
          AppLogger.warning('Daemon stderr: $line');
        }
      });

      // Wait for ready signal
      final readyCompleter = Completer<void>();
      late StreamSubscription readySubscription;
      
      readySubscription = _responseController.stream.listen((line) {
        try {
          final response = jsonDecode(line) as Map<String, dynamic>;
          if (response['action'] == 'ready' && response['success'] == true) {
            readySubscription.cancel();
            readyCompleter.complete();
          }
        } catch (e) {
          // Ignore parse errors during startup
        }
      });
      
      // Wait for ready signal with timeout
      await readyCompleter.future.timeout(const Duration(seconds: 3));

      _isInitialized = true;
      AppLogger.info('WinRM daemon process started and ready');
      
    } catch (e) {
      AppLogger.error('Failed to start daemon process: $e');
      _daemonProcess?.kill();
      _daemonProcess = null;
      _isInitialized = false;
      throw Exception('Failed to start daemon process: $e');
    }
  }

  /// Send command to daemon and wait for response
  Future<Map<String, dynamic>> _sendCommand(Map<String, dynamic> command) async {
    await _initializeDaemon();

    if (_daemonProcess == null) {
      throw Exception('Daemon process not available');
    }

    final completer = Completer<Map<String, dynamic>>();
    late StreamSubscription subscription;
    final outputBuffer = StringBuffer();
    String? currentDirectory;
    bool isStreamingCommand = command['action'] == 'execute';

    // Send command
    final commandJson = jsonEncode(command);
    _daemonProcess!.stdin.writeln(commandJson);

    // Listen for response
    subscription = _responseController.stream.listen((line) {
      try {
        final response = jsonDecode(line) as Map<String, dynamic>;
        
        // Check if this is the response we're waiting for
        final action = response['action'] as String?;
        final requestAction = command['action'] as String?;
        
        if (action == requestAction) {
          // Non-streaming response (connect, disconnect, list, etc.)
          subscription.cancel();
          completer.complete(response);
        } else if (action == 'execute_stream' && requestAction == 'execute') {
          // Streaming response for execute command
          final type = response['type'] as String?;
          final data = response['data'] as String?;
          
          switch (type) {
            case 'stdout':
            case 'stderr':
              if (data != null) {
                outputBuffer.write(data);
              }
              break;
            case 'complete':
              subscription.cancel();
              currentDirectory = response['current_directory'] as String?;
              final success = response['success'] as bool? ?? false;
              
              // Return combined result in traditional format
              completer.complete({
                'success': success,
                'stdout': outputBuffer.toString(),
                'stderr': '',
                'current_directory': currentDirectory,
              });
              break;
            case 'error':
              subscription.cancel();
              completer.complete({
                'success': false,
                'error': data ?? 'Unknown error',
              });
              break;
            case 'interrupted':
              subscription.cancel();
              completer.complete({
                'success': false,
                'error': 'Command was interrupted',
              });
              break;
          }
        } else if (action == 'ready') {
          // Ignore ready messages
        }
      } catch (e) {
        AppLogger.warning('Failed to parse daemon response: $line');
      }
    });

    // Timeout after 30 seconds
    Timer(const Duration(seconds: 30), () {
      if (!completer.isCompleted) {
        subscription.cancel();
        completer.complete({'success': false, 'error': 'Timeout'});
      }
    });

    return completer.future;
  }

  /// Convert authentication type to transport string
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

  @override
  Future<WinRMSession> connect({required Host host, required WinRMCredential credential}) async {
    AppLogger.info('Establishing PyWinRM daemon connection to ${host.computerName}');
    
    try {
      final response = await _sendCommand({
        'action': 'connect',
        'host': host.computerName,
        'username': credential.fullUsername,
        'password': credential.password,
        'transport': _getTransportString(credential.authType),
        'port': host.port,
        'use_https': host.useSSL,
      });

      if (response['success'] != true) {
        throw Exception(response['error'] ?? 'Connection failed');
      }

      final sessionId = response['session_id'] as String;
      final currentDirectory = response['current_directory'] as String?;

      final session = WinRMSession(
        id: sessionId,
        name: 'PyWinRM Daemon Session',
        host: host,
        credential: credential,
        state: SessionState.connected,
        lastConnected: DateTime.now(),
        description: 'Daemon managed session @ ${currentDirectory ?? 'Unknown'}',
      );

      _sessions[sessionId] = session;
      if (currentDirectory != null) {
        _sessionDirectories[sessionId] = currentDirectory;
      }
      AppLogger.info('PyWinRM daemon connection established: $sessionId @ $currentDirectory');
      
      return session;
      
    } catch (e) {
      AppLogger.error('PyWinRM daemon connection error: $e');
      throw Exception('Connection failed: $e');
    }
  }

  @override
  Future<String> executeCommand(WinRMSession session, String command) async {
    AppLogger.info('Executing command on session ${session.id}: $command');
    
    try {
      final response = await _sendCommand({
        'action': 'execute',
        'session_id': session.id,
        'command': command,
      });

      if (response['success'] != true) {
        throw Exception(response['error'] ?? 'Command execution failed');
      }

      final stdout = response['stdout'] as String? ?? '';
      final stderr = response['stderr'] as String? ?? '';
      final currentDirectory = response['current_directory'] as String?;

      // Update session description with current directory
      if (currentDirectory != null) {
        _sessionDirectories[session.id] = currentDirectory;
        _sessions[session.id] = session.copyWith(
          description: 'Daemon managed session @ $currentDirectory',
        );
      }

      // Combine stdout and stderr
      final output = stdout.isNotEmpty ? stdout : stderr;
      
      AppLogger.info('Command executed successfully on ${session.id}');
      return output.trim();
      
    } catch (e) {
      AppLogger.error('Command execution error on ${session.id}: $e');
      throw Exception('Command execution failed: $e');
    }
  }

  @override
  Future<void> disconnect(WinRMSession session) async {
    AppLogger.info('Disconnecting session ${session.id}');
    
    try {
      final response = await _sendCommand({
        'action': 'disconnect',
        'session_id': session.id,
      });

      if (response['success'] != true) {
        AppLogger.warning('Disconnect warning: ${response['error']}');
      }

      _sessions.remove(session.id);
      _sessionDirectories.remove(session.id);
      AppLogger.info('Session ${session.id} disconnected');
      
    } catch (e) {
      AppLogger.error('Disconnect error for ${session.id}: $e');
      // Still remove from local cache even if daemon disconnect failed
      _sessions.remove(session.id);
      _sessionDirectories.remove(session.id);
    }
  }

  Future<List<String>> getAvailableComputers() async {
    // This would require additional implementation in the daemon
    return [];
  }

  Future<bool> testConnection(Host host, WinRMCredential credential) async {
    try {
      final session = await connect(host: host, credential: credential);
      await executeCommand(session, 'hostname');
      await disconnect(session);
      return true;
    } catch (e) {
      AppLogger.error('Connection test failed: $e');
      return false;
    }
  }

  /// Get current directory for a session
  String? getCurrentDirectory(String sessionId) {
    return _sessionDirectories[sessionId];
  }

  /// Get all active sessions managed by this daemon
  Future<List<Map<String, dynamic>>> getActiveSessions() async {
    try {
      final response = await _sendCommand({'action': 'list'});
      
      if (response['success'] == true) {
        return List<Map<String, dynamic>>.from(response['sessions'] ?? []);
      }
      
      return [];
    } catch (e) {
      AppLogger.error('Failed to get active sessions: $e');
      return [];
    }
  }

  /// Cleanup daemon process
  static Future<void> cleanup() async {
    if (_daemonProcess != null) {
      try {
        // Send exit command
        _daemonProcess!.stdin.writeln(jsonEncode({'action': 'exit'}));
        await _daemonProcess!.stdin.flush();
        
        // Wait a bit for graceful shutdown
        await Future.delayed(const Duration(seconds: 1));
        
        // Force kill if still running
        _daemonProcess!.kill();
        
      } catch (e) {
        AppLogger.warning('Error during daemon cleanup: $e');
      }
      
      _daemonProcess = null;
      _isInitialized = false;
      _sessions.clear();
      _sessionDirectories.clear();
    }
    
          if (!_responseController.isClosed) {
        await _responseController.close();
  }

      // Create a new controller for next use
      _responseController = StreamController<String>.broadcast();
  }

  /// Execute command with streaming output
  Stream<String> executeCommandStream(WinRMSession session, String command) {
    final controller = StreamController<String>();
    final jobId = DateTime.now().millisecondsSinceEpoch.toString();
    
    _activeStreams[jobId] = controller;
    
    // Send streaming command
    _sendStreamCommand({
      'action': 'execute',
      'session_id': session.id,
      'command': command,
      'stream': true,
    }, controller, jobId);
    
    return controller.stream;
  }

  /// Send streaming command and handle responses
  Future<void> _sendStreamCommand(
    Map<String, dynamic> command, 
    StreamController<String> controller, 
    String jobId
  ) async {
    try {
      await _initializeDaemon();

      if (_daemonProcess == null) {
        controller.addError('Daemon process not available');
        return;
      }

      // Send command
      final commandJson = jsonEncode(command);
      _daemonProcess!.stdin.writeln(commandJson);

      // Listen for streaming responses
      late StreamSubscription subscription;
      subscription = _responseController.stream.listen((line) {
        try {
          final response = jsonDecode(line) as Map<String, dynamic>;
          final action = response['action'] as String?;
          final responseJobId = response['job_id'] as String?;
          
          if (action == 'execute_stream' && responseJobId == jobId) {
            final type = response['type'] as String?;
            final data = response['data'] as String?;
            
            switch (type) {
              case 'stdout':
              case 'stderr':
                if (data != null) {
                  controller.add(data);
                }
                break;
              case 'complete':
                subscription.cancel();
                controller.close();
                _activeStreams.remove(jobId);
                
                // Update session directory if available
                final currentDir = response['current_directory'] as String?;
                if (currentDir != null) {
                  final sessionId = response['session_id'] as String?;
                  if (sessionId != null) {
                    _sessionDirectories[sessionId] = currentDir;
                  }
                }
                break;
              case 'error':
                subscription.cancel();
                controller.addError(data ?? 'Unknown error');
                _activeStreams.remove(jobId);
                break;
              case 'interrupted':
                subscription.cancel();
                controller.close();
                _activeStreams.remove(jobId);
                break;
            }
          }
        } catch (e) {
          AppLogger.warning('Failed to parse stream response: $line');
        }
      });

      // Set timeout for the stream
      Timer(const Duration(minutes: 30), () {
        if (_activeStreams.containsKey(jobId)) {
          subscription.cancel();
          controller.addError('Stream timeout');
          _activeStreams.remove(jobId);
        }
      });

    } catch (e) {
      controller.addError('Failed to send stream command: $e');
    }
  }

  /// Interrupt a running command
  Future<bool> interruptCommand(String sessionId, String jobId) async {
    try {
      final response = await _sendCommand({
        'action': 'interrupt',
        'session_id': sessionId,
        'job_id': jobId,
      });

      return response['success'] == true;
    } catch (e) {
      AppLogger.error('Failed to interrupt command: $e');
      return false;
    }
  }
} 