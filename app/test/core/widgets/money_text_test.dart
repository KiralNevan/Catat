import 'package:catat/core/widgets/money_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('menampilkan rupiah dengan pemisah ribuan', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: MoneyText(25000))),
    );
    expect(find.text('Rp25.000'), findsOneWidget);
  });

  testWidgets('menampilkan tanda minus untuk pengeluaran', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: MoneyText(-25000, showSign: true)),
      ),
    );
    expect(find.text('-Rp25.000'), findsOneWidget);
  });

  testWidgets('menampilkan tanda plus untuk pemasukan', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: MoneyText(25000, showSign: true)),
      ),
    );
    expect(find.text('+Rp25.000'), findsOneWidget);
  });
}
