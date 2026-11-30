import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// 一次密码哈希的结果。[salt] 和 [hash] 都是 base64。
class PasswordDigest {
  final String salt;
  final String hash;
  final int iterations;

  const PasswordDigest({
    required this.salt,
    required this.hash,
    required this.iterations,
  });
}

/// PBKDF2-HMAC-SHA256。
///
/// 本地账号不上传密码，这里用随机盐 + 多轮迭代，避免把明文写进
/// SharedPreferences。以后换成服务端账号时，这套实现可以整体替换。
class PasswordHasher {
  static const defaultIterations = 12000;
  static final _random = Random.secure();

  static PasswordDigest create(String password, {int iterations = defaultIterations}) {
    final saltBytes = List<int>.generate(16, (_) => _random.nextInt(256));
    final salt = base64Encode(saltBytes);
    return PasswordDigest(
      salt: salt,
      hash: hash(password, salt, iterations),
      iterations: iterations,
    );
  }

  static String hash(String password, String salt, int iterations) {
    final hmac = Hmac(sha256, utf8.encode(password));
    final saltBytes = base64Decode(salt);

    // PBKDF2 第一个块：salt || INT(1)
    var block = hmac.convert([...saltBytes, 0, 0, 0, 1]).bytes;
    final result = List<int>.from(block);
    for (var i = 1; i < iterations; i++) {
      block = hmac.convert(block).bytes;
      for (var j = 0; j < result.length; j++) {
        result[j] ^= block[j];
      }
    }
    return base64Encode(result);
  }

  static bool verify(
    String password, {
    required String salt,
    required String expectedHash,
    required int iterations,
  }) {
    final actual = base64Decode(hash(password, salt, iterations));
    final expected = base64Decode(expectedHash);
    return _constantTimeEquals(actual, expected);
  }

  static bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}
