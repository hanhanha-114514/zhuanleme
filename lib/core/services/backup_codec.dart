import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

/// A password-protected backup envelope shared by Android and Windows.
///
/// The password is never stored. A fresh salt and nonce are generated for
/// every export, then the payload is authenticated and encrypted with
/// AES-256-GCM.
class BackupCodec {
  BackupCodec({Random? random})
    : _random = random ?? Random.secure(),
      _encryptionIterations = _iterations;

  /// Uses a lower, caller-selected KDF cost for deterministic unit tests.
  BackupCodec.forTesting({Random? random, int iterations = 10000})
    : assert(
        iterations >= _minimumIterations && iterations <= _maximumIterations,
      ),
      _random = random ?? Random(1),
      _encryptionIterations = iterations;

  static const String fileExtension = 'zlmbackup';
  static const String _format = 'zhuanleme.backup';
  static const int _version = 1;
  static const int _iterations = 600000;
  static const int _minimumIterations = 10000;
  static const int _maximumIterations = 1000000;
  static const String _kdfName = 'pbkdf2-hmac-sha256';
  static const String _cipherName = 'aes-256-gcm';

  final Random _random;
  final int _encryptionIterations;
  final AesGcm _cipher = AesGcm.with256bits();

  Future<Uint8List> encrypt(String clearText, String password) async {
    if (password.isEmpty) {
      throw const BackupCodecException('备份密码不能为空');
    }

    final salt = _randomBytes(16);
    final nonce = _cipher.newNonce();
    final key = await _deriveKey(password, salt, _encryptionIterations);
    final box = await _cipher.encrypt(
      utf8.encode(clearText),
      secretKey: key,
      nonce: nonce,
      aad: _associatedData(_encryptionIterations, salt, nonce),
    );
    final envelope = <String, Object>{
      'format': _format,
      'version': _version,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
      'kdf': _kdfName,
      'iterations': _encryptionIterations,
      'salt': base64Encode(salt),
      'cipher': _cipherName,
      'nonce': base64Encode(box.nonce),
      'cipherText': base64Encode(box.cipherText),
      'mac': base64Encode(box.mac.bytes),
    };
    return Uint8List.fromList(utf8.encode(jsonEncode(envelope)));
  }

  Future<String> decrypt(List<int> encryptedBytes, String password) async {
    if (password.isEmpty) {
      throw const BackupCodecException('请输入备份密码');
    }

    try {
      // Some Android document providers and Windows transfer tools prepend a
      // UTF-8 BOM or trailing whitespace. Neither changes the encrypted
      // envelope, but jsonDecode rejects the BOM unless it is removed first.
      final envelopeText = utf8.decode(encryptedBytes).trim();
      final decoded = jsonDecode(
        envelopeText.startsWith('\uFEFF')
            ? envelopeText.substring(1)
            : envelopeText,
      );
      if (decoded is! Map<String, dynamic> ||
          decoded['format'] != _format ||
          decoded['version'] != _version ||
          decoded['kdf'] != _kdfName ||
          decoded['cipher'] != _cipherName) {
        throw const BackupCodecException('这不是有效的赚了么加密备份');
      }

      final iterations = decoded['iterations'];
      if (iterations is! int ||
          iterations < _minimumIterations ||
          iterations > _maximumIterations) {
        throw const BackupCodecException('备份文件的加密参数无效');
      }

      final salt = _decodeField(decoded, 'salt');
      final nonce = _decodeField(decoded, 'nonce');
      final cipherText = _decodeField(decoded, 'cipherText');
      final mac = _decodeField(decoded, 'mac');
      if (salt.length < 16 ||
          nonce.length != _cipher.nonceLength ||
          mac.length != _cipher.macAlgorithm.macLength ||
          cipherText.isEmpty) {
        throw const BackupCodecException('备份文件的加密数据无效');
      }

      final key = await _deriveKey(password, salt, iterations);
      final clearBytes = await _cipher.decrypt(
        SecretBox(cipherText, nonce: nonce, mac: Mac(mac)),
        secretKey: key,
        aad: _associatedData(iterations, salt, nonce),
      );
      return utf8.decode(clearBytes);
    } on BackupCodecException {
      rethrow;
    } on SecretBoxAuthenticationError {
      throw const BackupCodecException('密码错误或备份文件已损坏');
    } on FormatException {
      throw const BackupCodecException('这不是有效的赚了么加密备份');
    } catch (_) {
      throw const BackupCodecException('无法解密：密码错误或备份文件已损坏');
    }
  }

  Future<SecretKey> _deriveKey(
    String password,
    List<int> salt,
    int iterations,
  ) => Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: iterations,
    bits: 256,
  ).deriveKeyFromPassword(password: password, nonce: salt);

  List<int> _randomBytes(int length) =>
      List<int>.generate(length, (_) => _random.nextInt(256), growable: false);

  List<int> _associatedData(int iterations, List<int> salt, List<int> nonce) =>
      utf8.encode(
        '$_format|$_version|$_kdfName|$iterations|$_cipherName|'
        '${base64Encode(salt)}|${base64Encode(nonce)}',
      );

  List<int> _decodeField(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value is! String) {
      throw const BackupCodecException('备份文件缺少必要的加密数据');
    }
    return base64Decode(value);
  }
}

class BackupCodecException implements Exception {
  const BackupCodecException(this.message);

  final String message;

  @override
  String toString() => message;
}
