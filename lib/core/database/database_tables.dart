/// Table names used by the Burrr database.
abstract final class DatabaseTables {
  static const String entries = 'entries';
  static const String expenseCategories = 'expense_categories';
  static const String syncOutbox = 'sync_outbox';
}

/// Column names of the `entries` table.
abstract final class EntryColumns {
  static const String id = 'id';
  static const String amount = 'amount';
  static const String occurredAt = 'occurred_at';
  static const String note = 'note';
  static const String paymentMode = 'payment_mode';
  static const String kind = 'kind';
  static const String categoryId = 'category_id';
  static const String createdAt = 'created_at';
  static const String updatedAt = 'updated_at';
  static const String deletedAt = 'deleted_at';
}

/// Column names of the `expense_categories` table.
abstract final class ExpenseCategoryColumns {
  static const String id = 'id';
  static const String name = 'name';
  static const String createdAt = 'created_at';
  static const String updatedAt = 'updated_at';
  static const String deletedAt = 'deleted_at';
}

/// Aliases produced by joined read queries.
abstract final class EntryQueryAliases {
  static const String categoryName = 'category_name';
}

/// Column names of the `sync_outbox` table.
abstract final class SyncOutboxColumns {
  static const String id = 'id';
  static const String entityType = 'entity_type';
  static const String entityId = 'entity_id';
  static const String operation = 'operation';
  static const String createdAt = 'created_at';
  static const String attemptCount = 'attempt_count';
  static const String lastError = 'last_error';
}
