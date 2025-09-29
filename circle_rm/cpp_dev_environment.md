# C++ 开发环境配置

## 已安装的工具

✅ **Visual Studio Build Tools 2022** (版本 17.14.7)
- 位置: `C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools`
- 包含: C++ 编译器 (cl.exe), MSBuild, Windows SDK

✅ **CMake** (版本 3.31.6-msvc6)
- 位置: `C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin`
- 已添加到用户 PATH 环境变量

✅ **Windows SDK** (版本 10.0.26100.0)
- 包含在 Visual Studio Build Tools 中

✅ **Flutter** (版本 3.32.4)
- 完全支持 Windows 平台开发

## 验证构建

```bash
# 测试 CMake
cmake --version

# 测试 Flutter Windows 构建
flutter build windows --debug
```

## IDE 支持

✅ **VS Code**
- 已安装 Flutter 扩展支持
- 支持 C++ 开发

✅ **IntelliJ IDEA Ultimate**
- 已安装 Flutter 和 Dart 插件
- 支持 C++ 开发

## 项目配置

项目使用以下 C++ 标准和配置:
- **Windows**: C++17 标准
- **Linux**: C++14 标准  
- CMake 最低版本要求: 3.14 (Windows), 3.13 (Linux)

## 构建命令

```bash
# Windows 调试构建
flutter build windows --debug

# Windows 发布构建
flutter build windows --release

# 只构建 C++ 部分 (在 windows/ 目录)
cmake -B build -S .
cmake --build build
```

## 故障排除

如果遇到构建问题：

1. 确认 CMake 在 PATH 中：`cmake --version`
2. 运行 Flutter 诊断：`flutter doctor -v`
3. 清理构建缓存：`flutter clean`
4. 重新构建：`flutter build windows --debug`

## 开发流程

1. 在 `lib/` 中开发 Dart 代码
2. C++ 平台代码在 `windows/runner/` 和 `linux/runner/` 中
3. 使用 `flutter run -d windows` 进行开发测试
4. 使用 `flutter build windows --release` 构建发布版本
