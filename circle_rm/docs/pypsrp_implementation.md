# CircleRM WinRM 客户端 - 基于 pypsrp 的正确实现

## 概述

之前基于 `pywinrm` 的实现存在根本性问题：每次执行命令都会创建新的连接，无法保持会话状态。现在我们使用 `pypsrp` 库实现了真正的持久 PowerShell 会话。

## 核心差异

### 错误的实现 (pywinrm)
```python
# 每次 run_cmd() 都是新连接
result = session.run_cmd('cd C:\\temp')  # 新连接
result = session.run_cmd('dir')          # 又是新连接，不在 C:\temp
```

### 正确的实现 (pypsrp)
```python
from pypsrp.wsman import WSMan
from pypsrp.powershell import PowerShell, RunspacePool

# 创建持久连接
wsman = WSMan(server, username, password, auth="ntlm", ssl=False)

# RunspacePool 维持会话状态
with RunspacePool(wsman) as pool:
    # 所有命令在同一个会话中执行
    ps = PowerShell(pool)
    ps.add_script("cd C:\\temp")
    ps.invoke()
    
    ps = PowerShell(pool)  # 新实例，但同一个 pool
    ps.add_script("dir")   # 仍在 C:\temp 目录
    ps.invoke()
```

## 实现特性

1. **真正的持久会话**
   - 使用 `RunspacePool` 维持 PowerShell 会话
   - 命令间保持所有状态（目录、变量、函数等）

2. **会话管理**
   - 支持多个并发会话
   - 每个会话有唯一 ID
   - 会话信息持久化

3. **完整的 PowerShell 支持**
   - 执行任意 PowerShell 命令和脚本
   - 支持管道和输出格式化
   - 保留错误流信息

## 使用示例

### 命令行接口
```bash
# 连接
python python/winrm_client.py --action connect --host server --username user --password pass

# 执行命令
python python/winrm_client.py --action execute --session-id xxx --command "Get-Process"

# 断开连接
python python/winrm_client.py --action disconnect --session-id xxx
```

### 交互式会话
```python
python test_pypsrp_interactive.py
```

## 依赖安装

```bash
pip install pypsrp>=0.8.1
```

## 技术优势

1. **性能提升**：避免重复建立连接，命令执行更快
2. **状态保持**：完整的会话上下文，支持复杂的交互操作
3. **更好的兼容性**：原生 PowerShell 支持，不需要 CMD 包装
4. **错误处理**：完整的错误流和输出流分离

## 迁移指南

从旧的 pywinrm 实现迁移：

1. 更新依赖：`pip install pypsrp`
2. 替换导入：
   ```python
   # 旧
   import winrm
   
   # 新
   from pypsrp.wsman import WSMan
   from pypsrp.powershell import PowerShell, RunspacePool
   ```
3. 使用新的 API 创建持久会话

## 总结

基于 `pypsrp` 的实现解决了之前的所有问题，提供了真正的持久 PowerShell 会话支持，是 CircleRM 项目 WinRM 功能的正确实现方式。 