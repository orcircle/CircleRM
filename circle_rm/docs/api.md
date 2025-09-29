# CircleRM API 文档

## 1. 核心接口

### 1.1 WinRMConnectionStrategy
连接策略的基础接口，定义了所有连接策略必须实现的方法。

```dart
abstract class WinRMConnectionStrategy {
  /// 策略名称
  String get name;

  /// 策略描述
  String get description;

  /// 策略是否可用
  bool get isAvailable;

  /// 建立连接
  /// 
  /// [host] 目标主机信息
  /// [credential] 认证信息
  /// 返回会话对象
  Future<WinRMSession> connect(Host host, Credential credential);

  /// 执行命令
  /// 
  /// [session] 会话对象
  /// [command] 要执行的命令
  /// 返回命令执行结果
  Future<String> executeCommand(WinRMSession session, String command);

  /// 断开连接
  /// 
  /// [session] 要断开的会话
  Future<void> disconnect(WinRMSession session);
}
```

### 1.2 ConnectionFactory
连接策略工厂，负责管理和创建连接策略实例。

```dart
class WinRMConnectionFactory {
  /// 根据名称获取策略实例
  static WinRMConnectionStrategy? getStrategyByName(String name);

  /// 获取所有可用的策略
  static List<WinRMConnectionStrategy> getAvailableStrategies();
}
```

### 1.3 ConnectionService
连接管理服务，提供高级连接管理功能。

```dart
class ConnectionService {
  /// 设置连接策略
  void setStrategy(String strategyName);

  /// 建立连接
  Future<WinRMSession> connect(Host host, Credential credential);

  /// 执行命令
  Future<String> executeCommand(String sessionId, String command);

  /// 断开连接
  Future<void> disconnect(String sessionId);

  /// 获取会话状态
  SessionStatus getSessionStatus(String sessionId);
}
```

## 2. 数据模型

### 2.1 Host
主机配置信息。

```dart
class Host {
  /// 主机名或 IP 地址
  final String computerName;

  /// 端口号
  final int port;

  /// 是否使用 HTTPS
  final bool useHttps;

  /// 其他配置选项
  final Map<String, dynamic> options;

  Host({
    required this.computerName,
    this.port = 5985,
    this.useHttps = false,
    this.options = const {},
  });

  Map<String, dynamic> toJson();
  factory Host.fromJson(Map<String, dynamic> json);
}
```

### 2.2 Credential
认证凭据信息。

```dart
class Credential {
  /// 用户名
  final String username;

  /// 密码
  final String password;

  /// 域名（可选）
  final String? domain;

  /// 认证类型
  final AuthType authType;

  Credential({
    required this.username,
    required this.password,
    this.domain,
    this.authType = AuthType.ntlm,
  });

  Map<String, dynamic> toJson();
  factory Credential.fromJson(Map<String, dynamic> json);
}
```

### 2.3 Session
会话信息。

```dart
class WinRMSession {
  /// 会话 ID
  final String id;

  /// 主机信息
  final Host host;

  /// 认证信息
  final Credential credential;

  /// 会话状态
  final SessionStatus status;

  /// 创建时间
  final DateTime createdAt;

  /// 最后活动时间
  final DateTime lastActivityAt;

  WinRMSession({
    required this.id,
    required this.host,
    required this.credential,
    required this.status,
    required this.createdAt,
    required this.lastActivityAt,
  });

  Map<String, dynamic> toJson();
  factory WinRMSession.fromJson(Map<String, dynamic> json);
}
```

## 3. 枚举类型

### 3.1 SessionStatus
会话状态枚举。

```dart
enum SessionStatus {
  /// 已连接
  connected,

  /// 已断开
  disconnected,

  /// 正在连接
  connecting,

  /// 正在断开
  disconnecting,

  /// 错误状态
  error,
}
```

### 3.2 AuthType
认证类型枚举。

```dart
enum AuthType {
  /// NTLM 认证
  ntlm,

  /// Kerberos 认证
  kerberos,

  /// 基本认证
  basic,
}
```

## 4. 错误类型

### 4.1 WinRMException
WinRM 相关错误的基类。

```dart
class WinRMException implements Exception {
  final String message;
  final String? code;
  final dynamic details;

  WinRMException(this.message, {this.code, this.details});

  @override
  String toString() => 'WinRMException: $message (Code: $code)';
}
```

### 4.2 ConnectionException
连接相关错误。

```dart
class ConnectionException extends WinRMException {
  ConnectionException(String message, {String? code, dynamic details})
      : super(message, code: code, details: details);
}
```

### 4.3 AuthenticationException
认证相关错误。

```dart
class AuthenticationException extends WinRMException {
  AuthenticationException(String message, {String? code, dynamic details})
      : super(message, code: code, details: details);
}
```

## 5. 工具类

### 5.1 WinRMUtils
WinRM 工具类。

```dart
class WinRMUtils {
  /// 验证主机配置
  static bool validateHost(Host host);

  /// 验证凭据
  static bool validateCredential(Credential credential);

  /// 生成会话 ID
  static String generateSessionId();

  /// 格式化命令输出
  static String formatCommandOutput(String rawOutput);
}
```

### 5.2 SecurityUtils
安全相关工具类。

```dart
class SecurityUtils {
  /// 加密敏感数据
  static String encrypt(String data, String key);

  /// 解密数据
  static String decrypt(String encryptedData, String key);

  /// 生成安全的随机字符串
  static String generateSecureRandomString(int length);
}
```

## 6. 配置选项

### 6.1 WinRMConfig
WinRM 配置类。

```dart
class WinRMConfig {
  /// 默认端口
  static const int defaultPort = 5985;

  /// 默认 HTTPS 端口
  static const int defaultHttpsPort = 5986;

  /// 连接超时时间（毫秒）
  static const int connectionTimeout = 30000;

  /// 操作超时时间（毫秒）
  static const int operationTimeout = 60000;

  /// 最大重试次数
  static const int maxRetries = 3;

  /// 重试间隔（毫秒）
  static const int retryInterval = 1000;
}
```

## 7. 事件

### 7.1 SessionEvents
会话相关事件。

```dart
class SessionEvents {
  /// 会话状态变更事件
  static const String statusChanged = 'session.status_changed';

  /// 会话错误事件
  static const String error = 'session.error';

  /// 会话超时事件
  static const String timeout = 'session.timeout';
}
```

## 8. 使用示例

### 8.1 基本使用

```dart
// 创建连接服务
final connectionService = ConnectionService();

// 设置连接策略
connectionService.setStrategy('PowerShell');

// 创建主机配置
final host = Host(
  computerName: 'server01',
  port: 5985,
  useHttps: false,
);

// 创建凭据
final credential = Credential(
  username: 'admin',
  password: 'password123',
  domain: 'domain.local',
);

// 建立连接
final session = await connectionService.connect(host, credential);

// 执行命令
final result = await connectionService.executeCommand(
  session.id,
  'Get-Process',
);

// 断开连接
await connectionService.disconnect(session.id);
```

### 8.2 错误处理

```dart
try {
  final session = await connectionService.connect(host, credential);
  // ...
} on AuthenticationException catch (e) {
  print('认证错误: ${e.message}');
} on ConnectionException catch (e) {
  print('连接错误: ${e.message}');
} on WinRMException catch (e) {
  print('WinRM 错误: ${e.message}');
}
```

### 8.3 自定义策略

```dart
class CustomStrategy implements WinRMConnectionStrategy {
  @override
  String get name => 'Custom';

  @override
  String get description => '自定义连接策略';

  @override
  bool get isAvailable => true;

  @override
  Future<WinRMSession> connect(Host host, Credential credential) async {
    // 实现连接逻辑
  }

  @override
  Future<String> executeCommand(WinRMSession session, String command) async {
    // 实现命令执行逻辑
  }

  @override
  Future<void> disconnect(WinRMSession session) async {
    // 实现断开连接逻辑
  }
}
``` 