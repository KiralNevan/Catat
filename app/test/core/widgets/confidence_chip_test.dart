import 'package:catat/core/models/finance.dart';
import 'package:catat/core/sync/sync_models.dart';
import 'package:catat/core/widgets/transaction_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime.utc(2026, 12, 9, 12);

  Widget wrap(Widget child) {
    return MaterialApp(home: Scaffold(body: child));
  }

  testWidgets('kartu needs_review menampilkan chip kandidat', (tester) async {
    String? selected;
    await tester.pumpWidget(
      wrap(
        TransactionCard(
          amount: 25000,
          note: 'kopi',
          occurredAt: now,
          status: TransactionStatus.needsReview,
          categoryCandidates: const [
            CategoryCandidate(id: 'nongkrong', name: 'Nongkrong'),
            CategoryCandidate(id: 'makanan', name: 'Makanan'),
            CategoryCandidate(id: 'lain', name: 'Lain-lain'),
          ],
          onCandidateSelected: (id) => selected = id,
        ),
      ),
    );

    expect(find.text('Nongkrong'), findsOneWidget);
    expect(find.text('Makanan'), findsOneWidget);
    expect(find.text('Lain-lain'), findsOneWidget);

    await tester.tap(find.text('Nongkrong'));
    expect(selected, 'nongkrong');
  });

  testWidgets('kartu confirmed tidak menampilkan chip', (tester) async {
    await tester.pumpWidget(
      wrap(
        TransactionCard(
          amount: 25000,
          note: 'kopi',
          occurredAt: now,
          status: TransactionStatus.confirmed,
          categoryCandidates: const [
            CategoryCandidate(id: 'nongkrong', name: 'Nongkrong'),
          ],
        ),
      ),
    );

    expect(find.text('Nongkrong'), findsNothing);
  });

  testWidgets('tanpa kandidat tidak ada chip', (tester) async {
    await tester.pumpWidget(
      wrap(
        TransactionCard(
          amount: 25000,
          note: 'kopi',
          occurredAt: now,
          status: TransactionStatus.needsReview,
        ),
      ),
    );

    expect(find.byType(ActionChip), findsNothing);
  });
}
