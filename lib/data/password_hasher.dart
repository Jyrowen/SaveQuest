import 'dart:convert';

import 'package:cryptography/cryptography.dart';

class PasswordDigest {
  const PasswordDigest({required this.salt, required this.hash});

  final String salt;
  final String hash;
}

class PasswordHasher {
  PasswordHasher({this.iterations = 600000})
    : assert(iterations > 0);

  final int iterations;

  Future<PasswordDigest> hash(String password) async {
    final salt = SecretKeyData.random(length: 16).bytes;
    final result = await _derive(password, salt);
    return PasswordDigest(
      salt: base64Encode(salt),
      hash: base64Encode(result),
    );
  }

  Future<bool> verify({
    required String password,
    required String salt,
    required String expectedHash,
  }) async {
    final saltBytes = base64Decode(salt);
    final expectedBytes = base64Decode(expectedHash);
    final actualBytes = await _derive(password, saltBytes);
    return _constantTimeEquals(actualBytes, expectedBytes);
  }

  Future<List<int>> _derive(String password, List<int> salt) async {
    final algorithm = Pbkdf2.hmacSha256(iterations: iterations, bits: 256);
    final key = await algorithm.deriveKeyFromPassword(
      password: password,
      nonce: salt,
    );
    return key.extractBytes();
  }

  bool _constantTimeEquals(List<int> left, List<int> right) {
    if (left.length != right.length) return false;
    var difference = 0;
    for (var index = 0; index < left.length; index++) {
      difference |= left[index] ^ right[index];
    }
    return difference == 0;
  }
}
