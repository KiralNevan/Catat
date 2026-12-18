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
          .map(
            (item) => RemoteTransaction.fromMap(
              Map<String, dynamic>.from(item as Map),
            ),
          )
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
        .map(
          (row) =>
              RemoteTransaction.fromMap(Map<String, dynamic>.from(row as Map)),
        )
        .toList();
  }

  @override
  Future<Set<String>> pushTransactionEdits(List<RemoteTransaction> rows) async {
    final pushed = <String>{};
    for (final row in rows) {
      final updated = await _client
          .from('transactions')
          .update({
            'kind': row.kind,
            'amount': row.amount,
            'wallet_id': row.walletId,
            'category_id': row.categoryId,
            'note': row.note,
            'occurred_at': row.occurredAt.toUtc().toIso8601String(),
            'status': row.status == 'needs_review'
                ? 'needs_review'
                : 'confirmed',
            'deleted_at': row.deletedAt?.toUtc().toIso8601String(),
          })
          .eq('id', row.id)
          .select('id');

      if ((updated as List<dynamic>).isNotEmpty) pushed.add(row.id);
    }
    return pushed;
  }

  @override
  Future<ReferenceData> pullReferenceData() async {
    final categoryRows = await _client
        .from('categories')
        .select()
        .order('sort_order', ascending: true);
    final walletRows = await _client
        .from('wallets')
        .select()
        .order('name', ascending: true);

    final categories = (categoryRows as List<dynamic>)
        .map(
          (row) =>
              RemoteCategory.fromMap(Map<String, dynamic>.from(row as Map)),
        )
        .toList();
    final wallets = (walletRows as List<dynamic>)
        .map(
          (row) => RemoteWallet.fromMap(Map<String, dynamic>.from(row as Map)),
        )
        .toList();

    // RLS also exposes the global category template. Prefer the user's copy
    // when it exists so IDs match the categories stored on transactions.
    final own = categories.where((item) => item.userId != null).toList();
    return ReferenceData(
      categories: own.isNotEmpty ? own : categories,
      wallets: wallets,
    );
  }

  @override
  Future<void> pushMerchantRules(List<RemoteMerchantRule> rules) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null || rules.isEmpty) return;
    await _client
        .from('merchant_rules')
        .upsert(
          rules
              .map(
                (rule) => {
                  'pattern': rule.pattern,
                  'category_id': rule.categoryId,
                },
              )
              .toList(),
          onConflict: 'user_id,pattern',
        );
  }

  @override
  Future<List<RemoteMerchantRule>> pullMerchantRules() async {
    final rows = await _client
        .from('merchant_rules')
        .select('pattern,category_id');
    return (rows as List<dynamic>)
        .map(
          (row) =>
              RemoteMerchantRule.fromMap(Map<String, dynamic>.from(row as Map)),
        )
        .toList();
  }

  @override
  Future<void> pushWalletRules(List<RemoteWalletRule> rules) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null || rules.isEmpty) return;
    await _client
        .from('wallet_rules')
        .upsert(
          rules
              .map(
                (rule) => {'pattern': rule.pattern, 'wallet_id': rule.walletId},
              )
              .toList(),
          onConflict: 'user_id,pattern',
        );
  }

  @override
  Future<List<RemoteWalletRule>> pullWalletRules() async {
    final rows = await _client.from('wallet_rules').select('pattern,wallet_id');
    return (rows as List<dynamic>)
        .map(
          (row) =>
              RemoteWalletRule.fromMap(Map<String, dynamic>.from(row as Map)),
        )
        .toList();
  }

  @override
  Future<void> pushCategoryEdits(List<RemoteCategoryEdit> edits) async {
    if (edits.isEmpty) return;
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return;
    final rows = edits
        .map(
          (edit) => {
            'id': edit.id,
            'name': edit.name,
            'kind': edit.kind,
            'sort_order': edit.sortOrder,
            'deleted_at': edit.deletedAt?.toUtc().toIso8601String(),
          },
        )
        .toList();
    await _client.from('categories').upsert(rows, onConflict: 'id');
  }

  @override
  Future<void> pushWalletEdits(List<RemoteWalletEdit> edits) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return;
    // Server punya unique index satu default per user. Hapus/unset dulu,
    // baru set default baru supaya tidak bentrok.
    final ordered = [...edits]
      ..sort((a, b) {
        if (a.deletedAt != null && b.deletedAt == null) return -1;
        if (a.deletedAt == null && b.deletedAt != null) return 1;
        if (!a.isDefault && b.isDefault) return -1;
        if (a.isDefault && !b.isDefault) return 1;
        return 0;
      });
    for (final edit in ordered) {
      await _client.from('wallets').upsert({
        'id': edit.id,
        'name': edit.name,
        'opening_balance': edit.openingBalance,
        'is_default': edit.isDefault,
        'deleted_at': edit.deletedAt?.toUtc().toIso8601String(),
      }, onConflict: 'id');
    }
  }

  @override
  Future<Set<String>> pushWalletTransfers(
    List<RemoteWalletTransfer> transfers,
  ) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null || transfers.isEmpty) return const {};
    final rows = transfers
        .map(
          (transfer) => {
            'id': transfer.id,
            'from_wallet_id': transfer.fromWalletId,
            'to_wallet_id': transfer.toWalletId,
            'amount': transfer.amount,
            'note': transfer.note,
            'occurred_at': transfer.occurredAt.toUtc().toIso8601String(),
            'created_at': transfer.createdAt.toUtc().toIso8601String(),
            'updated_at': transfer.updatedAt.toUtc().toIso8601String(),
            'deleted_at': transfer.deletedAt?.toUtc().toIso8601String(),
          },
        )
        .toList();
    final saved = await _client
        .from('wallet_transfers')
        .upsert(rows, onConflict: 'id')
        .select('id');
    return (saved as List<dynamic>)
        .map((row) => (row as Map)['id'] as String)
        .toSet();
  }

  @override
  Future<List<RemoteWalletTransfer>> pullWalletTransfers() async {
    final rows = await _client
        .from('wallet_transfers')
        .select()
        .order('occurred_at', ascending: true);
    return (rows as List<dynamic>)
        .map(
          (row) => RemoteWalletTransfer.fromMap(
            Map<String, dynamic>.from(row as Map),
          ),
        )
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
