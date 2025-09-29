# CircleRM - 跨平台 WinRM 客户端

CircleRM 是一个基于 Flutter 开发的跨平台 WinRM 客户端，支持多种连接策略，提供灵活的远程管理功能。

## 主要特性

- 多种连接策略支持（PowerShell、PyWinRM）
- 跨平台支持
- 现代化用户界面
- 安全的凭据管理
- 会话管理
- 命令历史记录

## 文档目录

- [架构设计](architecture.md)
- [开发指南](development.md)
- [API 文档](api.md)
- [用户指南](user_guide.md)
- [部署指南](deployment.md)

## 快速开始

1. 克隆项目
```bash
git clone https://github.com/yourusername/circle_rm.git
cd circle_rm
```

2. 安装依赖
```bash
flutter pub get
```

3. 运行应用
```bash
flutter run -d windows
```

## 系统要求

- Flutter SDK
- Windows 10 或更高版本（使用 PowerShell 策略时）
- Python 3.x 和 pywinrm（使用 PyWinRM 策略时）

## 贡献指南

欢迎提交 Pull Request 和 Issue。在提交之前，请：

1. 确保代码符合项目的编码规范
2. 添加适当的测试
3. 更新相关文档

## 许可证

本项目采用 MIT 许可证。详见 [LICENSE](../LICENSE) 文件。 