import 'package:burrr/core/database/app_database.dart';
import 'package:burrr/core/database/database_tables.dart';
import 'package:burrr/core/error/exceptions.dart';
import 'package:burrr/core/sync/sync_outbox.dart';
import 'package:burrr/features/entries/data/models/entry_model.dart';
import 'package:burrr/features/entries/domain/entities/income_entry.dart';
import 'package:sqflite/sqflite.dart' as sqflite;

/// Reads and writes income entries directly in SQLite.
class EntryLocalDataSource {
  const EntryLocalDataSource(this._appDatabase);

  final AppDatabase _appDatabase;

  /// Inserts [entry] and appends its outbox row in a single transaction.
  Future<void> insertEntry(IncomeEntry entry) async {
    try {
      final database = await _appDatabase.database;
      await database.transaction((transaction) async {
        final model = EntryModel.fromEntity(entry);
        await transaction.insert(DatabaseTables.entries, model.toDatabaseMap());
        await transaction.insert(DatabaseTables.syncOutbox, {
          SyncOutboxColumns.entityType: SyncEntityType.entry,
          SyncOutboxColumns.entityId: entry.id,
          SyncOutboxColumns.operation: SyncOperation.upsert,
          SyncOutboxColumns.createdAt: entry.updatedAt.millisecondsSinceEpoch,
          SyncOutboxColumns.attemptCount: 0,
        });
      });
    } on sqflite.DatabaseException catch (error) {
      throw DatabaseException(error.toString());
    }
  }

  /// All active entries, newest first.
  Future<List<IncomeEntry>> getAllEntries() {
    return _queryEntries(orderBy: 'occurred_at DESC, created_at DESC');
  }

  /// Up to [limit] active entries, newest first.
  Future<List<IncomeEntry>> getRecentEntries({required int limit}) {
    if (limit <= 0) {
      return Future.value(const []);
    }
    return _queryEntries(
      orderBy: 'occurred_at DESC, created_at DESC',
      limit: limit,
    );
  }

  /// Active entries with `start <= occurred_at < end`, oldest first.
  Future<List<IncomeEntry>> getEntriesInRange({
    required DateTime start,
    required DateTime end,
  }) {
    return _queryEntries(
      where:
          '${EntryColumns.deletedAt} IS NULL '
          'AND ${EntryColumns.occurredAt} >= ? '
          'AND ${EntryColumns.occurredAt} < ?',
      whereArgs: [start.millisecondsSinceEpoch, end.millisecondsSinceEpoch],
      orderBy: 'occurred_at ASC, created_at ASC',
    );
  }

  Future<List<IncomeEntry>> _queryEntries({
    String where = '${EntryColumns.deletedAt} IS NULL',
    List<Object?> whereArgs = const [],
    required String orderBy,
    int? limit,
  }) async {
    try {
      final database = await _appDatabase.database;
      final rows = await database.query(
        DatabaseTables.entries,
        where: where,
        whereArgs: whereArgs,
        orderBy: orderBy,
        limit: limit,
      );
      return rows
          .map((row) => EntryModel.fromDatabaseMap(row).toEntity())
          .toList();
    } on sqflite.DatabaseException catch (error) {
      throw DatabaseException(error.toString());
    }
  }
}
