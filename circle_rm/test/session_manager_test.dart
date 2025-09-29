import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:circle_rm/core/services/session_manager.dart';
import 'package:circle_rm/core/utils/logger.dart';

void main() {
  group('SessionManager Tests', () {
    late SessionManager sessionManager;

    setUpAll(() async {
      // 初始化日志
      await AppLogger.init(enableConsole: true);
    });

    setUp(() async {
      sessionManager = SessionManager();
      await sessionManager.initialize();
    });

    tearDown(() async {
      await sessionManager.dispose();
    });

    test('should create and retrieve session', () async {
      // 创建会话
      final session = await sessionManager.createSession(
        host: 'test-server.com',
        username: 'testuser',
        password: 'testpass',
        transport: 'ntlm',
        port: 5985,
        useHttps: false,
      );

      expect(session.host, equals('test-server.com'));
      expect(session.username, equals('testuser'));
      expect(session.status, equals(SessionStatus.connected));

      // 获取会话
      final retrievedSession = await sessionManager.getSession(session.id);
      expect(retrievedSession, isNotNull);
      expect(retrievedSession!.host, equals('test-server.com'));
    });

    test('should update session status', () async {
      // 创建会话
      final session = await sessionManager.createSession(
        host: 'test-server.com',
        username: 'testuser',
        password: 'testpass',
        transport: 'ntlm',
      );

      // 更新状态
      await sessionManager.updateSessionStatus(session.id, SessionStatus.disconnected);
      
      final updatedSession = await sessionManager.getSession(session.id);
      expect(updatedSession!.status, equals(SessionStatus.disconnected));
    });

    test('should delete session', () async {
      // 创建会话
      final session = await sessionManager.createSession(
        host: 'test-server.com',
        username: 'testuser',
        password: 'testpass',
        transport: 'ntlm',
      );

      // 删除会话
      await sessionManager.deleteSession(session.id);
      
      final deletedSession = await sessionManager.getSession(session.id);
      expect(deletedSession, isNull);
    });

    test('should get active sessions', () async {
      // 创建多个会话
      final session1 = await sessionManager.createSession(
        host: 'server1.com',
        username: 'user1',
        password: 'pass1',
        transport: 'ntlm',
      );

      final session2 = await sessionManager.createSession(
        host: 'server2.com',
        username: 'user2',
        password: 'pass2',
        transport: 'kerberos',
      );

      final activeSessions = sessionManager.getActiveSessions();
      expect(activeSessions.length, equals(2));
      expect(activeSessions.any((s) => s.host == 'server1.com'), isTrue);
      expect(activeSessions.any((s) => s.host == 'server2.com'), isTrue);
    });

    test('should handle session expiration', () async {
      // 创建会话
      final session = await sessionManager.createSession(
        host: 'test-server.com',
        username: 'testuser',
        password: 'testpass',
        transport: 'ntlm',
      );

      // 模拟会话过期（修改最后使用时间）
      session.lastUsed = DateTime.now().subtract(const Duration(hours: 25));
      
      // 获取会话时应该自动删除过期会话
      final expiredSession = await sessionManager.getSession(session.id);
      expect(expiredSession, isNull);
    });

    test('should encrypt and decrypt session data', () async {
      // 创建会话
      final session = await sessionManager.createSession(
        host: 'secure-server.com',
        username: 'admin',
        password: 'secret123',
        transport: 'ntlm',
        useHttps: true,
      );

      // 验证会话数据被正确加密存储
      final sessionFile = File('sessions/${session.id}.json');
      expect(await sessionFile.exists(), isTrue);
      
      final encryptedData = await sessionFile.readAsString();
      // 验证数据是加密的（不是明文 JSON）
      expect(encryptedData.contains('"host"'), isFalse);
      expect(encryptedData.contains('"password"'), isFalse);

      // 验证能正确解密和恢复
      final restoredSession = await sessionManager.getSession(session.id);
      expect(restoredSession, isNotNull);
      expect(restoredSession!.host, equals('secure-server.com'));
      expect(restoredSession.username, equals('admin'));
      expect(restoredSession.password, equals('secret123'));
    });

    test('should cleanup expired sessions', () async {
      // 创建多个会话
      final session1 = await sessionManager.createSession(
        host: 'server1.com',
        username: 'user1',
        password: 'pass1',
        transport: 'ntlm',
      );

      final session2 = await sessionManager.createSession(
        host: 'server2.com',
        username: 'user2',
        password: 'pass2',
        transport: 'ntlm',
      );

      // 模拟一个会话过期
      session1.lastUsed = DateTime.now().subtract(const Duration(hours: 25));

      // 清理过期会话
      await sessionManager.cleanupExpiredSessions();

      // 验证过期会话被删除
      final activeSessions = sessionManager.getActiveSessions();
      expect(activeSessions.length, equals(1));
      expect(activeSessions.first.host, equals('server2.com'));
    });

    test('should restore sessions on initialization', () async {
      // 创建会话
      final session = await sessionManager.createSession(
        host: 'persistent-server.com',
        username: 'user',
        password: 'pass',
        transport: 'ntlm',
      );

      // 创建新的 SessionManager 实例（模拟程序重启）
      final newSessionManager = SessionManager();
      await newSessionManager.initialize();

      // 验证会话被恢复
      final restoredSession = await newSessionManager.getSession(session.id);
      expect(restoredSession, isNotNull);
      expect(restoredSession!.host, equals('persistent-server.com'));

      await newSessionManager.dispose();
    });

    test('should handle session summary', () async {
      // 创建会话
      final session = await sessionManager.createSession(
        host: 'summary-server.com',
        username: 'testuser',
        password: 'secretpass',
        transport: 'ntlm',
        port: 5986,
        useHttps: true,
      );

      // 获取会话摘要
      final summary = session.getSummary();
      
      // 验证摘要包含必要信息但不包含敏感信息
      expect(summary['id'], equals(session.id));
      expect(summary['host'], equals('summary-server.com'));
      expect(summary['username'], equals('testuser'));
      expect(summary['transport'], equals('ntlm'));
      expect(summary['port'], equals(5986));
      expect(summary['useHttps'], isTrue);
      expect(summary['status'], equals('connected'));
      expect(summary['isExpired'], isFalse);
      
      // 验证不包含敏感信息
      expect(summary.containsKey('password'), isFalse);
    });
  });
} 