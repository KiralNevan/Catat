import 'dart:typed_data';

import 'package:catat/core/security/pin_hasher.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() {
    PinHasher.iterations = 1000;
  });

  test('PIN 6 digit bisa di-hash dan diverifikasi', () async {
    final stored = await PinHasher.create('123456');

    expect(stored, contains(':'));
    expect(stored.contains('123456'), isFalse);
    expect(await PinHasher.verify('123456', stored), isTrue);
    expect(await PinHasher.verify('654321', stored), isFalse);
  });

  test('salt berbeda menghasilkan hash berbeda', () async {
    final saltA = Uint8List.fromList(List<int>.filled(16, 1));
    final saltB = Uint8List.fromList(List<int>.filled(16, 2));

    final hashA = await PinHasher.hash('123456', salt: saltA);
    final hashB = await PinHasher.hash('123456', salt: saltB);

    expect(hashA, isNot(hashB));
    expect(await PinHasher.verify('123456', hashA), isTrue);
    expect(await PinHasher.verify('123456', hashB), isTrue);
  });

  test('PIN kurang dari 6 digit ditolak', () async {
    expect(
      () => PinHasher.create('12345'),
      throwsA(isA<ArgumentError>()),
    );
    expect(
      () => PinHasher.hash('1234567', salt: PinHasher.randomSalt()),
      throwsA(isA<ArgumentError>()),
    );
  });

  test('hash rusak tidak pernah lolos', () async {
    expect(await PinHasher.verify('123456', 'rusak'), isFalse);
    expect(await PinHasher.verify('123456', 'not-base64:hash'), isFalse);
  });
}
