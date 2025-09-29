import 'package:flutter_test/flutter_test.dart';
import 'package:circle_rm/core/models/credential.dart';

void main() {
  group('WinRMCredential Model Tests', () {
    test('should create a WinRMCredential instance with required parameters', () {
      final credential = WinRMCredential(
        domain: 'TEST',
        username: 'testuser',
        password: 'testpass',
        authType: AuthType.ntlm,
      );

      expect(credential.domain, equals('TEST'));
      expect(credential.username, equals('testuser'));
      expect(credential.password, equals('testpass'));
      expect(credential.authType, equals(AuthType.ntlm));
    });

    test('should create a WinRMCredential instance with different auth type', () {
      final credential = WinRMCredential(
        domain: 'TEST',
        username: 'testuser',
        password: 'testpass',
        authType: AuthType.basic,
      );

      expect(credential.domain, equals('TEST'));
      expect(credential.username, equals('testuser'));
      expect(credential.password, equals('testpass'));
      expect(credential.authType, equals(AuthType.basic));
    });

    test('should create a copy with modified values', () {
      final credential = WinRMCredential(
        domain: 'ORIGINAL',
        username: 'original_user',
        password: 'original_pass',
        authType: AuthType.ntlm,
      );

      final modifiedCredential = credential.copyWith(
        domain: 'MODIFIED',
        password: 'modified_pass',
        authType: AuthType.basic,
      );

      expect(modifiedCredential.domain, equals('MODIFIED')); // changed
      expect(modifiedCredential.username, equals('original_user')); // unchanged
      expect(modifiedCredential.password, equals('modified_pass')); // changed
      expect(modifiedCredential.authType, equals(AuthType.basic)); // changed
    });

    test('should convert to and from JSON', () {
      final originalCredential = WinRMCredential(
        domain: 'JSON_TEST',
        username: 'json_user',
        password: 'json_pass',
        authType: AuthType.ntlm,
      );

      final json = originalCredential.toJson();
      final deserializedCredential = WinRMCredential.fromJson(json);

      expect(deserializedCredential.domain, equals(originalCredential.domain));
      expect(deserializedCredential.username, equals(originalCredential.username));
      expect(deserializedCredential.password, equals(originalCredential.password));
      expect(deserializedCredential.authType, equals(originalCredential.authType));
    });

    test('should handle all AuthType values', () {
      for (final authType in AuthType.values) {
        final credential = WinRMCredential(
          domain: 'TEST',
          username: 'testuser',
          password: 'testpass',
          authType: authType,
        );

        final json = credential.toJson();
        final deserializedCredential = WinRMCredential.fromJson(json);

        expect(deserializedCredential.authType, equals(authType),
            reason: 'Failed for AuthType: ${authType.toString()}');
      }
    });
  });
} 