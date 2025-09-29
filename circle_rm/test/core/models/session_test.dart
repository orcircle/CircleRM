import 'package:flutter_test/flutter_test.dart';
import 'package:circle_rm/core/models/session.dart';
import 'package:circle_rm/core/models/host.dart';
import 'package:circle_rm/core/models/credential.dart';
import '../../helpers/test_utils.dart';

void main() {
  group('WinRMSession Model Tests', () {
    late Host testHost;
    late WinRMCredential testCredential;

    setUp(() {
      testHost = TestUtils.createTestHost();
      testCredential = TestUtils.createTestCredential();
    });

    test('should create a WinRMSession instance with required parameters', () {
      final session = WinRMSession(
        id: 'test-session-1',
        name: 'Test Session',
        host: testHost,
        credential: testCredential,
      );

      expect(session.id, equals('test-session-1'));
      expect(session.name, equals('Test Session'));
      expect(session.host, equals(testHost));
      expect(session.credential, equals(testCredential));
      expect(session.state, equals(SessionState.connecting));
      expect(session.lastConnected, isNull);
      expect(session.description, isNull);
      expect(session.group, isNull);
    });

    test('should create a WinRMSession instance with all parameters', () {
      final now = DateTime.now();
      final session = WinRMSession(
        id: 'test-session-2',
        name: 'Full Test Session',
        host: testHost,
        credential: testCredential,
        startTime: now,
        lastConnected: now,
        state: SessionState.connected,
        description: 'Test description',
        group: 'Test group',
      );

      expect(session.id, equals('test-session-2'));
      expect(session.name, equals('Full Test Session'));
      expect(session.host, equals(testHost));
      expect(session.credential, equals(testCredential));
      expect(session.state, equals(SessionState.connected));
      expect(session.lastConnected, equals(now));
      expect(session.description, equals('Test description'));
      expect(session.group, equals('Test group'));
    });

    test('should create a copy with modified values', () {
      final originalSession = WinRMSession(
        id: 'test-session-3',
        name: 'Original Session',
        host: testHost,
        credential: testCredential,
      );

      final modifiedHost = testHost.copyWith(name: 'Modified Host');
      final modifiedCredential = testCredential.copyWith(username: 'modified_user');
      final now = DateTime.now();

      final modifiedSession = originalSession.copyWith(
        name: 'Modified Session',
        host: modifiedHost,
        credential: modifiedCredential,
        state: SessionState.connected,
        lastConnected: now,
        description: 'Modified description',
        group: 'Modified group',
      );

      expect(modifiedSession.id, equals('test-session-3'));
      expect(modifiedSession.name, equals('Modified Session'));
      expect(modifiedSession.host, equals(modifiedHost));
      expect(modifiedSession.credential, equals(modifiedCredential));
      expect(modifiedSession.state, equals(SessionState.connected));
      expect(modifiedSession.lastConnected, equals(now));
      expect(modifiedSession.description, equals('Modified description'));
      expect(modifiedSession.group, equals('Modified group'));
    });

    test('should convert to and from JSON', () {
      final now = DateTime.now();
      final originalSession = WinRMSession(
        id: 'test-session-4',
        name: 'JSON Test Session',
        host: testHost,
        credential: testCredential,
        startTime: now,
        lastConnected: now,
        state: SessionState.connected,
        description: 'JSON test description',
        group: 'JSON test group',
      );

      final json = originalSession.toJson();
      final deserializedSession = WinRMSession.fromJson(json);

      expect(deserializedSession.id, equals(originalSession.id));
      expect(deserializedSession.name, equals(originalSession.name));
      expect(deserializedSession.host.toJson(), equals(originalSession.host.toJson()));
      expect(deserializedSession.credential.toJson(), equals(originalSession.credential.toJson()));
      expect(deserializedSession.state, equals(originalSession.state));
      expect(deserializedSession.lastConnected?.toIso8601String(), 
             equals(originalSession.lastConnected?.toIso8601String()));
      expect(deserializedSession.description, equals(originalSession.description));
      expect(deserializedSession.group, equals(originalSession.group));
    });
  });
} 