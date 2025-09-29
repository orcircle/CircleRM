import '../models/host.dart';
import '../models/credential.dart';
import '../models/session.dart';

/// WinRM 连接策略接口
/// 
/// 定义了所有 WinRM 连接策略必须实现的方法。
/// 使用策略模式，允许不同的实现方式（如 PowerShell、PyWinRM 等）。
/// 
/// 实现此接口的策略类应该：
/// 1. 提供连接建立功能
/// 2. 支持命令执行
/// 3. 管理连接生命周期
/// 4. 处理错误和异常
abstract class WinRMConnectionStrategy {
  /// 策略名称
  /// 
  /// 用于标识和选择特定的连接策略
  String get name;

  /// 策略描述
  /// 
  /// 提供策略的详细说明，包括功能特性和使用场景
  String get description;

  /// 策略是否可用
  /// 
  /// 检查当前系统环境是否支持此策略
  /// 例如：检查 Python 是否安装、PowerShell 是否可用等
  bool get isAvailable;

  /// 建立 WinRM 连接
  /// 
  /// 根据提供的主机信息和认证凭据建立 WinRM 连接。
  /// 
  /// [host] 目标主机配置信息
  /// [credential] 认证凭据
  /// 
  /// 返回建立的会话对象
  /// 
  /// 可能抛出的异常：
  /// - 连接超时
  /// - 认证失败
  /// - 网络错误
  /// - 主机不可达
  Future<WinRMSession> connect({required Host host, required WinRMCredential credential});

  /// 执行远程命令
  /// 
  /// 在已建立的会话中执行指定的命令。
  /// 
  /// [session] 已建立的会话对象
  /// [command] 要执行的命令
  /// 
  /// 返回命令执行结果（标准输出）
  /// 
  /// 可能抛出的异常：
  /// - 会话已断开
  /// - 命令执行失败
  /// - 权限不足
  /// - 超时错误
  Future<String> executeCommand(WinRMSession session, String command);

  /// 断开 WinRM 连接
  /// 
  /// 安全地断开指定的会话连接，释放相关资源。
  /// 
  /// [session] 要断开的会话对象
  /// 
  /// 注意：即使断开失败，也不应该抛出异常，而是记录日志
  Future<void> disconnect(WinRMSession session);
}

/// 连接策略接口 - 定义所有连接策略必须实现的方法
abstract class ConnectionStrategy {
  /// 连接到远程主机
  Future<void> connect({
    required Host host,
    required WinRMCredential credential,
    required String sessionId,
  });

  /// 执行命令
  Future<Map<String, dynamic>> executeCommand(String command);

  /// 执行 PowerShell 脚本
  Future<Map<String, dynamic>> executePowerShellScript(String script);

  /// 获取命令补全建议
  Future<List<String>> getCommandCompletions(String input);

  /// 断开连接
  Future<void> disconnect();
} 