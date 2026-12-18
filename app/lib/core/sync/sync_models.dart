import 'dart:convert';

class CategoryCandidate {
  const CategoryCandidate({required this.id, required this.name});

  final String id;
  final String name;

  factory CategoryCandidate.fromMap(Map<String, dynamic> map) {
    return CategoryCandidate(
      id: map['id'] as String,
      name: map['name'] as String? ?? 'Tanpa kategori',
    );
  }

  Map<String, dynamic> toMap() => {'id': id, 'name': name};
}

List<CategoryCandidate> decodeCategoryCandidates(String? raw) {
  if (raw == null || raw.isEmpty) return const [];
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map>()
        .map(
          (item) => CategoryCandidate.fromMap(Map<String, dynamic>.from(item)),
        )
        .where((item) => item.id.isNotEmpty)
        .take(3)
        .toList();
  } catch (_) {
    return const [];
  }
}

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
    this.categoryCandidates = const [],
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
  final List<CategoryCandidate> categoryCandidates;

  factory RemoteTransaction.fromMap(Map<String, dynamic> map) {
    final rawCandidates = map['category_candidates'];
    final candidates = rawCandidates is List
        ? rawCandidates
              .whereType<Map>()
              .map(
                (item) =>
                    CategoryCandidate.fromMap(Map<String, dynamic>.from(item)),
              )
              .where((item) => item.id.isNotEmpty)
              .take(3)
              .toList()
        : <CategoryCandidate>[];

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
      categoryCandidates: candidates,
    );
  }
}

class ParseResult {
  const ParseResult({required this.items, this.warnings = const []});

  final List<RemoteTransaction> items;
  final List<String> warnings;
}

class RemoteCategory {
  const RemoteCategory({
    required this.id,
    required this.name,
    required this.kind,
    required this.sortOrder,
    required this.createdAt,
    required this.updatedAt,
    this.userId,
    this.deletedAt,
  });

  final String id;
  final String? userId;
  final String name;
  final String kind;
  final int sortOrder;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  factory RemoteCategory.fromMap(Map<String, dynamic> map) {
    return RemoteCategory(
      id: map['id'] as String,
      userId: map['user_id'] as String?,
      name: map['name'] as String,
      kind: map['kind'] as String? ?? 'expense',
      sortOrder: (map['sort_order'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
      deletedAt: map['deleted_at'] == null
          ? null
          : DateTime.parse(map['deleted_at'] as String),
    );
  }
}

class RemoteWallet {
  const RemoteWallet({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    this.openingBalance = 0,
    this.isDefault = false,
    this.deletedAt,
  });

  final String id;
  final String name;
  final int openingBalance;
  final bool isDefault;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  factory RemoteWallet.fromMap(Map<String, dynamic> map) {
    return RemoteWallet(
      id: map['id'] as String,
      name: map['name'] as String,
      openingBalance: (map['opening_balance'] as num?)?.toInt() ?? 0,
      isDefault: map['is_default'] as bool? ?? false,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
      deletedAt: map['deleted_at'] == null
          ? null
          : DateTime.parse(map['deleted_at'] as String),
    );
  }
}

class ReferenceData {
  const ReferenceData({this.categories = const [], this.wallets = const []});

  final List<RemoteCategory> categories;
  final List<RemoteWallet> wallets;
}

class RemoteWalletTransfer {
  const RemoteWalletTransfer({
    required this.id,
    required this.fromWalletId,
    required this.toWalletId,
    required this.amount,
    required this.occurredAt,
    required this.createdAt,
    required this.updatedAt,
    this.note,
    this.deletedAt,
  });

  final String id;
  final String fromWalletId;
  final String toWalletId;
  final int amount;
  final String? note;
  final DateTime occurredAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  factory RemoteWalletTransfer.fromMap(Map<String, dynamic> map) {
    return RemoteWalletTransfer(
      id: map['id'] as String,
      fromWalletId: map['from_wallet_id'] as String,
      toWalletId: map['to_wallet_id'] as String,
      amount: (map['amount'] as num).toInt(),
      note: map['note'] as String?,
      occurredAt: DateTime.parse(map['occurred_at'] as String),
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
      deletedAt: map['deleted_at'] == null
          ? null
          : DateTime.parse(map['deleted_at'] as String),
    );
  }
}

class RemoteWalletEdit {
  const RemoteWalletEdit({
    required this.id,
    required this.name,
    required this.openingBalance,
    required this.isDefault,
    this.deletedAt,
  });

  final String id;
  final String name;
  final int openingBalance;
  final bool isDefault;
  final DateTime? deletedAt;
}

class RemoteCategoryEdit {
  const RemoteCategoryEdit({
    required this.id,
    required this.name,
    this.kind = 'expense',
    this.sortOrder = 0,
    this.deletedAt,
  });

  final String id;
  final String name;
  final String kind;
  final int sortOrder;
  final DateTime? deletedAt;
}

class RemoteMerchantRule {
  const RemoteMerchantRule({required this.pattern, required this.categoryId});

  final String pattern;
  final String categoryId;

  factory RemoteMerchantRule.fromMap(Map<String, dynamic> map) {
    return RemoteMerchantRule(
      pattern: map['pattern'] as String,
      categoryId: map['category_id'] as String,
    );
  }
}

class RemoteWalletRule {
  const RemoteWalletRule({required this.pattern, required this.walletId});

  final String pattern;
  final String walletId;

  factory RemoteWalletRule.fromMap(Map<String, dynamic> map) {
    return RemoteWalletRule(
      pattern: map['pattern'] as String,
      walletId: map['wallet_id'] as String,
    );
  }
}
