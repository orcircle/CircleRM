import 'host.dart';
import 'credential.dart';

/// WinRM 会话状态枚举
/// 
/// 定义了会话的各种可能状态
enum SessionState {
  /// 正在连接
  /// 
  /// 表示会话正在尝试建立连接
  connecting,

  /// 已连接
  /// 
  /// 表示会话已成功建立连接并可以执行命令
  connected,

  /// 已断开连接
  /// 
  /// 表示会话已断开连接，可以重新连接
  disconnected,

  /// 错误状态
  /// 
  /// 表示会话发生错误，需要查看 errorMessage 获取详细信息
  error
}

/// WinRM 会话
/// 
/// 表示一个与远程主机的 WinRM 连接会话，包含连接状态和历史记录
class WinRMSession {
  /// 会话的唯一标识符
  final String id;

  /// 会话名称
  final String name;

  /// 远程主机配置
  final Host host;

  /// 认证凭据
  final WinRMCredential credential;

  /// 会话开始时间
  final DateTime startTime;

  /// 最后一次连接时间
  final DateTime? lastConnected;

  /// 会话状态
  final SessionState state;

  /// 命令历史记录
  final List<String> commandHistory;

  /// 错误信息
  /// 
  /// 当 [state] 为 [SessionState.error] 时包含错误详情
  final String? errorMessage;

  /// 会话描述（可选）
  final String? description;

  /// 会话分组（可选）
  final String? group;

  /// 创建一个新的会话实例
  /// 
  /// 必需参数：
  /// - [id]: 会话的唯一标识符
  /// - [name]: 会话名称
  /// - [host]: 远程主机配置
  /// - [credential]: 认证凭据
  /// 
  /// 可选参数：
  /// - [startTime]: 会话开始时间，默认为当前时间
  /// - [lastConnected]: 最后一次连接时间
  /// - [state]: 会话状态，默认为 [SessionState.connecting]
  /// - [commandHistory]: 命令历史记录
  /// - [errorMessage]: 错误信息
  /// - [description]: 会话描述
  /// - [group]: 会话分组
  WinRMSession({
    required this.id,
    required this.name,
    required this.host,
    required this.credential,
    DateTime? startTime,
    this.lastConnected,
    this.state = SessionState.connecting,
    List<String>? commandHistory,
    this.errorMessage,
    this.description,
    this.group,
  }) : startTime = startTime ?? DateTime.now(),
       commandHistory = commandHistory ?? [];

  /// 创建当前实例的副本，并可选择性地更新某些属性
  /// 
  /// 示例：
  /// ```dart
  /// final newSession = session.copyWith(
  ///   state: SessionState.connected,
  ///   lastConnected: DateTime.now(),
  /// );
  /// ```
  WinRMSession copyWith({
    String? id,
    String? name,
    Host? host,
    WinRMCredential? credential,
    DateTime? startTime,
    DateTime? lastConnected,
    SessionState? state,
    List<String>? commandHistory,
    String? errorMessage,
    String? description,
    String? group,
  }) {
    return WinRMSession(
      id: id ?? this.id,
      name: name ?? this.name,
      host: host ?? this.host,
      credential: credential ?? this.credential,
      startTime: startTime ?? this.startTime,
      lastConnected: lastConnected ?? this.lastConnected,
      state: state ?? this.state,
      commandHistory: commandHistory ?? this.commandHistory,
      errorMessage: errorMessage ?? this.errorMessage,
      description: description ?? this.description,
      group: group ?? this.group,
    );
  }

  /// 将会话转换为 JSON 格式
  /// 
  /// 返回一个包含所有属性的 Map
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'host': host.toJson(),
      'credential': credential.toJson(),
      'startTime': startTime.toIso8601String(),
      'lastConnected': lastConnected?.toIso8601String(),
      'state': state.toString(),
      'commandHistory': commandHistory,
      'errorMessage': errorMessage,
      'description': description,
      'group': group,
    };
  }

  /// 从 JSON 格式创建会话实例
  /// 
  /// [json] 必须包含所有必需的属性
  factory WinRMSession.fromJson(Map<String, dynamic> json) {
    return WinRMSession(
      id: json['id'] as String,
      name: json['name'] as String,
      host: Host.fromJson(json['host'] as Map<String, dynamic>),
      credential: WinRMCredential.fromJson(json['credential'] as Map<String, dynamic>),
      startTime: DateTime.parse(json['startTime'] as String),
      lastConnected: json['lastConnected'] != null
          ? DateTime.parse(json['lastConnected'] as String)
          : null,
      state: SessionState.values.firstWhere(
        (e) => e.toString() == json['state'],
        orElse: () => SessionState.disconnected,
      ),
      commandHistory: (json['commandHistory'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ?? [],
      errorMessage: json['errorMessage'] as String?,
      description: json['description'] as String?,
      group: json['group'] as String?,
    );
  }

  /// 添加命令到历史记录
  /// 
  /// [command] 要添加的命令
  void addCommand(String command) {
    commandHistory.add(command);
  }

  /// 检查会话是否处于活动状态
  bool get isActive => state == SessionState.connected;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WinRMSession &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          host == other.host &&
          credential == other.credential &&
          startTime == other.startTime &&
          lastConnected == other.lastConnected &&
          state == other.state &&
          errorMessage == other.errorMessage &&
          description == other.description &&
          group == other.group;

  @override
  int get hashCode =>
      id.hashCode ^
      name.hashCode ^
      host.hashCode ^
      credential.hashCode ^
      startTime.hashCode ^
      lastConnected.hashCode ^
      state.hashCode ^
      errorMessage.hashCode ^
      description.hashCode ^
      group.hashCode;

  @override
  String toString() => 'WinRMSession{id: $id, name: $name, host: $host, '
      'state: $state, startTime: $startTime, lastConnected: $lastConnected, '
      'description: $description, group: $group}';
} 