import 'sync_models.dart';

class EdgeException implements Exception {
  const EdgeException(this.code, this.message, {this.status});

  final String code;
  final String message;
  final int? status;

  @override
  String toString() => 'EdgeException($code): $message';
}

abstract class EdgeClient {
  Future<ParseResult> parseTransaction({
    required String clientId,
    required String text,
    required DateTime now,
    String source = 'text',
  });

  Future<List<RemoteTransaction>> pullTransactions(DateTime since);

  /// Mengirim edit/hapus lokal. Mengembalikan id yang benar-benar diterima
  /// server supaya baris yang belum ada di server tetap pending.
  Future<Set<String>> pushTransactionEdits(List<RemoteTransaction> rows);

  Future<ReferenceData> pullReferenceData();

  Future<void> pushMerchantRules(List<RemoteMerchantRule> rules);

  Future<List<RemoteMerchantRule>> pullMerchantRules();

  Future<void> pushWalletRules(List<RemoteWalletRule> rules);

  Future<List<RemoteWalletRule>> pullWalletRules();

  Future<void> pushCategoryEdits(List<RemoteCategoryEdit> edits);

  Future<void> pushWalletEdits(List<RemoteWalletEdit> edits);

  Future<Set<String>> pushWalletTransfers(List<RemoteWalletTransfer> transfers);

  Future<List<RemoteWalletTransfer>> pullWalletTransfers();
}
