import 'package:uuid/uuid.dart';

import '../parser/amount_parser.dart';
import 'edge_client.dart';
import 'sync_models.dart';

/// Edge client lokal untuk dev tanpa Supabase. Hasil selalu needs_review
/// karena tidak ada LLM untuk menentukan kategori.
class LocalEdgeClient implements EdgeClient {
  LocalEdgeClient({Uuid? uuid, DateTime Function()? clock})
    : _uuid = uuid ?? const Uuid(),
      _clock = clock ?? DateTime.now;

  final Uuid _uuid;
  final DateTime Function() _clock;

  @override
  Future<ParseResult> parseTransaction({
    required String clientId,
    required String text,
    required DateTime now,
    String source = 'text',
  }) async {
    final amounts = extractAmounts(text);
    if (amounts.isEmpty) {
      throw const EdgeException(
        'invalid_input',
        'Nominal belum ketemu. Coba tulis seperti "makan 25rb".',
      );
    }

    final segments = splitCaptureSegments(text);
    final stamp = _clock();
    final items = <RemoteTransaction>[];
    for (var index = 0; index < amounts.length; index++) {
      final amount = amounts[index];
      final note = (segments.length == amounts.length ? segments[index] : text)
          .trim();
      items.add(
        RemoteTransaction(
          id: _uuid.v4(),
          clientId: clientId,
          itemIndex: index,
          kind: 'expense',
          amount: amount.value,
          note: note.length > 120 ? note.substring(0, 120) : note,
          rawText: text,
          occurredAt: now,
          status: 'needs_review',
          source: source,
          createdAt: stamp,
          updatedAt: stamp,
        ),
      );
    }

    return ParseResult(items: items, warnings: const ['llm_unavailable']);
  }

  @override
  Future<List<RemoteTransaction>> pullTransactions(DateTime since) async {
    return const [];
  }

  @override
  Future<Set<String>> pushTransactionEdits(List<RemoteTransaction> rows) async {
    return rows.map((row) => row.id).toSet();
  }

  @override
  Future<ReferenceData> pullReferenceData() async {
    return ReferenceData(categories: _localCategories, wallets: _localWallets);
  }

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

  static final DateTime _stamp = DateTime.utc(2026, 1, 1);

  static final List<RemoteCategory> _localCategories = [
    for (final (index, entry) in <(String, String)>[
      ('Makanan', 'expense'),
      ('Transportasi', 'expense'),
      ('Belanja', 'expense'),
      ('Tagihan', 'expense'),
      ('Hiburan', 'expense'),
      ('Nongkrong', 'expense'),
      ('Kesehatan', 'expense'),
      ('Pendidikan', 'expense'),
      ('Kirim ke orang tua', 'expense'),
      ('Tabungan', 'expense'),
      ('Lain-lain', 'expense'),
      ('Gaji', 'income'),
      ('Uang saku', 'income'),
      ('Freelance', 'income'),
      ('Lain-lain', 'income'),
    ].indexed)
      RemoteCategory(
        id: 'local-cat-${index + 1}',
        name: entry.$1,
        kind: entry.$2,
        sortOrder: (index + 1) * 10,
        createdAt: _stamp,
        updatedAt: _stamp,
      ),
  ];

  static final List<RemoteWallet> _localWallets = [
    RemoteWallet(
      id: 'local-wallet-1',
      name: 'Tunai',
      isDefault: true,
      createdAt: _stamp,
      updatedAt: _stamp,
    ),
    RemoteWallet(
      id: 'local-wallet-2',
      name: 'E-wallet',
      createdAt: _stamp,
      updatedAt: _stamp,
    ),
    RemoteWallet(
      id: 'local-wallet-3',
      name: 'Rekening bank',
      createdAt: _stamp,
      updatedAt: _stamp,
    ),
  ];
}
