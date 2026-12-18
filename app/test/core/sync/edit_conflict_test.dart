import 'package:catat/core/db/app_database.dart';
import 'package:catat/core/sync/connectivity_service.dart';
import 'package:catat/core/sync/edge_client.dart';
import 'package:catat/core/sync/sync_engine.dart';
import 'package:catat/core/sync/sync_models.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final serverStart = DateTime.utc(2026, 12, 9, 12);
  final localNow = DateTime.utc(2026, 12, 9, 13);
  late SharedServerClient server;
  late AppDatabase deviceA;
  late AppDatabase deviceB;
  late SyncEngine engineA;
  late SyncEngine engineB;

  Future<void> insertExisting(AppDatabase db, DateTime stamp) {
    return db.transactionDao.insertTransaction(
      TransactionsCompanion.insert(
        id: 't1',
        clientId: 'c1',
        amount: 25000,
        note: const Value('makan siang'),
        occurredAt: stamp,
        createdAt: stamp,
        updatedAt: stamp,
        status: const Value('confirmed'),
        syncStatus: const Value('synced'),
      ),
    );
  }

  setUp(() async {
    server = SharedServerClient(stamp: serverStart);
    deviceA = AppDatabase.forTesting(NativeDatabase.memory());
    deviceB = AppDatabase.forTesting(NativeDatabase.memory());
    engineA = SyncEngine(
      db: deviceA,
      api: server,
      connectivity: FakeConnectivity(),
      clock: () => localNow,
    );
    engineB = SyncEngine(
      db: deviceB,
      api: server,
      connectivity: FakeConnectivity(),
      clock: () => localNow,
    );

    final stamp = server.nextStamp();
    server.rows['t1'] = RemoteTransaction(
      id: 't1',
      clientId: 'c1',
      itemIndex: 0,
      kind: 'expense',
      amount: 25000,
      note: 'makan siang',
      occurredAt: stamp,
      createdAt: stamp,
      updatedAt: stamp,
    );
    await insertExisting(deviceA, stamp);
    await insertExisting(deviceB, stamp);
  });

  tearDown(() async {
    await engineA.dispose();
    await engineB.dispose();
    await deviceA.close();
    await deviceB.close();
  });

  test('edit di perangkat A muncul di perangkat B setelah pull', () async {
    await deviceA.transactionDao.saveEdit(
      id: 't1',
      amount: 30000,
      categoryId: null,
      walletId: null,
      occurredAt: server.rows['t1']!.occurredAt,
      note: 'makan siang',
      now: localNow,
    );
    await engineA.pushEdits();

    expect(server.rows['t1']!.amount, 30000);

    await engineB.pullChanges();

    final row = await deviceB.transactionDao.byId('t1');
    expect(row!.amount, 30000);
    expect(row.syncStatus, 'synced');
  });

  test('soft delete dari perangkat A menghapus baris di perangkat B', () async {
    await deviceA.transactionDao.softDelete('t1', localNow);
    await engineA.pushEdits();
    expect(server.rows['t1']!.deletedAt, isNotNull);

    await engineB.pullChanges();

    expect(await deviceB.transactionDao.recent(), isEmpty);
    expect(await deviceB.transactionDao.byId('t1'), isNull);
  });

  test('edit lokal yang lebih baru tidak ditimpa pull server', () async {
    await deviceB.transactionDao.saveEdit(
      id: 't1',
      amount: 99000,
      categoryId: null,
      walletId: null,
      occurredAt: server.rows['t1']!.occurredAt,
      note: 'edit lokal',
      now: localNow,
    );

    // Pull membawa versi server yang lebih lama.
    await engineB.pullChanges();

    final row = await deviceB.transactionDao.byId('t1');
    expect(row!.amount, 99000);
    expect(row.syncStatus, 'pending');
  });

  test(
    'kartu optimistis yang diedit mempertahankan edit saat parse selesai',
    () async {
      final created = DateTime.utc(2026, 12, 9, 10);
      final edited = DateTime.utc(2026, 12, 9, 11);
      await deviceA.transactionDao.insertTransaction(
        TransactionsCompanion.insert(
          id: 'local-id',
          clientId: 'capture-1',
          amount: 30000,
          note: const Value('hasil edit'),
          occurredAt: created,
          createdAt: created,
          updatedAt: edited,
          status: const Value('pending'),
        ),
      );

      await deviceA.transactionDao.replacePendingWithItems('capture-1', [
        TransactionsCompanion.insert(
          id: 'server-id',
          clientId: 'capture-1',
          amount: 25000,
          note: const Value('hasil parser'),
          occurredAt: created,
          createdAt: created,
          updatedAt: created,
          status: const Value('confirmed'),
          syncStatus: const Value('synced'),
        ),
      ]);

      final rows = await deviceA.transactionDao.rowsByClientId('capture-1');
      expect(rows, hasLength(1));
      expect(rows.single.id, 'server-id');
      expect(rows.single.amount, 30000);
      expect(rows.single.note, 'hasil edit');
      expect(rows.single.syncStatus, 'pending');
    },
  );
}

class SharedServerClient implements EdgeClient {
  SharedServerClient({required this.stamp});

  final Map<String, RemoteTransaction> rows = {};
  DateTime stamp;
  int _tick = 0;

  DateTime nextStamp() {
    _tick++;
    return stamp.add(Duration(seconds: _tick));
  }

  @override
  Future<ParseResult> parseTransaction({
    required String clientId,
    required String text,
    required DateTime now,
    String source = 'text',
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<List<RemoteTransaction>> pullTransactions(DateTime since) async {
    final result =
        rows.values.where((row) => row.updatedAt.isAfter(since)).toList()
          ..sort((a, b) => a.updatedAt.compareTo(b.updatedAt));
    return result;
  }

  @override
  Future<Set<String>> pushTransactionEdits(
    List<RemoteTransaction> edits,
  ) async {
    final pushed = <String>{};
    for (final edit in edits) {
      final existing = rows[edit.id];
      if (existing == null) continue;
      rows[edit.id] = RemoteTransaction(
        id: existing.id,
        clientId: existing.clientId,
        itemIndex: existing.itemIndex,
        kind: edit.kind,
        amount: edit.amount,
        walletId: edit.walletId,
        categoryId: edit.categoryId,
        note: edit.note,
        rawText: existing.rawText,
        occurredAt: edit.occurredAt,
        status: edit.status,
        source: existing.source,
        createdAt: existing.createdAt,
        updatedAt: nextStamp(),
        deletedAt: edit.deletedAt,
      );
      pushed.add(edit.id);
    }
    return pushed;
  }

  @override
  Future<ReferenceData> pullReferenceData() async => const ReferenceData();

  @override
  Future<void> pushMerchantRules(List<RemoteMerchantRule> rules) async {}

  @override
  Future<List<RemoteMerchantRule>> pullMerchantRules() async => const [];

  @override
  Future<void> pushWalletRules(List<RemoteWalletRule> rules) async {}

  @override
  Future<List<RemoteWalletRule>> pullWalletRules() async => const [];

  @override
  Future<void> pushCategoryEdits(List<RemoteCategoryEdit> edits) async {}

  @override
  Future<void> pushWalletEdits(List<RemoteWalletEdit> edits) async {}

  @override
  Future<Set<String>> pushWalletTransfers(
    List<RemoteWalletTransfer> transfers,
  ) async {
    return transfers.map((transfer) => transfer.id).toSet();
  }

  @override
  Future<List<RemoteWalletTransfer>> pullWalletTransfers() async => const [];
}

class FakeConnectivity implements ConnectivityService {
  @override
  Future<bool> isOnline() async => true;

  @override
  Stream<bool> get onOnlineChanged => const Stream<bool>.empty();
}
