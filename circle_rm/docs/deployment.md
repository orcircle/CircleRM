# CircleRM 部署指南

## 1. 环境准备

### 1.1 开发环境
- Flutter SDK 3.0.0 或更高版本
- Dart SDK 2.17.0 或更高版本
- Visual Studio Code 或 Android Studio
- Git

### 1.2 目标平台要求

#### Windows
- Windows 10 或更高版本
- PowerShell 5.1 或更高版本
- .NET Framework 4.7.2 或更高版本

#### Linux/macOS（使用 PyWinRM 策略）
- Python 3.6 或更高版本
- pip 包管理器
- pywinrm 包

## 2. 构建步骤

### 2.1 获取源码
```bash
git clone https://github.com/yourusername/circle_rm.git
cd circle_rm
```

### 2.2 安装依赖
```bash
flutter pub get
```

### 2.3 运行测试
```bash
flutter test
```

### 2.4 构建应用

#### Windows
```bash
flutter build windows
```

#### Linux
```bash
flutter build linux
```

#### macOS
```bash
flutter build macos
```

## 3. 打包发布

### 3.1 Windows

1. 构建可执行文件：
```bash
flutter build windows --release
```

2. 打包安装程序：
```powershell
# 使用 Inno Setup 或其他打包工具
iscc "installer/circle_rm.iss"
```

### 3.2 Linux

1. 构建应用：
```bash
flutter build linux --release
```

2. 创建 DEB 包：
```bash
# 在 debian 目录下配置打包信息
dpkg-buildpackage -b
```

### 3.3 macOS

1. 构建应用：
```bash
flutter build macos --release
```

2. 创建 DMG：
```bash
# 使用 create-dmg 工具
create-dmg \
  --volname "CircleRM" \
  --window-pos 200 120 \
  --window-size 800 400 \
  --icon-size 100 \
  --icon "CircleRM.app" 200 190 \
  --hide-extension "CircleRM.app" \
  --app-drop-link 600 185 \
  "CircleRM.dmg" \
  "build/macos/Build/Products/Release/CircleRM.app"
```

## 4. 配置说明

### 4.1 应用配置

1. 创建配置文件：
```bash
mkdir -p config
touch config/app_config.json
```

2. 配置内容：
```json
{
  "app": {
    "name": "CircleRM",
    "version": "1.0.0",
    "environment": "production"
  },
  "connection": {
    "defaultStrategy": "PowerShell",
    "timeout": 30000,
    "retries": 3
  },
  "security": {
    "encryptionKey": "your-encryption-key",
    "useHttps": true
  }
}
```

### 4.2 日志配置

```json
{
  "logging": {
    "level": "INFO",
    "file": "logs/circle_rm.log",
    "maxSize": "10MB",
    "maxFiles": 5
  }
}
```

## 5. 安装说明

### 5.1 Windows

1. 运行安装程序：
```
CircleRM-Setup.exe
```

2. 配置 WinRM：
```powershell
Enable-PSRemoting -Force
Set-Item WSMan:\localhost\Client\TrustedHosts -Value "*" -Force
```

### 5.2 Linux

1. 安装 DEB 包：
```bash
sudo dpkg -i circle-rm_1.0.0_amd64.deb
sudo apt-get install -f
```

2. 安装 PyWinRM：
```bash
pip install pywinrm
```

### 5.3 macOS

1. 挂载 DMG 文件
2. 拖动应用到 Applications 文件夹
3. 安装 PyWinRM：
```bash
pip3 install pywinrm
```

## 6. 更新步骤

### 6.1 自动更新

1. 配置更新服务器：
```json
{
  "update": {
    "checkUrl": "https://api.example.com/updates",
    "autoCheck": true,
    "checkInterval": 86400
  }
}
```

2. 实现更新逻辑：
```dart
Future<void> checkForUpdates() async {
  // 检查更新逻辑
}
```

### 6.2 手动更新

1. 下载新版本
2. 备份配置
3. 卸载旧版本
4. 安装新版本
5. 恢复配置

## 7. 故障排除

### 7.1 安装问题

#### Windows
- 检查 .NET Framework 版本
- 验证 PowerShell 执行策略
- 确认 WinRM 服务状态

#### Linux/macOS
- 检查 Python 版本
- 验证 PyWinRM 安装
- 确认依赖完整性

### 7.2 运行问题

- 检查日志文件
- 验证配置文件
- 确认权限设置

## 8. 性能优化

### 8.1 应用优化

1. 内存管理：
```json
{
  "memory": {
    "maxHeapSize": "256M",
    "gcThreshold": "128M"
  }
}
```

2. 连接池配置：
```json
{
  "connectionPool": {
    "maxSize": 10,
    "idleTimeout": 300000
  }
}
```

### 8.2 系统优化

1. Windows：
```powershell
Set-Item WSMan:\localhost\Shell\MaxMemoryPerShellMB 1024
Set-Item WSMan:\localhost\Shell\MaxConcurrentUsers 30
```

2. Linux/macOS：
```bash
ulimit -n 4096
```

## 9. 安全配置

### 9.1 加密配置

```json
{
  "security": {
    "encryption": {
      "algorithm": "AES-256",
      "keySize": 256,
      "ivSize": 16
    },
    "storage": {
      "secure": true,
      "location": "keychain"
    }
  }
}
```

### 9.2 证书配置

```json
{
  "ssl": {
    "verify": true,
    "certificatePath": "/path/to/cert.pem",
    "keyPath": "/path/to/key.pem"
  }
}
```

## 10. 监控和维护

### 10.1 健康检查

```json
{
  "healthCheck": {
    "enabled": true,
    "interval": 300,
    "endpoints": [
      {
        "name": "api",
        "url": "http://localhost:8080/health"
      }
    ]
  }
}
```

### 10.2 备份策略

1. 配置备份：
```bash
#!/bin/bash
backup_dir="/path/to/backups"
date_str=$(date +%Y%m%d)
cp -r config/ "$backup_dir/config_$date_str"
```

2. 日志轮转：
```json
{
  "logging": {
    "rotation": {
      "maxSize": "10MB",
      "maxFiles": 5,
      "compress": true
    }
  }
}
``` 