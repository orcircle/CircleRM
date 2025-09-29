/// WinRM 认证类型枚举
/// 
/// 定义了支持的 WinRM 认证方式
enum AuthType {
  /// 基本认证
  /// 
  /// 使用明文用户名和密码，不推荐在非 HTTPS 环境下使用
  basic,

  /// NTLM 认证
  /// 
  /// Windows 默认的认证方式，使用 NTLM 协议进行身份验证
  ntlm,

  /// Kerberos 认证
  /// 
  /// 域环境下的首选认证方式，需要配置 Kerberos 环境
  kerberos,

  /// CredSSP 认证
  /// 
  /// 支持凭据委派的认证方式，适用于多跳认证场景
  credssp
}

/// WinRM 认证凭据
/// 
/// 包含连接到远程主机所需的认证信息，支持多种认证方式
class WinRMCredential {
  /// 域名或工作组名
  /// 
  /// 在域环境中是域名，在工作组环境中可以是计算机名
  final String domain;

  /// 用户名
  final String username;

  /// 密码
  /// 
  /// 注意：密码以明文形式存储，使用时应注意安全
  final String password;

  /// 认证类型
  /// 
  /// 参见 [AuthType] 枚举
  final AuthType authType;

  /// 创建一个新的认证凭据实例
  /// 
  /// 必需参数：
  /// - [domain]: 域名或工作组名
  /// - [username]: 用户名
  /// - [password]: 密码
  /// - [authType]: 认证类型，默认为 [AuthType.ntlm]
  WinRMCredential({
    required this.domain,
    required this.username,
    required this.password,
    this.authType = AuthType.ntlm,
  });

  /// 创建当前实例的副本，并可选择性地更新某些属性
  /// 
  /// 示例：
  /// ```dart
  /// final newCredential = credential.copyWith(
  ///   password: 'newPassword',
  ///   authType: AuthType.kerberos,
  /// );
  /// ```
  WinRMCredential copyWith({
    String? domain,
    String? username,
    String? password,
    AuthType? authType,
  }) {
    return WinRMCredential(
      domain: domain ?? this.domain,
      username: username ?? this.username,
      password: password ?? this.password,
      authType: authType ?? this.authType,
    );
  }

  /// 将认证凭据转换为 JSON 格式
  /// 
  /// 返回一个包含所有属性的 Map
  /// 注意：密码将以明文形式序列化
  Map<String, dynamic> toJson() {
    return {
      'domain': domain,
      'username': username,
      'password': password,
      'authType': authType.toString(),
    };
  }

  /// 从 JSON 格式创建认证凭据实例
  /// 
  /// [json] 必须包含所有必需的属性
  factory WinRMCredential.fromJson(Map<String, dynamic> json) {
    return WinRMCredential(
      domain: json['domain'] as String,
      username: json['username'] as String,
      password: json['password'] as String,
      authType: AuthType.values.firstWhere(
        (e) => e.toString() == json['authType'],
        orElse: () => AuthType.ntlm,
      ),
    );
  }

  /// 获取完整的用户名（包含域名）
  /// 
  /// 格式：domain\\username
  String get fullUsername => '$domain\\$username';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WinRMCredential &&
          runtimeType == other.runtimeType &&
          domain == other.domain &&
          username == other.username &&
          password == other.password &&
          authType == other.authType;

  @override
  int get hashCode =>
      domain.hashCode ^
      username.hashCode ^
      password.hashCode ^
      authType.hashCode;

  @override
  String toString() => 'WinRMCredential{domain: $domain, username: $username, '
      'authType: $authType}'; // 不输出密码
} 