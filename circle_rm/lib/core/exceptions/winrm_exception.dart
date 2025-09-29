/// WinRM 异常基类
/// 
/// 所有 WinRM 相关的异常都应该继承自这个类
abstract class WinRMException implements Exception {
  /// 异常消息
  final String message;

  /// 原始异常（可选）
  final dynamic originalError;

  /// 创建一个新的 WinRM 异常
  /// 
  /// [message] 异常消息
  /// [originalError] 原始异常对象（可选）
  const WinRMException(this.message, [this.originalError]);

  @override
  String toString() => 'WinRMException: $message${originalError != null ? '\nCaused by: $originalError' : ''}';
}

/// WinRM 连接异常
/// 
/// 当连接到远程主机时发生错误时抛出
class WinRMConnectionException extends WinRMException {
  /// 主机名或 IP 地址
  final String host;

  /// 端口号
  final int port;

  /// 创建一个新的连接异常
  /// 
  /// [host] 主机名或 IP 地址
  /// [port] 端口号
  /// [message] 异常消息
  /// [originalError] 原始异常对象（可选）
  const WinRMConnectionException(
    this.host,
    this.port,
    String message, [
    dynamic originalError,
  ]) : super(message, originalError);

  @override
  String toString() => 'WinRMConnectionException: Failed to connect to $host:$port - $message'
      '${originalError != null ? '\nCaused by: $originalError' : ''}';
}

/// WinRM 认证异常
/// 
/// 当认证失败时抛出
class WinRMAuthenticationException extends WinRMException {
  /// 用户名
  final String username;

  /// 域名
  final String domain;

  /// 认证类型
  final String authType;

  /// 创建一个新的认证异常
  /// 
  /// [username] 用户名
  /// [domain] 域名
  /// [authType] 认证类型
  /// [message] 异常消息
  /// [originalError] 原始异常对象（可选）
  const WinRMAuthenticationException(
    this.username,
    this.domain,
    this.authType,
    String message, [
    dynamic originalError,
  ]) : super(message, originalError);

  @override
  String toString() => 'WinRMAuthenticationException: Authentication failed for $domain\\$username '
      'using $authType - $message${originalError != null ? '\nCaused by: $originalError' : ''}';
}

/// WinRM 命令执行异常
/// 
/// 当远程命令执行失败时抛出
class WinRMCommandException extends WinRMException {
  /// 命令文本
  final String command;

  /// 退出代码
  final int? exitCode;

  /// 标准错误输出
  final String? stderr;

  /// 创建一个新的命令执行异常
  /// 
  /// [command] 执行的命令
  /// [exitCode] 命令退出代码（可选）
  /// [stderr] 标准错误输出（可选）
  /// [message] 异常消息
  /// [originalError] 原始异常对象（可选）
  const WinRMCommandException(
    this.command,
    this.exitCode,
    this.stderr,
    String message, [
    dynamic originalError,
  ]) : super(message, originalError);

  @override
  String toString() => 'WinRMCommandException: Command execution failed: $command\n'
      'Exit code: ${exitCode ?? 'N/A'}\n'
      'Error message: $message\n'
      'stderr: ${stderr ?? 'N/A'}'
      '${originalError != null ? '\nCaused by: $originalError' : ''}';
}

/// WinRM 协议异常
/// 
/// 当 WinRM 协议相关操作失败时抛出
class WinRMProtocolException extends WinRMException {
  /// 协议版本
  final String? protocolVersion;

  /// 创建一个新的协议异常
  /// 
  /// [protocolVersion] WinRM 协议版本（可选）
  /// [message] 异常消息
  /// [originalError] 原始异常对象（可选）
  const WinRMProtocolException(
    this.protocolVersion,
    String message, [
    dynamic originalError,
  ]) : super(message, originalError);

  @override
  String toString() => 'WinRMProtocolException: Protocol error'
      '${protocolVersion != null ? ' (version: $protocolVersion)' : ''} - $message'
      '${originalError != null ? '\nCaused by: $originalError' : ''}';
}

/// WinRM 配置异常
/// 
/// 当配置相关操作失败时抛出
class WinRMConfigurationException extends WinRMException {
  /// 配置项名称
  final String configItem;

  /// 创建一个新的配置异常
  /// 
  /// [configItem] 相关的配置项名称
  /// [message] 异常消息
  /// [originalError] 原始异常对象（可选）
  const WinRMConfigurationException(
    this.configItem,
    String message, [
    dynamic originalError,
  ]) : super(message, originalError);

  @override
  String toString() => 'WinRMConfigurationException: Configuration error for $configItem - $message'
      '${originalError != null ? '\nCaused by: $originalError' : ''}';
}

/// WinRM 会话异常
/// 
/// 当会话相关操作失败时抛出
class WinRMSessionException extends WinRMException {
  /// 会话 ID
  final String sessionId;

  /// 创建一个新的会话异常
  /// 
  /// [sessionId] 会话 ID
  /// [message] 异常消息
  /// [originalError] 原始异常对象（可选）
  const WinRMSessionException(
    this.sessionId,
    String message, [
    dynamic originalError,
  ]) : super(message, originalError);

  @override
  String toString() => 'WinRMSessionException: Session error (ID: $sessionId) - $message'
      '${originalError != null ? '\nCaused by: $originalError' : ''}';
} 