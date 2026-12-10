import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

/// PBKDF2-HMAC-SHA256 untuk PIN lokal. Format tersimpan: `salt:hash` (base64).
class PinHasher {
  PinHasher._();

  /// Bisa diturunkan di test agar tidak menghabiskan waktu JIT.
  static int iterations = 120000;
  static const saltLength = 16;

  static Uint8List randomSalt() {
    final random = Random.secure();
    return Uint8List.fromList(
      List<int>.generate(saltLength, (_) => random.nextInt(256)),
    );
  }

  static Future<String> create(String pin) async {
    _validate(pin);
    final salt = randomSalt();
    return hash(pin, salt: salt);
  }

  static Future<String> hash(String pin, {required Uint8List salt}) async {
    _validate(pin);
    final bytes = await _derive(pin, salt);
    return '${base64Encode(salt)}:${base64Encode(bytes)}';
  }

  static Future<bool> verify(String pin, String stored) async {
    final parts = stored.split(':');
    if (parts.length != 2) return false;
    try {
      final salt = base64Decode(parts[0]);
      final expected = base64Decode(parts[1]);
      final actual = await _derive(pin, salt);
      if (actual.length != expected.length) return false;
      var difference = 0;
      for (var index = 0; index < actual.length; index++) {
        difference |= actual[index] ^ expected[index];
      }
      return difference == 0;
    } catch (_) {
      return false;
    }
  }

  static Future<List<int>> _derive(String pin, List<int> salt) async {
    _validate(pin);
    final pbkdf2 = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: iterations,
      bits: 256,
    );
    final key = await pbkdf2.deriveKey(
      secretKey: SecretKey(utf8.encode(pin)),
      nonce: salt,
    );
    return key.extractBytes();
  }

  static void _validate(String pin) {
    if (!RegExp(r'^\d{6}$').hasMatch(pin)) {
      throw ArgumentError('PIN harus 6 digit.');
    }
  }
}
