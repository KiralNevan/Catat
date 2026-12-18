import 'package:catat/core/db/app_database.dart';
import 'package:catat/core/sync/connectivity_service.dart';
import 'package:catat/core/sync/edge_client.dart';
import 'package:catat/core/sync/sync_engine.dart';
import 'package:catat/core/sync/sync_models.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late FakeEdgeClient api;
  late FakeConnectivity connectivity;
  final now = DateTime.utc(2026, 12, 9, 12);

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    api = FakeEdgeClient();
    connectivity = FakeConnectivity();
    await db.pendingCaptureDao.insertCapture(
      PendingCapturesCompanion.insert(
        clientId: 'c1',
        content: 'makan 25rb',
        createdAt: now,
        nextAttemptAt: now,
      ),
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('offline tidak memproses antrean', () async {
    connectivity.online = false;
    final engine = SyncEngine(
      db: db,
      api: api,
      connectivity: connectivity,
      clock: () => now,
    );

    await engine.pushPending();

    expect(api.parseCalls, 0);
    expect(await db.pendingCaptureDao.all(), hasLength(1));
    expect(engine.lastStatus, SyncStatus.offline);
    await engine.dispose();
  });

  test('tanpa consent antrean tidak dikirim ke edge', () async {
    final engine = SyncEngine(
      db: db,
      api: api,
      connectivity: connectivity,
      canUseLlm: () async => false,
      clock: () => now,
    );

    await engine.pushPending();

    expect(api.parseCalls, 0);
    expect(await db.pendingCaptureDao.all(), hasLength(1));
    expect(engine.lastStatus, SyncStatus.idle);
    await engine.dispose();
  });

  test('releaseUnsyncedCaptures menandai kebutuhan review', () async {
    await db.transactionDao.insertTransaction(
      TransactionsCompanion.insert(
        id: 'tx-release',
        clientId: 'c1',
        amount: 25000,
        occurredAt: now,
        createdAt: now,
        updatedAt: now,
        status: const Value('pending'),
        syncStatus: const Value('pending'),
      ),
    );
    final engine = SyncEngine(
      db: db,
      api: api,
      connectivity: connectivity,
      clock: () => now,
    );

    await engine.releaseUnsyncedCaptures();

    expect(await db.pendingCaptureDao.all(), isEmpty);
    final row = (await db.transactionDao.recent()).single;
    expect(row.status, 'needs_review');
    await engine.dispose();
  });

  test('push sukses mengganti pending dengan item server', () async {
    api.parseResult = ParseResult(
      items: [
        RemoteTransaction(
          id: 't1',
          clientId: 'c1',
          itemIndex: 0,
          kind: 'expense',
          amount: 25000,
          occurredAt: now,
          createdAt: now,
          updatedAt: now,
        ),
      ],
    );
    final engine = SyncEngine(
      db: db,
      api: api,
      connectivity: connectivity,
      clock: () => now,
    );

    await engine.pushPending();

    expect(api.parseCalls, 1);
    expect(await db.pendingCaptureDao.all(), isEmpty);
    expect(await db.transactionDao.recent(), hasLength(1));
    expect(engine.lastStatus, SyncStatus.idle);
    await engine.dispose();
  });

  test('push gagal menaikkan attempt dan status error', () async {
    api.parseError = Exception('network');
    final engine = SyncEngine(
      db: db,
      api: api,
      connectivity: connectivity,
      clock: () => now,
    );

    await engine.pushPending();

    final pending = await db.pendingCaptureDao.all();
    expect(pending.single.attempts, 1);
    expect(pending.single.lastError, contains('network'));
    expect(engine.lastStatus, SyncStatus.error);
    await engine.dispose();
  });

  test('pull menyimpan baris server dan last pulled at', () async {
    api.pullRows = [
      RemoteTransaction(
        id: 't2',
        clientId: 'c2',
        itemIndex: 0,
        kind: 'expense',
        amount: 18000,
        occurredAt: now,
        createdAt: now,
        updatedAt: now,
      ),
    ];
    final engine = SyncEngine(
      db: db,
      api: api,
      connectivity: connectivity,
      clock: () => now,
    );

    await engine.pullChanges();

    expect(await db.transactionDao.recent(), hasLength(1));
    expect(await db.syncMetaDao.lastPulledAt(), now);
    expect(engine.lastStatus, SyncStatus.idle);
    await engine.dispose();
  });
}

class FakeEdgeClient implements EdgeClient {
  ParseResult? parseResult;
  Object? parseError;
  List<RemoteTransaction> pullRows = [];
  int parseCalls = 0;

  @override
  Future<ParseResult> parseTransaction({
    required String clientId,
    required String text,
    required DateTime now,
    String source = 'text',
  }) async {
    parseCalls++;
    if (parseError != null) throw parseError!;
    return parseResult ?? const ParseResult(items: []);
  }

  @override
  Future<List<RemoteTransaction>> pullTransactions(DateTime since) async {
    return pullRows;
  }

  @override
  Future<Set<String>> pushTransactionEdits(List<RemoteTransaction> rows) async {
    return rows.map((row) => row.id).toSet();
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
  bool online = true;

  @override
  Future<bool> isOnline() async => online;

  @override
  Stream<bool> get onOnlineChanged => const Stream<bool>.empty();
}
