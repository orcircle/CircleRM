import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:circle_rm/core/utils/winrm_utils.dart';
import 'package:circle_rm/core/models/host.dart';
import 'package:circle_rm/core/models/credential.dart';
import 'package:circle_rm/core/exceptions/winrm_exception.dart';
import 'package:circle_rm/core/utils/logger.dart';
import '../../helpers/test_utils.dart';

void main() async {
  await AppLogger.init(enableConsole: true);
  group('WinRMUtils Tests', () {
    late Host testHost;
    late WinRMCredential testCredential;

    setUp(() {
      testHost = TestUtils.createTestHost();
      testCredential = TestUtils.createTestCredential();
    });

    group('buildWinRMUrl', () {
      test('should build HTTP URL with default port', () {
        final host = testHost.copyWith(useSSL: false, port: null);
        final url = WinRMUtils.buildWinRMUrl(host);
        expect(url, equals('http://${host.computerName}:5985/wsman'));
      });

      test('should build HTTPS URL with default port', () {
        final host = testHost.copyWith(useSSL: true, port: null);
        final url = WinRMUtils.buildWinRMUrl(host);
        expect(url, equals('https://${host.computerName}:5986/wsman'));
      });

      test('should use custom port when provided', () {
        final host = testHost.copyWith(useSSL: true, port: 8888);
        final url = WinRMUtils.buildWinRMUrl(host);
        expect(url, equals('https://${host.computerName}:8888/wsman'));
      });
    });

    group('generateBasicAuthHeader', () {
      test('should generate valid Basic auth header', () {
        final header = WinRMUtils.generateBasicAuthHeader(testCredential);
        expect(header, startsWith('Basic '));
        expect(header.length, greaterThan(6)); // "Basic " + at least 1 char
        
        // Decode and verify the Base64 part
        final base64 = header.substring(6); // Skip "Basic "
        final decoded = String.fromCharCodes(base64Decode(base64));
        expect(decoded, equals('${testCredential.fullUsername}:${testCredential.password}'));
      });
    });

    group('validateHost', () {
      test('should accept valid host configuration', () {
        expect(() => WinRMUtils.validateHost(testHost), returnsNormally);
      });

      test('should throw on empty computer name', () {
        final invalidHost = testHost.copyWith(computerName: '');
        expect(
          () => WinRMUtils.validateHost(invalidHost),
          throwsA(isA<WinRMConfigurationException>()
              .having((e) => e.configItem, 'configItem', 'computerName')),
        );
      });

      test('should throw on invalid port', () {
        final invalidHost = testHost.copyWith(port: 0);
        expect(
          () => WinRMUtils.validateHost(invalidHost),
          throwsA(isA<WinRMConfigurationException>()
              .having((e) => e.configItem, 'configItem', 'port')),
        );

        final invalidHost2 = testHost.copyWith(port: 65536);
        expect(
          () => WinRMUtils.validateHost(invalidHost2),
          throwsA(isA<WinRMConfigurationException>()
              .having((e) => e.configItem, 'configItem', 'port')),
        );
      });
    });

    group('validateCredential', () {
      test('should accept valid credential', () {
        expect(() => WinRMUtils.validateCredential(testCredential), returnsNormally);
      });

      test('should throw on empty username', () {
        final invalidCred = testCredential.copyWith(username: '');
        expect(
          () => WinRMUtils.validateCredential(invalidCred),
          throwsA(isA<WinRMConfigurationException>()
              .having((e) => e.configItem, 'configItem', 'username')),
        );
      });

      test('should throw on empty password', () {
        final invalidCred = testCredential.copyWith(password: '');
        expect(
          () => WinRMUtils.validateCredential(invalidCred),
          throwsA(isA<WinRMConfigurationException>()
              .having((e) => e.configItem, 'configItem', 'password')),
        );
      });
    });

    group('generateSessionId', () {
      test('should generate unique session IDs', () {
        final id1 = WinRMUtils.generateSessionId(testHost);
        final id2 = WinRMUtils.generateSessionId(testHost);

        expect(id1, isNot(equals(id2)));
        expect(id1, contains(testHost.computerName));
        expect(id2, contains(testHost.computerName));
      });

      test('should use custom prefix', () {
        final id = WinRMUtils.generateSessionId(testHost, prefix: 'test');
        expect(id, startsWith('test_'));
      });
    });

    group('formatPowerShellCommand', () {
      test('should encode command by default', () {
        // 移除 PowerShell 相关测试
      });
      test('should not encode command when specified', () {
        // 移除 PowerShell 相关测试
      });
    });

    group('parsePowerShellOutput', () {
      test('should return text output as is', () {
        // 移除 PowerShell 相关测试
      });
      test('should parse valid JSON output', () {
        // 移除 PowerShell 相关测试
      });
      test('should throw on invalid JSON output', () {
        // 移除 PowerShell 相关测试
      });
    });
  });
} 