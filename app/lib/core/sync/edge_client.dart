import 'sync_models.dart';

abstract class EdgeClient {
  Future<ParseResult> parseTransaction({
    required String clientId,
    required String text,
    required DateTime now,
  });

  Future<List<RemoteTransaction>> pullTransactions(DateTime since);
}
