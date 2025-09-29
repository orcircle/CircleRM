import 'dart:convert';
import 'package:crypto/crypto.dart';
import '../models/host.dart';
import '../models/credential.dart';
import '../exceptions/winrm_exception.dart';

/// WinRM 工具类
/// 
/// 提供一系列用于 WinRM 操作的工具方法
class WinRMUtils {
  /// 默认的 WinRM HTTP 端口
  static const int defaultHttpPort = 5985;

  /// 默认的 WinRM HTTPS 端口
  static const int defaultHttpsPort = 5986;

  /// 默认的连接超时时间（毫秒）
  static const int defaultConnectTimeout = 30000;

  /// 默认的操作超时时间（毫秒）
  static const int defaultOperationTimeout = 60000;

  /// 生成 WinRM 连接 URL
  /// 
  /// 根据主机配置生成完整的 WinRM 连接 URL
  /// 
  /// 参数：
  /// - [host]: 主机配置
  /// 
  /// 返回：完整的 WinRM 连接 URL
  /// 
  /// 示例：
  /// ```dart
  /// final host = Host(
  ///   id: 'test',
  ///   name: 'Test Host',
  ///   computerName: 'server1',
  ///   domain: 'example.com',
  ///   useSSL: true,
  /// );
  /// final url = WinRMUtils.buildWinRMUrl(host);
  /// print(url); // https://server1:5986/wsman
  /// ```
  static String buildWinRMUrl(Host host) {
    final scheme = host.useSSL ? 'https' : 'http';
    final port = (host.port != null)
        ? host.port
        : (host.useSSL ? defaultHttpsPort : defaultHttpPort);
    return '$scheme://${host.computerName}:$port/wsman';
  }

  /// 生成基本认证头
  /// 
  /// 使用用户名和密码生成 Basic 认证头的值
  /// 
  /// 参数：
  /// - [credential]: 认证凭据
  /// 
  /// 返回：Base64 编码的认证头值
  /// 
  /// 示例：
  /// ```dart
  /// final credential = WinRMCredential(
  ///   domain: 'TEST',
  ///   username: 'user',
  ///   password: 'pass',
  ///   authType: AuthType.basic,
  /// );
  /// final header = WinRMUtils.generateBasicAuthHeader(credential);
  /// ```
  static String generateBasicAuthHeader(WinRMCredential credential) {
    final auth = '${credential.fullUsername}:${credential.password}';
    final bytes = utf8.encode(auth);
    final base64 = base64Encode(bytes);
    return 'Basic $base64';
  }

  /// 验证主机配置
  /// 
  /// 检查主机配置是否有效
  /// 
  /// 参数：
  /// - [host]: 要验证的主机配置
  /// 
  /// 如果配置无效，抛出 [WinRMConfigurationException]
  /// 
  /// 示例：
  /// ```dart
  /// final host = Host(...);
  /// try {
  ///   WinRMUtils.validateHost(host);
  /// } on WinRMConfigurationException catch (e) {
  ///   print('Invalid host configuration: ${e.message}');
  /// }
  /// ```
  static void validateHost(Host host) {
    if (host.computerName.isEmpty) {
      throw const WinRMConfigurationException(
        'computerName',
        'Computer name cannot be empty',
      );
    }

    if (host.port != null && (host.port! < 1 || host.port! > 65535)) {
      throw const WinRMConfigurationException(
        'port',
        'Port must be between 1 and 65535',
      );
    }
  }

  /// 验证认证凭据
  /// 
  /// 检查认证凭据是否有效
  /// 
  /// 参数：
  /// - [credential]: 要验证的认证凭据
  /// 
  /// 如果凭据无效，抛出 [WinRMConfigurationException]
  /// 
  /// 示例：
  /// ```dart
  /// final credential = WinRMCredential(...);
  /// try {
  ///   WinRMUtils.validateCredential(credential);
  /// } on WinRMConfigurationException catch (e) {
  ///   print('Invalid credential: ${e.message}');
  /// }
  /// ```
  static void validateCredential(WinRMCredential credential) {
    if (credential.username.isEmpty) {
      throw const WinRMConfigurationException(
        'username',
        'Username cannot be empty',
      );
    }

    if (credential.password.isEmpty) {
      throw const WinRMConfigurationException(
        'password',
        'Password cannot be empty',
      );
    }
  }

  /// 生成会话 ID
  /// 
  /// 使用主机信息和时间戳生成唯一的会话 ID
  /// 
  /// 参数：
  /// - [host]: 主机配置
  /// - [prefix]: ID 前缀（可选）
  /// 
  /// 返回：唯一的会话 ID
  /// 
  /// 示例：
  /// ```dart
  /// final host = Host(...);
  /// final sessionId = WinRMUtils.generateSessionId(host, prefix: 'test');
  /// print(sessionId); // test_server1_20240101123456
  /// ```
  static String generateSessionId(Host host, {String prefix = 'session'}) {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final hash = sha256.convert(utf8.encode('${host.computerName}$timestamp')).toString().substring(0, 8);
    return '${prefix}_${host.computerName}_$hash';
  }
}