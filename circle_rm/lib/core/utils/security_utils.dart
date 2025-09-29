import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart';

/// 安全工具类
class SecurityUtils {
  static final _key = Key.fromSecureRandom(32);
  static final _iv = IV.fromSecureRandom(16);
  static final _encrypter = Encrypter(AES(_key));

  /// 加密敏感数据
  static String encrypt(String data) {
    return _encrypter.encrypt(data, iv: _iv).base64;
  }

  /// 解密数据
  static String decrypt(String encryptedData) {
    try {
      final encrypted = Encrypted.fromBase64(encryptedData);
      return _encrypter.decrypt(encrypted, iv: _iv);
    } catch (e) {
      throw Exception('Failed to decrypt data: ${e.toString()}');
    }
  }

  /// 生成安全的随机字符串
  static String generateSecureRandomString(int length) {
    const chars = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!@#\$%^&*()';
    final random = Random.secure();
    return List.generate(length, (index) => chars[random.nextInt(chars.length)]).join();
  }

  /// 生成密码哈希
  static String hashPassword(String password, String salt) {
    final bytes = utf8.encode(password + salt);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  /// 生成盐值
  static String generateSalt() {
    return generateSecureRandomString(16);
  }

  /// 验证密码
  static bool verifyPassword(String password, String hash, String salt) {
    final computedHash = hashPassword(password, salt);
    return computedHash == hash;
  }

  /// 生成会话令牌
  static String generateSessionToken() {
    final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
    final random = generateSecureRandomString(32);
    final combined = '$timestamp:$random';
    return base64Url.encode(utf8.encode(combined));
  }

  /// 验证会话令牌
  static bool verifySessionToken(String token, {Duration? maxAge}) {
    try {
      final decoded = utf8.decode(base64Url.decode(token));
      final parts = decoded.split(':');
      if (parts.length != 2) {
        return false;
      }

      final timestamp = int.parse(parts[0]);
      final tokenTime = DateTime.fromMillisecondsSinceEpoch(timestamp);
      final now = DateTime.now();

      if (maxAge != null) {
        return now.difference(tokenTime) <= maxAge;
      }

      return true;
    } catch (e) {
      return false;
    }
  }

  /// 清理敏感数据
  static void clearSensitiveData(String data) {
    // 在 Dart 中，字符串是不可变的，所以我们不能直接覆盖内存
    // 这个方法主要用于提醒开发者在使用后清理敏感数据
    // 实际的内存清理需要依赖垃圾回收
  }

  /// 生成 HMAC
  static String generateHMAC(String data, String key) {
    final hmac = Hmac(sha256, utf8.encode(key));
    final digest = hmac.convert(utf8.encode(data));
    return digest.toString();
  }

  /// 验证 HMAC
  static bool verifyHMAC(String data, String key, String expectedHmac) {
    final computedHmac = generateHMAC(data, key);
    return computedHmac == expectedHmac;
  }
} 