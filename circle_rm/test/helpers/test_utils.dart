import 'dart:io';
import 'package:circle_rm/core/models/credential.dart';
import 'package:circle_rm/core/models/host.dart';

/// 测试工具类
class TestUtils {
  /// 创建测试主机配置
  static Host createTestHost() {
    return Host(
      id: 'test-host-1',
      name: 'Test Host',
      domain: 'test.local',
      computerName: 'test-server',
      port: null,
      useSSL: false,
      description: 'Test host for integration tests',
      group: 'Test Group',
    );
  }

  /// 创建测试凭据
  static WinRMCredential createTestCredential() {
    return WinRMCredential(
      domain: 'TEST',
      username: 'testuser',
      password: 'testpass',
      authType: AuthType.ntlm,
    );
  }

  /// 检查 Python 和 PyWinRM 是否可用
  static bool isPyWinRMAvailable() {
    try {
      final result = Process.runSync('python', ['-c', 'import winrm']);
      return result.exitCode == 0;
    } catch (e) {
      return false;
    }
  }

  /// 创建临时目录
  static Future<Directory> createTempDir() async {
    final systemTemp = Directory.systemTemp;
    final tempPath = '${systemTemp.path}/circle_rm_test_${DateTime.now().millisecondsSinceEpoch}';
    return await Directory(tempPath).create(recursive: true);
  }

  /// 删除目录及其内容
  static Future<void> deleteDirectory(Directory directory) async {
    if (await directory.exists()) {
      await directory.delete(recursive: true);
    }
  }

  /// 创建测试配置
  static Map<String, dynamic> createTestConfig() {
    return {
      'app': {
        'name': 'CircleRM-Test',
        'version': '1.0.0',
        'environment': 'test'
      },
      'connection': {
        'defaultStrategy': 'PowerShell',
        'timeout': 5000,
        'retries': 1
      }
    };
  }
} 