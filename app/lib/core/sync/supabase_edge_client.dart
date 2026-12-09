import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'edge_client.dart';
import 'sync_models.dart';

class SupabaseEdgeClient implements EdgeClient {
  SupabaseEdgeClient({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  @override
  Future<ParseResult> parseTransaction({
    required String clientId,
    required String text,
    required DateTime now,
    String source = 'text',
  }) async {
    try {
      final response = await _client.functions.invoke(
        'parse-transaction',
        body: {
          'client_id': clientId,
          'text': text,
          'now': now.toUtc().toIso8601String(),
          'source': source,
        },
      );
      final data = _asMap(response.data);
      final items = (data['items'] as List<dynamic>? ?? [])
          .map((item) => RemoteTransaction.fromMap(
                Map<String, dynamic>.from(item as Map),
              ))
          .toList();
      final warnings = (data['warnings'] as List<dynamic>? ?? [])
          .map((warning) => warning.toString())
          .toList();
      return ParseResult(items: items, warnings: warnings);
    } on FunctionException catch (error) {
      final details = _asMap(error.details);
      throw EdgeException(
        details['error']?.toString() ?? 'edge_error',
        details['message']?.toString() ?? 'Gagal memproses catatan.',
        status: error.status,
      );
    }
  }

  @override
  Future<List<RemoteTransaction>> pullTransactions(DateTime since) async {
    final rows = await _client
        .from('transactions')
        .select()
        .gt('updated_at', since.toUtc().toIso8601String())
        .order('updated_at', ascending: true)
        .limit(500);

    return (rows as List<dynamic>)
        .map((row) => RemoteTransaction.fromMap(
              Map<String, dynamic>.from(row as Map),
            ))
        .toList();
  }

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    if (value is String && value.isNotEmpty) {
      final decoded = jsonDecode(value);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    }
    return const {};
  }
}
