import 'package:catat/core/models/finance.dart';
import 'package:catat/core/widgets/status_chip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final entry in {
    TransactionStatus.pending: 'Memproses…',
    TransactionStatus.confirmed: 'Tersimpan',
    TransactionStatus.needsReview: 'Perlu dicek',
    TransactionStatus.failed: 'Gagal, coba lagi',
  }.entries) {
    testWidgets('status ${entry.key.name} menampilkan ${entry.value}', (tester) async {
      await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: StatusChip(status: entry.key))),
      );
      expect(find.text(entry.value), findsOneWidget);
    });
  }
}
