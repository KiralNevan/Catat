import 'dart:convert';
import 'dart:io';

import 'package:catat/core/parser/amount_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final fixture = File('../shared/parser_cases.json');
  final cases = jsonDecode(fixture.readAsStringSync()) as List<dynamic>;

  group('amount parser', () {
    for (final item in cases) {
      final input = item['input'] as String;
      final expectedAmounts = (item['amounts'] as List<dynamic>).cast<int>();
      final expectedSegments = item['segments'] as int;

      test(input, () {
        final amounts = extractAmounts(input);
        expect(amounts.map((amount) => amount.value).toList(), expectedAmounts);
        expect(splitCaptureSegments(input).length, expectedSegments);
      });
    }
  });

  group('noteFromText', () {
    test('membuang nominal satuan', () {
      expect(noteFromText('kopi 30rb'), 'kopi');
      expect(noteFromText('teh 5rb'), 'teh');
    });

    test('membuang nominal rupiah di tengah kalimat', () {
      expect(
        noteFromText('tisu rp30.900 pakai blue by BCA'),
        'tisu pakai blue by BCA',
      );
    });

    test('membuang nominal angka kata', () {
      expect(noteFromText('ojol delapan belas ribu'), 'ojol');
    });

    test('merapikan spasi dan tanda baca sisa', () {
      expect(noteFromText('kopi, 30rb'), 'kopi');
      expect(noteFromText('makan siang 25rb.'), 'makan siang');
    });

    test('membuang kata sambung menggantung di akhir', () {
      expect(noteFromText('jual saham untuk 10000000'), 'jual saham');
      expect(noteFromText('makan siang untuk 25rb'), 'makan siang');
    });

    test('tetap kosong kalau isinya hanya nominal', () {
      expect(noteFromText('25rb'), '');
    });
  });
}
