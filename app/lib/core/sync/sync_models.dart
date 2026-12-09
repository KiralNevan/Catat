class RemoteTransaction {
  const RemoteTransaction({
    required this.id,
    required this.clientId,
    required this.itemIndex,
    required this.kind,
    required this.amount,
    required this.occurredAt,
    required this.createdAt,
    required this.updatedAt,
    this.walletId,
    this.categoryId,
    this.note,
    this.rawText,
    this.status = 'confirmed',
    this.source = 'text',
    this.deletedAt,
  });

  final String id;
  final String clientId;
  final int itemIndex;
  final String kind;
  final int amount;
  final String? walletId;
  final String? categoryId;
  final String? note;
  final String? rawText;
  final DateTime occurredAt;
  final String status;
  final String source;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  factory RemoteTransaction.fromMap(Map<String, dynamic> map) {
    return RemoteTransaction(
      id: map['id'] as String,
      clientId: map['client_id'] as String,
      itemIndex: (map['item_index'] as num?)?.toInt() ?? 0,
      kind: map['kind'] as String? ?? 'expense',
      amount: (map['amount'] as num).toInt(),
      walletId: map['wallet_id'] as String?,
      categoryId: map['category_id'] as String?,
      note: map['note'] as String?,
      rawText: map['raw_text'] as String?,
      occurredAt: DateTime.parse(map['occurred_at'] as String),
      status: map['status'] as String? ?? 'confirmed',
      source: map['source'] as String? ?? 'text',
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
      deletedAt: map['deleted_at'] == null
          ? null
          : DateTime.parse(map['deleted_at'] as String),
    );
  }
}

class ParseResult {
  const ParseResult({required this.items, this.warnings = const []});

  final List<RemoteTransaction> items;
  final List<String> warnings;
}
