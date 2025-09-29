# CircleRM 用户指南

## 1. 简介

CircleRM 是一个跨平台的 WinRM 客户端，支持通过 PowerShell 或 PyWinRM 连接到远程 Windows 服务器。本指南将帮助您了解如何安装、配置和使用 CircleRM。

## 2. 安装

### 2.1 系统要求

- Windows 10 或更高版本（使用 PowerShell 策略时）
- Linux/macOS（使用 PyWinRM 策略时）
- Python 3.x（使用 PyWinRM 策略时）

### 2.2 安装步骤

1. 下载最新版本的 CircleRM
2. 解压到任意目录
3. 运行安装程序（如果有）
4. 根据选择的连接策略，安装必要的依赖：

#### PowerShell 策略
确保 PowerShell 已启用 WinRM：
```powershell
Enable-PSRemoting -Force
```

#### PyWinRM 策略
安装 Python 和 PyWinRM：
```bash
pip install pywinrm
```

## 3. 快速开始

### 3.1 启动应用
1. 运行 CircleRM 应用程序
2. 选择连接策略（PowerShell 或 PyWinRM）
3. 输入连接信息

### 3.2 建立连接
1. 输入目标主机信息：
   - 计算机名或 IP 地址
   - 端口（默认 5985）
   - 是否使用 HTTPS

2. 输入认证信息：
   - 用户名
   - 密码
   - 域名（可选）
   - 认证类型

3. 点击"连接"按钮

### 3.3 执行命令
1. 在命令输入框中输入 PowerShell 命令
2. 点击"执行"按钮或按 Enter 键
3. 查看命令输出

## 4. 连接策略

### 4.1 PowerShell 策略
- 仅支持 Windows 平台
- 使用本地 PowerShell
- 性能最佳
- 支持所有 PowerShell 功能

### 4.2 PyWinRM 策略
- 支持所有平台
- 需要安装 Python 和 PyWinRM
- 功能可能有限
- 性能可能较低

## 5. 安全性

### 5.1 凭据管理
- 凭据加密存储
- 支持多种认证方式
- 可以保存常用凭据

### 5.2 连接安全
- 支持 HTTPS
- 证书验证
- 会话超时保护

## 6. 高级功能

### 6.1 会话管理
- 多会话支持
- 会话状态监控
- 自动重连

### 6.2 命令管理
- 命令历史记录
- 命令模板
- 批量执行

### 6.3 输出处理
- 格式化输出
- 导出结果
- 错误高亮

## 7. 故障排除

### 7.1 常见问题

#### 连接失败
1. 检查网络连接
2. 验证凭据信息
3. 确认 WinRM 服务已启用
4. 检查防火墙设置

#### 认证错误
1. 确认用户名和密码正确
2. 检查域名设置
3. 验证认证类型

#### 执行错误
1. 检查命令语法
2. 确认权限
3. 查看详细错误信息

### 7.2 错误代码说明

| 错误代码 | 描述 | 解决方案 |
|---------|------|---------|
| E001 | 连接超时 | 检查网络和防火墙 |
| E002 | 认证失败 | 验证凭据信息 |
| E003 | 执行超时 | 增加超时时间或优化命令 |
| E004 | 权限不足 | 使用管理员账户或获取必要权限 |

## 8. 配置参考

### 8.1 应用配置

```json
{
  "defaultStrategy": "PowerShell",
  "connectionTimeout": 30000,
  "operationTimeout": 60000,
  "maxRetries": 3,
  "retryInterval": 1000,
  "useHttps": false,
  "defaultPort": 5985
}
```

### 8.2 日志配置

```json
{
  "logLevel": "INFO",
  "logFile": "circle_rm.log",
  "maxFileSize": "10MB",
  "maxFiles": 5,
  "enableConsole": true
}
```

## 9. 键盘快捷键

| 快捷键 | 功能 |
|--------|------|
| Ctrl+N | 新建连接 |
| Ctrl+W | 关闭连接 |
| Ctrl+Tab | 切换会话 |
| Ctrl+Enter | 执行命令 |
| Ctrl+L | 清空输出 |
| Ctrl+H | 显示历史 |

## 10. 最佳实践

### 10.1 性能优化
1. 选择合适的连接策略
2. 使用命令模板
3. 避免频繁连接断开
4. 合理设置超时时间

### 10.2 安全建议
1. 使用 HTTPS
2. 定期更改密码
3. 及时断开不用的连接
4. 使用最小权限账户

### 10.3 使用技巧
1. 保存常用命令
2. 使用命令补全
3. 合理组织会话
4. 及时导出重要结果 