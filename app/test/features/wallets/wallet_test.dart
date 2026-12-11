import 'package:catat/core/analytics/analytics.dart';
import 'package:catat/core/db/app_database.dart';
import 'package:catat/core/sync/sync_engine.dart';
import 'package:catat/core/sync/sync_providers.dart';
import 'package:catat/features/wallets/wallet_list_screen.dart';
import 'package:catat/features/wallets/wallet_transfer_controller.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

import '../../helpers/fakes.dart';

void main() {
  final now = DateTime.utc(2026, 12, 10, 12);
  late AppDatabase db;
  late TestEdgeClient edge;
  late SyncEngine sync;
  late RecordingAnalytics analytics;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    edge = TestEdgeClient();
    analytics = RecordingAnalytics();
    sync = SyncEngine(
      db: db,
      api: edge,
      connectivity: FakeConnectivity(),
      clock: () => now,
    );

    await db.walletDao.insertWallet(
      WalletsCompanion.insert(
        id: 'tunai',
        name: 'Tunai',
        isDefault: const Value(true),
        openingBalance: const Value(10000),
        createdAt: now,
        updatedAt: now,
      ),
    );
    await db.walletDao.insertWallet(
      WalletsCompanion.insert(
        id: 'ewallet',
        name: 'E-wallet',
        createdAt: now,
        updatedAt: now,
      ),
    );
    await db.transactionDao.insertTransaction(
      TransactionsCompanion.insert(
        id: 't1',
        clientId: 'c1',
        amount: 25000,
        walletId: const Value('tunai'),
        occurredAt: now,
        createdAt: now,
        updatedAt: now,
        status: const Value('confirmed'),
      ),
    );
  });

  tearDown(() async {
    await sync.dispose();
    await db.close();
  });

  Widget wrap() {
    return ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        syncEngineProvider.overrideWithValue(sync),
        analyticsProvider.overrideWithValue(analytics),
        clockProvider.overrideWithValue(() => now),
        uuidProvider.overrideWithValue(const Uuid()),
      ],
      child: const MaterialApp(home: WalletListScreen()),
    );
  }

  test('saldo memperhitungkan transfer antar dompet', () async {
    await db.walletTransferDao.insertTransfer(
      WalletTransfersCompanion.insert(
        id: 'tr-1',
        fromWalletId: 'ewallet',
        toWalletId: 'tunai',
        amount: 5000,
        occurredAt: now,
        createdAt: now,
        updatedAt: now,
      ),
    );
    final balances = await db.walletDao.watchBalances().first;
    expect(
      balances.firstWhere((wallet) => wallet.id == 'ewallet').balance,
      -5000,
    );
    expect(
      balances.firstWhere((wallet) => wallet.id == 'tunai').balance,
      -10000,
    );
  });

  testWidgets('menampilkan dompet, saldo, dan badge default', (tester) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    expect(find.text('Tunai'), findsOneWidget);
    expect(find.text('E-wallet'), findsOneWidget);
    expect(find.text('Default'), findsOneWidget);
    expect(find.text('-Rp15.000'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  });

  testWidgets('tambah dan ganti nama dompet', (tester) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tambah dompet'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Dompet kampus');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('Dompet kampus'), findsOneWidget);
    expect(
      (await db.walletDao.all()).any(
        (wallet) => wallet.name == 'Dompet kampus',
      ),
      isTrue,
    );

    await tester.tap(find.byTooltip('Aksi dompet').at(2));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ubah nama'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Dompet utama');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('Dompet utama'), findsOneWidget);
    expect(analytics.events.containsKey('wallet_changed'), isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  });

  test('controller memindahkan dana dan mengirim ke server', () async {
    final controller = WalletTransferController(
      db: db,
      sync: sync,
      uuid: const Uuid(),
      clock: () => now,
      analytics: analytics,
    );
    await controller.add(
      fromWalletId: 'ewallet',
      toWalletId: 'tunai',
      amount: 5000,
    );
    await Future<void>.delayed(const Duration(milliseconds: 50));

    final transfers = await db.walletTransferDao.watchRecent().first;
    expect(transfers, hasLength(1));
    expect(transfers.single.amount, 5000);
    expect(transfers.single.fromWalletId, 'ewallet');
    expect(transfers.single.toWalletId, 'tunai');
    expect(edge.pushedTransfers, isNotEmpty);

    final balances = await db.walletDao.watchBalances().first;
    expect(
      balances.firstWhere((wallet) => wallet.id == 'ewallet').balance,
      -5000,
    );
    expect(
      balances.firstWhere((wallet) => wallet.id == 'tunai').balance,
      -10000,
    );
  });

  testWidgets('sheet pindah dana terbuka dengan pilihan dompet', (
    tester,
  ) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Pindah dana'));
    await tester.pumpAndSettle();

    expect(find.text('Pindah dana'), findsOneWidget);
    expect(find.byKey(const ValueKey('transfer-from')), findsOneWidget);
    expect(find.byKey(const ValueKey('transfer-to')), findsOneWidget);
    expect(find.byKey(const ValueKey('transfer-amount')), findsOneWidget);

    await tester.tap(find.byTooltip('Tutup'));
    await tester.pumpAndSettle();

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  });

  testWidgets('tap dompet menjadikannya default', (tester) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    await tester.tap(find.text('E-wallet'));
    await tester.pumpAndSettle();

    final wallets = await db.walletDao.all();
    expect(wallets.where((wallet) => wallet.isDefault).single.id, 'ewallet');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  });

  testWidgets('hapus dompet menghilangkannya dari daftar', (tester) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Aksi dompet').at(0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();

    expect(find.text('E-wallet'), findsNothing);
    expect(
      (await db.walletDao.all()).any((wallet) => wallet.id == 'ewallet'),
      isFalse,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  });
}
