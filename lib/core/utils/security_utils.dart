import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:crypto/crypto.dart';
import 'dart:convert';
import 'dart:typed_data';

class SecurityUtils {
  static final _iv = encrypt.IV.fromLength(16);

  static String hashPassword(String password) {
    final bytes = utf8.encode(password);
    final hash = sha256.convert(bytes);
    return hash.toString();
  }

  static bool verifyPassword(String password, String hashedPassword) {
    return hashPassword(password) == hashedPassword;
  }

  static String encryptData(String plainText, String key) {
    final derivedKey = _deriveKey(key);
    final encrypter = encrypt.Encrypter(encrypt.AES(derivedKey));
    final encrypted = encrypter.encrypt(plainText, iv: _iv);
    return encrypted.base64;
  }

  static String decryptData(String encryptedText, String key) {
    final derivedKey = _deriveKey(key);
    final encrypter = encrypt.Encrypter(encrypt.AES(derivedKey));
    final decrypted = encrypter.decrypt64(encryptedText, iv: _iv);
    return decrypted;
  }

  static encrypt.Key _deriveKey(String key) {
    final bytes = utf8.encode(key);
    final hash = sha256.convert(bytes);
    return encrypt.Key(Uint8List.fromList(hash.bytes));
  }

  static String generateRandomId() {
    final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
    final random = DateTime.now().microsecondsSinceEpoch.toString();
    final combined = '$timestamp$random';
    final hash = md5.convert(utf8.encode(combined));
    return hash.toString().substring(0, 16);
  }
}
