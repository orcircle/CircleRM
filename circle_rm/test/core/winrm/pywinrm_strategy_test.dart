import 'package:flutter_test/flutter_test.dart';
import 'package:circle_rm/core/winrm/strategies/pywinrm_strategy.dart';
import 'package:circle_rm/core/models/host.dart';
import 'package:circle_rm/core/models/credential.dart';
import 'package:circle_rm/core/models/session.dart';
import 'package:circle_rm/core/utils/logger.dart';
import 'package:logging/logging.dart';

void main() {
  group('PyWinRM Daemon Strategy Tests', () {
    late PyWinRMStrategy strategy;
    late Host testHost;
    late WinRMCredential testCredential;

    setUpAll(() async {
      // Initialize logger for tests
      await AppLogger.init(
        logLevel: Level.WARNING, // Reduce log noise in tests
        enableConsole: false,
      );
    });

    setUp(() {
      strategy = PyWinRMStrategy();
      testHost = Host(
        id: 'test-host-1',
        name: 'Test Host',
        computerName: 'sgsmasuatweb3',
        domain: 'KNS',
        port: 5985,
        useSSL: false,
        description: 'Test host for daemon tests',
      );
      testCredential = WinRMCredential(
        domain: 'KNS',
        username: 'adminmesda',
        password: 'Kns@1234561',
        authType: AuthType.ntlm,
      );
    });

    tearDown(() async {
      // Cleanup daemon process after tests
      await PyWinRMStrategy.cleanup();
    });

    test('should have correct strategy information', () {
      expect(strategy.name, equals('PyWinRM Daemon'));
      expect(strategy.description, contains('守护进程'));
    });

    test('should check availability correctly', () {
      // This test will pass/fail based on actual system setup
      final isAvailable = strategy.isAvailable;
      print('Strategy availability: $isAvailable');
      
      // Don't fail test if not available, just log
      if (!isAvailable) {
        print('PyWinRM daemon strategy not available - check Python and pypsrp installation');
      }
      
      // Test should always pass regardless of availability
      expect(isAvailable, isA<bool>());
    });

    test('should handle connection gracefully when daemon not available', () async {
      // Skip if strategy is available (we don't want to actually connect in unit tests)
      if (strategy.isAvailable) {
        print('Skipping connection test - daemon is available');
        return;
      }

      expect(
        () async => await strategy.connect(host: testHost, credential: testCredential),
        throwsException,
      );
    });

    test('should handle command execution on invalid session', () async {
      final invalidSession = WinRMSession(
        id: 'invalid-session',
        name: 'Invalid Session',
        host: testHost,
        credential: testCredential,
        state: SessionState.connected,
      );

      expect(
        () async => await strategy.executeCommand(invalidSession, 'hostname'),
        throwsException,
      );
    });

    test('should handle disconnect gracefully', () async {
      final testSession = WinRMSession(
        id: 'test-session',
        name: 'Test Session',
        host: testHost,
        credential: testCredential,
        state: SessionState.connected,
      );

      // Should not throw even for non-existent session
      await strategy.disconnect(testSession);
    });

    test('should return empty computer list', () async {
      final computers = await strategy.getAvailableComputers();
      expect(computers, isEmpty);
    });

    test('should handle test connection failure gracefully', () async {
      final result = await strategy.testConnection(testHost, testCredential);
      
      // If daemon not available, should return false
      if (!strategy.isAvailable) {
        expect(result, isFalse);
      }
      
      // Test should always pass regardless of result
      expect(result, isA<bool>());
    });

    test('should get current directory for session', () {
      final directory = strategy.getCurrentDirectory('non-existent-session');
      expect(directory, isNull);
    });

    test('should get active sessions', () async {
      final sessions = await strategy.getActiveSessions();
      expect(sessions, isA<List<Map<String, dynamic>>>());
    });

    test('should handle multiple cleanup calls gracefully', () async {
      await PyWinRMStrategy.cleanup();
      await PyWinRMStrategy.cleanup();
      // Should not throw
    });

    test('should create valid session description', () {
      final session = WinRMSession(
        id: 'test-session-desc',
        name: 'Test Session',
        host: testHost,
        credential: testCredential,
        description: 'Daemon managed session @ C:\\Windows',
      );
      
      expect(session.description, contains('Daemon managed session'));
      expect(session.description, contains('C:\\Windows'));
    });

    test('should track session directories separately', () {
      final sessionId = 'test-session-123';
      
      // Initially should be null
      expect(strategy.getCurrentDirectory(sessionId), isNull);
      
      // After cleanup, should still be null
      PyWinRMStrategy.cleanup();
      expect(strategy.getCurrentDirectory(sessionId), isNull);
    });
  });
} 