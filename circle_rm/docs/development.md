# CircleRM 开发指南

## 1. 开发环境设置

### 1.1 必需工具
- Flutter SDK
- Dart SDK
- Visual Studio Code 或 Android Studio
- Git

### 1.2 可选工具
- Python 3.x（用于 PyWinRM 策略）
- PowerShell 7+（用于增强的 PowerShell 功能）

### 1.3 环境设置步骤
1. 安装 Flutter SDK
2. 配置 IDE
3. 克隆项目
4. 安装依赖

## 2. 项目结构

### 2.1 目录说明
```
lib/
├── core/           # 核心实现
│   ├── winrm/      # WinRM 协议实现
│   │   ├── connection_strategy.dart    # 策略接口
│   │   ├── connection_factory.dart     # 策略工厂
│   │   └── strategies/                 # 具体策略实现
│   ├── models/     # 数据模型
│   │   ├── host.dart
│   │   ├── credential.dart
│   │   └── session.dart
│   └── services/   # 业务服务
│       ├── connection_service.dart
│       └── credential_service.dart
├── ui/             # 界面层
└── utils/          # 工具类
```

### 2.2 关键文件说明
- `connection_strategy.dart`: 定义连接策略接口
- `connection_factory.dart`: 管理和创建连接策略
- `connection_service.dart`: 提供连接管理服务

## 3. 开发规范

### 3.1 代码风格
- 遵循 Dart 官方风格指南
- 使用 `analysis_options.yaml` 配置的 lint 规则
- 类型安全，避免使用 dynamic

### 3.2 命名规范
- 类名：PascalCase
- 方法名：camelCase
- 私有成员：_camelCase
- 常量：SCREAMING_SNAKE_CASE

### 3.3 注释规范
```dart
/// 类级别文档注释
class MyClass {
  /// 方法级别文档注释
  /// 
  /// [param1] 参数说明
  /// [param2] 参数说明
  /// 
  /// 返回值说明
  Future<void> myMethod(String param1, int param2) async {
    // 实现说明
  }
}
```

## 4. 功能开发指南

### 4.1 添加新的连接策略
1. 在 `lib/core/winrm/strategies` 创建新策略类
2. 实现 `WinRMConnectionStrategy` 接口
3. 在 `connection_factory.dart` 注册策略

```dart
class NewStrategy implements WinRMConnectionStrategy {
  @override
  String get name => 'NewStrategy';

  @override
  String get description => 'New strategy description';

  @override
  bool get isAvailable => true;

  // 实现其他必需方法
}
```

### 4.2 添加新的模型
1. 在 `lib/core/models` 创建模型类
2. 实现 JSON 序列化
3. 添加必要的测试

```dart
class NewModel {
  final String id;
  final String name;

  NewModel({
    required this.id,
    required this.name,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
  };

  factory NewModel.fromJson(Map<String, dynamic> json) => NewModel(
    id: json['id'] as String,
    name: json['name'] as String,
  );
}
```

### 4.3 添加新的服务
1. 在 `lib/core/services` 创建服务类
2. 实现必要的接口
3. 注册服务（如果需要）

```dart
class NewService {
  final _someManager = SomeManager();

  Future<void> doSomething() async {
    // 实现服务逻辑
  }
}
```

## 5. 测试指南

### 5.1 单元测试
```dart
void main() {
  group('NewService', () {
    late NewService service;

    setUp(() {
      service = NewService();
    });

    test('should do something', () async {
      // 准备测试数据
      // 执行测试
      // 验证结果
    });
  });
}
```

### 5.2 集成测试
```dart
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('should connect and execute command', (tester) async {
    // 测试代码
  });
}
```

## 6. 调试指南

### 6.1 日志
```dart
import 'package:logging/logging.dart';

final _logger = Logger('MyComponent');

void someMethod() {
  _logger.info('Info message');
  _logger.warning('Warning message');
  _logger.severe('Error message');
}
```

### 6.2 性能分析
- 使用 Flutter DevTools
- 使用 Timeline 视图
- 监控内存使用

## 7. 发布流程

### 7.1 版本号管理
- 遵循语义化版本
- 更新 pubspec.yaml
- 添加更新日志

### 7.2 发布检查清单
- 运行所有测试
- 检查代码质量
- 更新文档
- 创建发布标签

## 8. 常见问题

### 8.1 故障排除
- 连接问题解决方案
- 认证错误处理
- 性能问题优化

### 8.2 最佳实践
- 错误处理建议
- 性能优化技巧
- 安全注意事项

## 9. 贡献指南

### 9.1 提交 PR
1. Fork 项目
2. 创建特性分支
3. 提交更改
4. 创建 Pull Request

### 9.2 代码审查
- 代码质量要求
- 测试覆盖要求
- 文档要求 