import 'package:catat/core/models/finance.dart';
import 'package:catat/core/widgets/transaction_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('transaction card menampilkan nominal, catatan, dan status', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TransactionCard(
            amount: 25000,
            note: 'Makan siang',
            categoryName: 'Makanan',
            status: TransactionStatus.confirmed,
            occurredAt: DateTime(2026, 12, 9, 12, 30),
          ),
        ),
      ),
    );

    expect(find.text('Makan siang'), findsOneWidget);
    expect(find.text('Makanan • 12.30'), findsOneWidget);
    expect(find.text('-Rp25.000'), findsOneWidget);
    expect(find.text('Tersimpan'), findsOneWidget);
  });
}
