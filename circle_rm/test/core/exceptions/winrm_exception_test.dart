import 'package:flutter_test/flutter_test.dart';
import 'package:circle_rm/core/exceptions/winrm_exception.dart';

void main() {
  group('WinRM Exceptions Tests', () {
    test('WinRMConnectionException should format message correctly', () {
      final exception = WinRMConnectionException(
        'test.example.com',
        5985,
        'Connection refused',
        Exception('Network error'),
      );

      expect(exception.host, equals('test.example.com'));
      expect(exception.port, equals(5985));
      expect(exception.message, equals('Connection refused'));
      expect(exception.originalError, isA<Exception>());
      expect(
        exception.toString(),
        contains('Failed to connect to test.example.com:5985'),
      );
      expect(exception.toString(), contains('Connection refused'));
      expect(exception.toString(), contains('Network error'));
    });

    test('WinRMAuthenticationException should format message correctly', () {
      final exception = WinRMAuthenticationException(
        'testuser',
        'TEST',
        'NTLM',
        'Invalid credentials',
        Exception('Auth failed'),
      );

      expect(exception.username, equals('testuser'));
      expect(exception.domain, equals('TEST'));
      expect(exception.authType, equals('NTLM'));
      expect(exception.message, equals('Invalid credentials'));
      expect(exception.originalError, isA<Exception>());
      expect(
        exception.toString(),
        contains('Authentication failed for TEST\\testuser using NTLM'),
      );
      expect(exception.toString(), contains('Invalid credentials'));
      expect(exception.toString(), contains('Auth failed'));
    });

    test('WinRMCommandException should format message correctly', () {
      final exception = WinRMCommandException(
        'dir C:\\',
        1,
        'Access denied',
        'Command execution failed',
        Exception('Permission error'),
      );

      expect(exception.command, equals('dir C:\\'));
      expect(exception.exitCode, equals(1));
      expect(exception.stderr, equals('Access denied'));
      expect(exception.message, equals('Command execution failed'));
      expect(exception.originalError, isA<Exception>());
      expect(exception.toString(), contains('Command execution failed: dir C:\\'));
      expect(exception.toString(), contains('Exit code: 1'));
      expect(exception.toString(), contains('Access denied'));
      expect(exception.toString(), contains('Permission error'));
    });

    test('WinRMProtocolException should format message correctly', () {
      final exception = WinRMProtocolException(
        '2.0',
        'Protocol version not supported',
        Exception('Version mismatch'),
      );

      expect(exception.protocolVersion, equals('2.0'));
      expect(exception.message, equals('Protocol version not supported'));
      expect(exception.originalError, isA<Exception>());
      expect(exception.toString(), contains('Protocol error (version: 2.0)'));
      expect(exception.toString(), contains('Protocol version not supported'));
      expect(exception.toString(), contains('Version mismatch'));
    });

    test('WinRMConfigurationException should format message correctly', () {
      final exception = WinRMConfigurationException(
        'MaxShells',
        'Invalid value',
        Exception('Config error'),
      );

      expect(exception.configItem, equals('MaxShells'));
      expect(exception.message, equals('Invalid value'));
      expect(exception.originalError, isA<Exception>());
      expect(
        exception.toString(),
        contains('Configuration error for MaxShells'),
      );
      expect(exception.toString(), contains('Invalid value'));
      expect(exception.toString(), contains('Config error'));
    });

    test('WinRMSessionException should format message correctly', () {
      final exception = WinRMSessionException(
        'session-123',
        'Session expired',
        Exception('Timeout'),
      );

      expect(exception.sessionId, equals('session-123'));
      expect(exception.message, equals('Session expired'));
      expect(exception.originalError, isA<Exception>());
      expect(exception.toString(), contains('Session error (ID: session-123)'));
      expect(exception.toString(), contains('Session expired'));
      expect(exception.toString(), contains('Timeout'));
    });

    test('Exceptions should handle null originalError', () {
      const connectionException = WinRMConnectionException(
        'test.example.com',
        5985,
        'Connection refused',
      );
      const authException = WinRMAuthenticationException(
        'testuser',
        'TEST',
        'NTLM',
        'Invalid credentials',
      );
      const commandException = WinRMCommandException(
        'dir C:\\',
        1,
        'Access denied',
        'Command execution failed',
      );
      const protocolException = WinRMProtocolException(
        '2.0',
        'Protocol version not supported',
      );
      const configException = WinRMConfigurationException(
        'MaxShells',
        'Invalid value',
      );
      const sessionException = WinRMSessionException(
        'session-123',
        'Session expired',
      );

      expect(connectionException.originalError, isNull);
      expect(authException.originalError, isNull);
      expect(commandException.originalError, isNull);
      expect(protocolException.originalError, isNull);
      expect(configException.originalError, isNull);
      expect(sessionException.originalError, isNull);

      expect(connectionException.toString(), isNot(contains('Caused by')));
      expect(authException.toString(), isNot(contains('Caused by')));
      expect(commandException.toString(), isNot(contains('Caused by')));
      expect(protocolException.toString(), isNot(contains('Caused by')));
      expect(configException.toString(), isNot(contains('Caused by')));
      expect(sessionException.toString(), isNot(contains('Caused by')));
    });
  });
} 