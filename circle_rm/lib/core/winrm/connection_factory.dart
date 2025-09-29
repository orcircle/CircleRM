import 'connection_strategy.dart';
import 'strategies/pywinrm_strategy.dart';

/// WinRM 连接策略工厂
/// 
/// 负责管理和创建不同的 WinRM 连接策略实例。
/// 使用工厂模式，提供统一的策略访问接口。
/// 
/// 功能特性：
/// 1. 策略注册和管理
/// 2. 策略可用性检查
/// 3. 策略实例创建
/// 4. 策略信息查询
class WinRMConnectionFactory {
  /// 已注册的策略映射表
  /// 
  /// key: 策略名称
  /// value: 策略实例
  static final Map<String, WinRMConnectionStrategy> _strategies = {
    'PyWinRM': PyWinRMStrategy(),
    // 可以在这里添加更多策略
    // 'PowerShell': PowerShellStrategy(),
    // 'REST': RESTStrategy(),
  };

  /// 私有构造函数，防止实例化
  WinRMConnectionFactory._();

  /// 根据名称获取策略实例
  /// 
  /// [name] 策略名称
  /// 
  /// 返回对应的策略实例，如果不存在则返回 null
  static WinRMConnectionStrategy? getStrategyByName(String name) {
    return _strategies[name];
  }

  /// 获取所有可用的策略
  /// 
  /// 返回当前系统支持的所有策略列表
  /// 只返回 [isAvailable] 为 true 的策略
  static List<WinRMConnectionStrategy> getAvailableStrategies() {
    return _strategies.values
        .where((strategy) => strategy.isAvailable)
        .toList();
  }

  /// 获取所有已注册的策略
  /// 
  /// 返回所有已注册的策略，无论是否可用
  static List<WinRMConnectionStrategy> getAllStrategies() {
    return _strategies.values.toList();
  }

  /// 获取策略名称列表
  /// 
  /// 返回所有已注册策略的名称列表
  static List<String> getStrategyNames() {
    return _strategies.keys.toList();
  }

  /// 获取可用策略名称列表
  /// 
  /// 返回当前系统可用的策略名称列表
  static List<String> getAvailableStrategyNames() {
    return getAvailableStrategies()
        .map((strategy) => strategy.name)
        .toList();
  }

  /// 检查策略是否存在
  /// 
  /// [name] 策略名称
  /// 
  /// 返回 true 如果策略已注册
  static bool hasStrategy(String name) {
    return _strategies.containsKey(name);
  }

  /// 检查策略是否可用
  /// 
  /// [name] 策略名称
  /// 
  /// 返回 true 如果策略存在且可用
  static bool isStrategyAvailable(String name) {
    final strategy = _strategies[name];
    return strategy?.isAvailable ?? false;
  }

  /// 注册新的策略
  /// 
  /// [strategy] 要注册的策略实例
  /// 
  /// 如果策略名称已存在，会覆盖原有策略
  static void registerStrategy(WinRMConnectionStrategy strategy) {
    _strategies[strategy.name] = strategy;
  }

  /// 注销策略
  /// 
  /// [name] 要注销的策略名称
  /// 
  /// 返回 true 如果策略被成功注销
  static bool unregisterStrategy(String name) {
    return _strategies.remove(name) != null;
  }

  /// 获取策略信息
  /// 
  /// [name] 策略名称
  /// 
  /// 返回策略的详细信息，包括名称、描述、可用性等
  static Map<String, dynamic>? getStrategyInfo(String name) {
    final strategy = _strategies[name];
    if (strategy == null) return null;

    return {
      'name': strategy.name,
      'description': strategy.description,
      'isAvailable': strategy.isAvailable,
    };
  }

  /// 获取所有策略信息
  /// 
  /// 返回所有已注册策略的详细信息
  static List<Map<String, dynamic>> getAllStrategyInfo() {
    return _strategies.values
        .map((strategy) => {
              'name': strategy.name,
              'description': strategy.description,
              'isAvailable': strategy.isAvailable,
            })
        .toList();
  }

  /// 获取默认策略
  /// 
  /// 返回第一个可用的策略，如果没有可用策略则返回 null
  static WinRMConnectionStrategy? getDefaultStrategy() {
    final availableStrategies = getAvailableStrategies();
    return availableStrategies.isNotEmpty ? availableStrategies.first : null;
  }

  /// 获取默认策略名称
  /// 
  /// 返回默认策略的名称，如果没有可用策略则返回 null
  static String? getDefaultStrategyName() {
    final defaultStrategy = getDefaultStrategy();
    return defaultStrategy?.name;
  }
}

/// 连接工厂 - 负责创建不同的连接策略
class ConnectionFactory {
  /// 创建连接策略
  WinRMConnectionStrategy createStrategy(String strategyType) {
    switch (strategyType.toLowerCase()) {
      case 'pywinrm':
        return PyWinRMStrategy();
      case 'powershell':
        // TODO: 实现 PowerShell 策略
        throw UnimplementedError('PowerShell strategy not implemented yet');
      default:
        throw ArgumentError('Unknown strategy type: $strategyType');
    }
  }
} 