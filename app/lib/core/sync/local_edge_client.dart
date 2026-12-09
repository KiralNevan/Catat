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
      final note = (segments.length == amounts.length
              ? segments[index]
              : text)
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

    return ParseResult(
      items: items,
      warnings: const ['llm_unavailable'],
    );
  }

  @override
  Future<List<RemoteTransaction>> pullTransactions(DateTime since) async {
    return const [];
  }
}
