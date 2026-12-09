enum TransactionKind {
  expense,
  income;

  String get dbValue => name;

  static TransactionKind fromDb(String value) {
    return TransactionKind.values.firstWhere(
      (kind) => kind.name == value,
      orElse: () => TransactionKind.expense,
    );
  }
}

enum TransactionStatus {
  pending,
  confirmed,
  needsReview,
  failed;

  String get dbValue => switch (this) {
        TransactionStatus.pending => 'pending',
        TransactionStatus.confirmed => 'confirmed',
        TransactionStatus.needsReview => 'needs_review',
        TransactionStatus.failed => 'failed',
      };

  static TransactionStatus fromDb(String value) {
    return switch (value) {
      'confirmed' => TransactionStatus.confirmed,
      'needs_review' => TransactionStatus.needsReview,
      'failed' => TransactionStatus.failed,
      _ => TransactionStatus.pending,
    };
  }
}
