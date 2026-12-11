import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
import '../config/app_config.dart';

class SecurityService {
  final AppConfig config;
  static final Random _random = Random.secure();
  static const int _pbkdf2Iterations = 10000;
  static const int _hashLength = 32;

  SecurityService(this.config);

  /// Hashes a password using PBKDF2-HMAC-SHA256 with a random 16-byte salt.
  String hashPassword(String password) {
    final salt = Uint8List(16);
    for (var i = 0; i < salt.length; i++) {
      salt[i] = _random.nextInt(256);
    }
    final hash = _pbkdf2(utf8.encode(password), salt, _pbkdf2Iterations, _hashLength);
    return 'pbkdf2_sha256\$$_pbkdf2Iterations\$${base64Encode(salt)}\$${base64Encode(hash)}';
  }

  /// Verifies a plain-text password against a stored PBKDF2 hash in constant time.
  bool verifyPassword(String password, String storedHash) {
    final parts = storedHash.split('\$');
    if (parts.length != 4 || parts[0] != 'pbkdf2_sha256') {
      return false;
    }
    final iterations = int.tryParse(parts[1]);
    if (iterations == null || iterations <= 0) return false;
    final salt = base64Decode(parts[2]);
    final expected = base64Decode(parts[3]);
    final actual = _pbkdf2(utf8.encode(password), salt, iterations, expected.length);
    if (actual.length != expected.length) return false;
    var diff = 0;
    for (var i = 0; i < actual.length; i++) {
      diff |= actual[i] ^ expected[i];
    }
    return diff == 0;
  }

  Uint8List _pbkdf2(List<int> password, List<int> salt, int iterations, int keyLength) {
    final hmac = Hmac(sha256, password);
    final numBlocks = (keyLength / 32).ceil();
    final output = BytesBuilder();

    for (var block = 1; block <= numBlocks; block++) {
      final blockBytes = Uint8List(4)
        ..[0] = (block >> 24) & 0xff
        ..[1] = (block >> 16) & 0xff
        ..[2] = (block >> 8) & 0xff
        ..[3] = block & 0xff;
      var u = hmac.convert([...salt, ...blockBytes]).bytes;
      final t = Uint8List.fromList(u);
      for (var i = 1; i < iterations; i++) {
        u = hmac.convert(u).bytes;
        for (var j = 0; j < t.length; j++) {
          t[j] ^= u[j];
        }
      }
      output.add(t);
    }
    return Uint8List.fromList(output.takeBytes().sublist(0, keyLength));
  }

  String hashToken(String token) {
    return sha256.convert(utf8.encode(token)).toString();
  }

  String generateResetCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    return List.generate(8, (_) => chars[_random.nextInt(chars.length)]).join();
  }

  String generateAccessToken({required String userId, required String email}) {
    final jwt = JWT(
      {
        'sub': userId,
        'email': email,
        'type': 'access',
      },
      issuer: 'studyspark_api',
    );
    return jwt.sign(
      SecretKey(config.jwtSecret),
      expiresIn: Duration(minutes: config.jwtAccessExpiryMinutes),
    );
  }

  String generateRefreshToken({required String userId, required String email, required String tokenId}) {
    final jwt = JWT(
      {
        'sub': userId,
        'email': email,
        'jti': tokenId,
        'type': 'refresh',
      },
      issuer: 'studyspark_api',
    );
    return jwt.sign(
      SecretKey(config.jwtRefreshSecret),
      expiresIn: Duration(days: config.jwtRefreshExpiryDays),
    );
  }

  Map<String, dynamic>? verifyAccessToken(String token) {
    try {
      final jwt = JWT.verify(token, SecretKey(config.jwtSecret));
      final payload = Map<String, dynamic>.from(jwt.payload as Map);
      if (payload['type'] != 'access') return null;
      return payload;
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic>? verifyRefreshToken(String token) {
    try {
      final jwt = JWT.verify(token, SecretKey(config.jwtRefreshSecret));
      final payload = Map<String, dynamic>.from(jwt.payload as Map);
      if (payload['type'] != 'refresh') return null;
      return payload;
    } catch (_) {
      return null;
    }
  }
}
