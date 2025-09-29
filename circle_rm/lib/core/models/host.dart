/// 表示一个 Windows 远程主机的配置信息
/// 
/// 包含连接到远程主机所需的所有基本信息，如计算机名、域名、端口等。
/// 这个类是不可变的，所有属性都是 final 的。如需修改，请使用 [copyWith] 方法创建新实例。
class Host {
  /// 主机的唯一标识符
  final String id;

  /// 主机的显示名称
  final String name;

  /// 主机的计算机名（用于网络连接）
  /// 
  /// 可以是 IP 地址或主机名
  final String computerName;

  /// 主机所在的域名
  /// 
  /// 如果是工作组环境，可以是工作组名
  final String domain;

  /// WinRM 服务端口
  /// 
  /// 如果为 null，将使用默认端口：
  /// - HTTP: 5985
  /// - HTTPS: 5986
  final int? port;

  /// 是否使用 HTTPS 连接
  /// 
  /// - true: 使用 HTTPS (默认端口 5986)
  /// - false: 使用 HTTP (默认端口 5985)
  final bool useSSL;

  /// 主机的描述信息（可选）
  final String? description;

  /// 主机所属的分组（可选）
  /// 
  /// 用于组织和管理多个主机
  final String? group;

  /// 创建一个新的主机配置实例
  /// 
  /// 必需参数：
  /// - [id]: 主机的唯一标识符
  /// - [name]: 主机的显示名称
  /// - [computerName]: 主机的计算机名或 IP 地址
  /// - [domain]: 主机所在的域名
  /// 
  /// 可选参数：
  /// - [port]: WinRM 服务端口，如果为 null 将使用默认端口
  /// - [useSSL]: 是否使用 HTTPS，默认为 false
  /// - [description]: 主机描述
  /// - [group]: 主机分组
  Host({
    required this.id,
    required this.name,
    required this.computerName,
    required this.domain,
    this.port,
    this.useSSL = false,
    this.description,
    this.group,
  });

  /// 创建当前实例的副本，并可选择性地更新某些属性
  /// 
  /// 示例：
  /// ```dart
  /// final newHost = host.copyWith(
  ///   name: 'New Name',
  ///   port: 5986,
  ///   useSSL: true,
  /// );
  /// ```
  Host copyWith({
    String? id,
    String? name,
    String? computerName,
    String? domain,
    int? port,
    bool? useSSL,
    String? description,
    String? group,
  }) {
    return Host(
      id: id ?? this.id,
      name: name ?? this.name,
      computerName: computerName ?? this.computerName,
      domain: domain ?? this.domain,
      port: port ?? this.port,
      useSSL: useSSL ?? this.useSSL,
      description: description ?? this.description,
      group: group ?? this.group,
    );
  }

  /// 将主机配置转换为 JSON 格式
  /// 
  /// 返回一个包含所有属性的 Map
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'computerName': computerName,
      'domain': domain,
      'port': port,
      'useSSL': useSSL,
      'description': description,
      'group': group,
    };
  }

  /// 从 JSON 格式创建主机配置实例
  /// 
  /// [json] 必须包含所有必需的属性
  factory Host.fromJson(Map<String, dynamic> json) {
    return Host(
      id: json['id'] as String,
      name: json['name'] as String,
      computerName: json['computerName'] as String,
      domain: json['domain'] as String,
      port: json['port'] as int?,
      useSSL: json['useSSL'] as bool? ?? false,
      description: json['description'] as String?,
      group: json['group'] as String?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Host &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          computerName == other.computerName &&
          domain == other.domain &&
          port == other.port &&
          useSSL == other.useSSL &&
          description == other.description &&
          group == other.group;

  @override
  int get hashCode =>
      id.hashCode ^
      name.hashCode ^
      computerName.hashCode ^
      domain.hashCode ^
      port.hashCode ^
      useSSL.hashCode ^
      description.hashCode ^
      group.hashCode;

  @override
  String toString() => 'Host{id: $id, name: $name, computerName: $computerName, '
      'domain: $domain, port: $port, useSSL: $useSSL, '
      'description: $description, group: $group}';
} 