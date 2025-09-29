import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/credential.dart';

class CredentialService {
  static const String _storageKey = 'credentials';
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  Future<void> saveCredential(String id, WinRMCredential credential) async {
    final credentials = await _loadCredentials();
    credentials[id] = credential;
    await _saveCredentials(credentials);
  }

  Future<WinRMCredential?> getCredential(String id) async {
    final credentials = await _loadCredentials();
    return credentials[id];
  }

  Future<void> deleteCredential(String id) async {
    final credentials = await _loadCredentials();
    credentials.remove(id);
    await _saveCredentials(credentials);
  }

  Future<List<String>> getCredentialIds() async {
    final credentials = await _loadCredentials();
    return credentials.keys.toList();
  }

  Future<Map<String, WinRMCredential>> _loadCredentials() async {
    try {
      final data = await _storage.read(key: _storageKey);
      if (data == null) {
        return {};
      }

      final Map<String, dynamic> jsonData = jsonDecode(data);
      return jsonData.map((key, value) => MapEntry(
        key,
        WinRMCredential.fromJson(value as Map<String, dynamic>),
      ));
    } catch (e) {
      // If there's an error reading the storage, return empty map
      return {};
    }
  }

  Future<void> _saveCredentials(Map<String, WinRMCredential> credentials) async {
    final jsonData = credentials.map((key, value) => MapEntry(
      key,
      value.toJson(),
    ));

    await _storage.write(
      key: _storageKey,
      value: jsonEncode(jsonData),
    );
  }

  // Helper method to create a secure credential ID
  String createCredentialId(String domain, String username) {
    return '$domain\\$username';
  }
} 