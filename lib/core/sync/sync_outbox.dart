/// Values written to `sync_outbox.entity_type`.
abstract final class SyncEntityType {
  static const String entry = 'entry';
}

/// Values written to `sync_outbox.operation`.
abstract final class SyncOperation {
  static const String upsert = 'upsert';
  static const String delete = 'delete';
}
