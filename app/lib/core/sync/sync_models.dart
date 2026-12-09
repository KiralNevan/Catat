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
}

class ParseResult {
  const ParseResult({required this.items, this.warnings = const []});

  final List<RemoteTransaction> items;
  final List<String> warnings;
}
