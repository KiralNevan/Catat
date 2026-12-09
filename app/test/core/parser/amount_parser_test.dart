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
}
