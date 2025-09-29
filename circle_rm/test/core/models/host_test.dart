import 'package:flutter_test/flutter_test.dart';
import 'package:circle_rm/core/models/host.dart';

void main() {
  group('Host Model Tests', () {
    test('should create a Host instance with required parameters', () {
      final host = Host(
        id: 'test-1',
        name: 'Test Host',
        computerName: 'test-server',
        domain: 'test.local',
      );

      expect(host.id, equals('test-1'));
      expect(host.name, equals('Test Host'));
      expect(host.computerName, equals('test-server'));
      expect(host.domain, equals('test.local'));
      expect(host.port, isNull); // 现在默认为 null
      expect(host.useSSL, equals(false)); // default value
      expect(host.description, isNull);
      expect(host.group, isNull);
    });

    test('should create a Host instance with all parameters', () {
      final host = Host(
        id: 'test-2',
        name: 'Full Test Host',
        computerName: 'test-server-2',
        domain: 'test.local',
        port: 5986,
        useSSL: true,
        description: 'Test description',
        group: 'Test group',
      );

      expect(host.id, equals('test-2'));
      expect(host.name, equals('Full Test Host'));
      expect(host.computerName, equals('test-server-2'));
      expect(host.domain, equals('test.local'));
      expect(host.port, equals(5986));
      expect(host.useSSL, equals(true));
      expect(host.description, equals('Test description'));
      expect(host.group, equals('Test group'));
    });

    test('should create a copy with modified values', () {
      final host = Host(
        id: 'test-3',
        name: 'Original Host',
        computerName: 'original-server',
        domain: 'original.local',
      );

      final modifiedHost = host.copyWith(
        name: 'Modified Host',
        port: 5986,
        useSSL: true,
      );

      expect(modifiedHost.id, equals('test-3')); // unchanged
      expect(modifiedHost.name, equals('Modified Host')); // changed
      expect(modifiedHost.computerName, equals('original-server')); // unchanged
      expect(modifiedHost.domain, equals('original.local')); // unchanged
      expect(modifiedHost.port, equals(5986)); // changed
      expect(modifiedHost.useSSL, equals(true)); // changed
    });

    test('should convert to and from JSON', () {
      final originalHost = Host(
        id: 'test-4',
        name: 'JSON Test Host',
        computerName: 'json-server',
        domain: 'json.local',
        port: 5986,
        useSSL: true,
        description: 'JSON test description',
        group: 'JSON test group',
      );

      final json = originalHost.toJson();
      final deserializedHost = Host.fromJson(json);

      expect(deserializedHost.id, equals(originalHost.id));
      expect(deserializedHost.name, equals(originalHost.name));
      expect(deserializedHost.computerName, equals(originalHost.computerName));
      expect(deserializedHost.domain, equals(originalHost.domain));
      expect(deserializedHost.port, equals(originalHost.port));
      expect(deserializedHost.useSSL, equals(originalHost.useSSL));
      expect(deserializedHost.description, equals(originalHost.description));
      expect(deserializedHost.group, equals(originalHost.group));
    });

    test('should handle null port in JSON', () {
      final originalHost = Host(
        id: 'test-5',
        name: 'Null Port Host',
        computerName: 'null-port-server',
        domain: 'test.local',
        port: null,
        useSSL: false,
      );

      final json = originalHost.toJson();
      final deserializedHost = Host.fromJson(json);

      expect(deserializedHost.port, isNull);
      expect(deserializedHost.toJson()['port'], isNull);
    });
  });
} 