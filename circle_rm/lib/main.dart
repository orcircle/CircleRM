import 'package:flutter/material.dart';
import 'core/models/host.dart';
import 'core/models/credential.dart';
import 'core/services/connection_service.dart';
import 'core/utils/logger.dart';
import 'dart:convert';
import 'dart:io';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppLogger.init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CircleRM - WinRM Client',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.blue,
          foregroundColor: Colors.white,
        ),
      ),
      home: const CircleRMPage(),
    );
  }
}

class CircleRMPage extends StatefulWidget {
  const CircleRMPage({super.key});

  @override
  State<CircleRMPage> createState() => _CircleRMPageState();
}

class _CircleRMPageState extends State<CircleRMPage> {
  final _connectionService = ConnectionService();

  // 控制器
  final _computerNameController = TextEditingController(text: 'sgsmasuatweb3');
  final _domainController = TextEditingController(text: 'KNS');
  final _usernameController = TextEditingController(text: 'adminmesdauat');
  final _passwordController = TextEditingController(text: 'g5%wNfx&&GR0h');
  final _commandController = TextEditingController();
  final _portController = TextEditingController(text: '5985');

  // 状态变量
  bool _isConnecting = false;
  bool _isConnected = false;
  bool _isExecuting = false;
  bool _useSSL = false;
  String _output = '';
  String _status = '未连接';
  String? _sessionId;

  // 命令历史
  final List<String> _commandHistory = [];
  int _historyIndex = -1;

  late Process _process;
  late Stream<String> _stdoutLines;

  @override
  void initState() {
    super.initState();
    _initializeService();
  }

  Future<void> _initializeService() async {
    try {
      await _connectionService.initialize();
      _addOutput('✅ CircleRM 服务初始化成功');
    } catch (e) {
      _addOutput('❌ 服务初始化失败: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('CircleRM - WinRM 客户端'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _clearOutput,
            tooltip: '清空输出',
          ),
        ],
      ),
      body: Row(
        children: [
          // 左侧连接面板
          Expanded(
            flex: 1,
            child: _buildConnectionPanel(),
          ),
          // 右侧交互面板
          Expanded(
            flex: 2,
            child: _buildInteractionPanel(),
          ),
        ],
      ),
      // 完全移除 floatingActionButton 属性
    );
  }

  Widget _buildConnectionPanel() {
    return Card(
      margin: const EdgeInsets.all(8.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '连接配置',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 16),

            // 主机配置
            TextField(
              controller: _computerNameController,
              decoration: const InputDecoration(
                labelText: '计算机名/IP',
                prefixIcon: Icon(Icons.computer),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),

            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _portController,
                    decoration: const InputDecoration(
                      labelText: '端口',
                      prefixIcon: Icon(Icons.settings_ethernet),
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: SwitchListTile(
                    title: const Text('HTTPS'),
                    value: _useSSL,
                    onChanged: (value) {
                      setState(() {
                        _useSSL = value;
                        if (value) {
                          _portController.text = '5986';
                        } else {
                          _portController.text = '5985';
                        }
                      });
                    },
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // 认证配置
            TextField(
              controller: _domainController,
              decoration: const InputDecoration(
                labelText: '域名',
                prefixIcon: Icon(Icons.domain),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),

            TextField(
              controller: _usernameController,
              decoration: const InputDecoration(
                labelText: '用户名',
                prefixIcon: Icon(Icons.person),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),

            TextField(
              controller: _passwordController,
              decoration: const InputDecoration(
                labelText: '密码',
                prefixIcon: Icon(Icons.lock),
                border: OutlineInputBorder(),
              ),
              obscureText: true,
            ),
            const SizedBox(height: 16),

            // 连接按钮
            ElevatedButton.icon(
              onPressed: _isConnecting ? null : _connect,
              icon: _isConnecting 
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.power_settings_new),
              label: Text(_isConnecting ? '连接中...' : '连接'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
            const SizedBox(height: 8),

            ElevatedButton.icon(
              onPressed: _isConnected ? _disconnect : null,
              icon: const Icon(Icons.power_settings_new),
              label: const Text('断开'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
            const SizedBox(height: 16),

            // 状态显示
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _isConnected ? Colors.green.shade50 : Colors.grey.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: _isConnected ? Colors.green : Colors.grey,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '连接状态',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _status,
                    style: TextStyle(
                      color: _isConnected ? Colors.green : Colors.grey,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (_sessionId != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      '会话ID: ${_sessionId!.substring(0, 8)}...',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInteractionPanel() {
    return Card(
      margin: const EdgeInsets.all(8.0),
      child: Column(
        children: [
          // 命令输入区域
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _commandController,
                    decoration: InputDecoration(
                      labelText: '输入命令',
                      prefixIcon: const Icon(Icons.terminal),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.history),
                        onPressed: _showCommandHistory,
                      ),
                      border: const OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _executeCommand(),
                    enabled: _isConnected,
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: _isConnected && !_isExecuting ? _executeCommand : null,
                  icon: _isExecuting 
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.play_arrow),
                  label: Text(_isExecuting ? '执行中...' : '执行'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                  ),
                ),
              ],
            ),
          ),

          // 快速命令按钮
          if (_isConnected) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Wrap(
                spacing: 8,
                children: [
                  _buildQuickCommandButton('whoami', '用户信息'),
                  _buildQuickCommandButton('hostname', '主机名'),
                  _buildQuickCommandButton('ipconfig', '网络配置'),
                  _buildQuickCommandButton('dir', '目录列表'),
                  _buildQuickCommandButton('Get-Process', '进程列表'),
                  _buildQuickCommandButton('Get-Service', '服务列表'),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // 输出区域
          Expanded(
            child: Container(
              margin: const EdgeInsets.all(16.0),
              padding: const EdgeInsets.all(12.0),
              decoration: BoxDecoration(
                color: Colors.black87,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade600),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.terminal, color: Colors.white, size: 16),
                      const SizedBox(width: 8),
                      Text(
                        '输出',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.clear, color: Colors.white, size: 16),
                        onPressed: _clearOutput,
                        tooltip: '清空输出',
                      ),
                    ],
                  ),
                  const Divider(color: Colors.grey),
                  Expanded(
                    child: SingleChildScrollView(
                      child: SelectableText(
                        _output.isEmpty ? '等待连接...' : _output,
                        style: const TextStyle(
                          color: Colors.white,
                          fontFamily: 'Consolas',
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickCommandButton(String command, String label) {
    return ElevatedButton(
      onPressed: _isExecuting ? null : () {
        _commandController.text = command;
        _executeCommand();
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.grey.shade200,
        foregroundColor: Colors.black87,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      child: Text(label),
    );
  }

  Future<void> _connect() async {
    if (_computerNameController.text.isEmpty ||
        _usernameController.text.isEmpty ||
        _passwordController.text.isEmpty) {
      _showError('请填写完整的连接信息');
      return;
    }

    setState(() {
      _isConnecting = true;
      _status = '连接中...';
    });

    try {
      _addOutput('🔌 正在连接到 ${_computerNameController.text}...');

      final host = Host(
        id: DateTime.now().toString(),
        name: _computerNameController.text,
        computerName: _computerNameController.text,
        domain: _domainController.text,
        port: int.tryParse(_portController.text),
        useSSL: _useSSL,
      );

      final credential = WinRMCredential(
        domain: _domainController.text,
        username: _usernameController.text,
        password: _passwordController.text,
      );

      final session = await _connectionService.connect(
        host: host,
        credential: credential,
        strategyType: 'pywinrm',
      );

      setState(() {
        _isConnected = true;
        _isConnecting = false;
        _sessionId = session.id;
        _status = '已连接';
      });

      _addOutput('✅ 连接成功!');
      _addOutput('会话ID: ${session.id}');
      _addOutput('主机: ${host.computerName}:${host.port}');
      _addOutput('用户: ${credential.fullUsername}');
      _addOutput('');

    } catch (e) {
      setState(() {
        _isConnecting = false;
        _status = '连接失败';
      });
      _addOutput('❌ 连接失败: $e');
    }
  }

  Future<void> _disconnect() async {
    try {
      _addOutput('🔌 正在断开连接...');
      await _connectionService.disconnect();

      setState(() {
        _isConnected = false;
        _sessionId = null;
        _status = '已断开';
      });

      _addOutput('✅ 连接已断开');
      _addOutput('');
    } catch (e) {
      _addOutput('❌ 断开连接失败: $e');
    }
  }

  Future<void> _executeCommand() async {
    final command = _commandController.text.trim();
    if (command.isEmpty) return;

    if (!_isConnected) {
      _showError('请先连接到服务器');
      return;
    }

    setState(() {
      _isExecuting = true;
    });

    try {
      // 添加到命令历史
      if (!_commandHistory.contains(command)) {
        _commandHistory.add(command);
      }
      _historyIndex = -1;

      _addOutput('> $command');

      final result = await _connectionService.executeCommand(command);

      _addOutput(result);
      _addOutput('');

      // 清空命令输入框
      _commandController.clear();

    } catch (e) {
      _addOutput('❌ 命令执行失败: $e');
      _addOutput('');
    } finally {
      setState(() {
        _isExecuting = false;
      });
    }
  }

  void _addOutput(String text) {
    setState(() {
      _output += '$text\n';
    });
  }

  void _clearOutput() {
    setState(() {
      _output = '';
    });
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  void _showCommandHistory() {
    if (_commandHistory.isEmpty) {
      _showError('暂无命令历史');
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('命令历史'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: _commandHistory.length,
            itemBuilder: (context, index) {
              final command = _commandHistory[_commandHistory.length - 1 - index];
              return ListTile(
                title: Text(command),
                onTap: () {
                  _commandController.text = command;
                  Navigator.pop(context);
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('关闭'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _computerNameController.dispose();
    _domainController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _commandController.dispose();
    _portController.dispose();

    if (_isConnected) {
      _connectionService.disconnect();
    }
    super.dispose();
  }
}

class WinrmClient {
  late Process _process;
  late Stream<String> _stdoutLines;

  Future<void> start() async {
    _process = await Process.start('python', ['python/winrm_client.py']);
    _stdoutLines = _process.stdout.transform(utf8.decoder).transform(const LineSplitter());
  }

  Future<String> createSession(String host, String username, String password) async {
    _process.stdin.writeln(jsonEncode({
      'action': 'create_session',
      'host': host,
      'username': username,
      'password': password,
    }));
    await _process.stdin.flush();
    final response = await _stdoutLines.first;
    return jsonDecode(response)['session_id'];
  }

  Future<Map<String, dynamic>> runCmd(String sessionId, String command) async {
    _process.stdin.writeln(jsonEncode({
      'action': 'run_cmd',
      'session_id': sessionId,
      'command': command,
    }));
    await _process.stdin.flush();
    final response = await _stdoutLines.first;
    return jsonDecode(response);
  }

  Future<void> closeSession(String sessionId) async {
    _process.stdin.writeln(jsonEncode({
      'action': 'close_session',
      'session_id': sessionId,
    }));
    await _process.stdin.flush();
    await _stdoutLines.first;
  }

  void dispose() {
    _process.kill();
  }
}