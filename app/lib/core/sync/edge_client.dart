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
}
