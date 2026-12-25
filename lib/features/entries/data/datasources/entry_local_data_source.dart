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
}
