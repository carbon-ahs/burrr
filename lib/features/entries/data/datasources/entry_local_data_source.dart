import 'package:burrr/core/database/app_database.dart';
import 'package:burrr/core/database/database_tables.dart';
import 'package:burrr/core/error/exceptions.dart';
import 'package:burrr/core/sync/sync_outbox.dart';
import 'package:burrr/features/entries/data/models/entry_model.dart';
import 'package:burrr/features/entries/domain/entities/entry_kind.dart';
import 'package:burrr/features/entries/domain/entities/money_entry.dart';
import 'package:sqflite/sqflite.dart' as sqflite;

/// Reads and writes income and expense entries directly in SQLite.
class EntryLocalDataSource {
  const EntryLocalDataSource(this._appDatabase);

  final AppDatabase _appDatabase;

  /// Inserts [entry] and appends its outbox row in a single transaction.
  Future<void> insertEntry(MoneyEntry entry) async {
    try {
      final database = await _appDatabase.database;
      await database.transaction((transaction) async {
        await _ensureExpenseCategory(transaction, entry);
        final model = EntryModel.fromEntity(entry);
        await transaction.insert(DatabaseTables.entries, model.toDatabaseMap());
        await _appendOutbox(
          transaction,
          entryId: entry.id,
          operation: SyncOperation.upsert,
          now: entry.updatedAt,
        );
      });
    } on sqflite.DatabaseException catch (error) {
      throw DatabaseException(error.toString());
    }
  }

  /// Updates [entry] and appends its outbox row.
  Future<void> updateEntry(MoneyEntry entry) async {
    try {
      final database = await _appDatabase.database;
      await database.transaction((transaction) async {
        await _ensureExpenseCategory(transaction, entry);
        final updatedRows = await transaction.update(
          DatabaseTables.entries,
          {
            EntryColumns.amount: entry.amount,
            EntryColumns.kind: entry.kind.name,
            EntryColumns.categoryId: entry.categoryId,
            EntryColumns.occurredAt: entry.occurredAt.millisecondsSinceEpoch,
            EntryColumns.paymentMode: entry.paymentMode.name,
            EntryColumns.note: entry.note,
            EntryColumns.updatedAt: entry.updatedAt.millisecondsSinceEpoch,
          },
          where: '${EntryColumns.id} = ?',
          whereArgs: [entry.id],
        );
        if (updatedRows == 0) {
          throw const EntryNotFoundException('Entry does not exist');
        }
        await _appendOutbox(
          transaction,
          entryId: entry.id,
          operation: SyncOperation.upsert,
          now: entry.updatedAt,
        );
      });
    } on sqflite.DatabaseException catch (error) {
      throw DatabaseException(error.toString());
    }
  }

  /// Deletes entry [id] and appends its outbox row.
  Future<void> deleteEntry({
    required String id,
    required DateTime deletedAt,
  }) async {
    try {
      final database = await _appDatabase.database;
      await database.transaction((transaction) async {
        final deletedRows = await transaction.delete(
          DatabaseTables.entries,
          where: '${EntryColumns.id} = ?',
          whereArgs: [id],
        );
        if (deletedRows == 0) {
          throw const EntryNotFoundException('Entry does not exist');
        }
        await _appendOutbox(
          transaction,
          entryId: id,
          operation: SyncOperation.delete,
          now: deletedAt,
        );
      });
    } on sqflite.DatabaseException catch (error) {
      throw DatabaseException(error.toString());
    }
  }

  /// All entries, newest first.
  Future<List<MoneyEntry>> getAllEntries() {
    return _queryEntries(
      orderBy: 'entries.occurred_at DESC, entries.created_at DESC',
    );
  }

  /// Up to [limit] entries, newest first.
  Future<List<MoneyEntry>> getRecentEntries({required int limit}) {
    if (limit <= 0) {
      return Future.value(const []);
    }
    return _queryEntries(
      orderBy: 'entries.occurred_at DESC, entries.created_at DESC',
      limit: limit,
    );
  }

  /// Entries with `start <= occurred_at < end`, oldest first.
  Future<List<MoneyEntry>> getEntriesInRange({
    required DateTime start,
    required DateTime end,
  }) {
    return _queryEntries(
      where:
          'entries.occurred_at >= ? '
          'AND entries.occurred_at < ?',
      whereArgs: [start.millisecondsSinceEpoch, end.millisecondsSinceEpoch],
      orderBy: 'entries.occurred_at ASC, entries.created_at ASC',
    );
  }

  Future<List<MoneyEntry>> _queryEntries({
    String? where,
    List<Object?> whereArgs = const [],
    required String orderBy,
    int? limit,
  }) async {
    try {
      final database = await _appDatabase.database;
      final whereClause = where == null ? '' : 'WHERE $where ';
      final limitClause = limit == null ? '' : 'LIMIT ?';
      final queryArgs = [...whereArgs, if (limit != null) limit];
      final rows = await database.rawQuery(
        'SELECT entries.*, '
        'expense_categories.name AS ${EntryQueryAliases.categoryName} '
        'FROM ${DatabaseTables.entries} '
        'LEFT JOIN ${DatabaseTables.expenseCategories} '
        'ON entries.category_id = expense_categories.id '
        '$whereClause'
        'ORDER BY $orderBy '
        '$limitClause',
        queryArgs,
      );
      return rows
          .map((row) => EntryModel.fromDatabaseMap(row).toEntity())
          .toList();
    } on sqflite.DatabaseException catch (error) {
      throw DatabaseException(error.toString());
    }
  }

  Future<void> _ensureExpenseCategory(
    sqflite.Transaction transaction,
    MoneyEntry entry,
  ) async {
    if (entry.kind != EntryKind.expense) {
      return;
    }
    final categoryId = entry.categoryId;
    if (categoryId == null) {
      return;
    }
    final rows = await transaction.query(
      DatabaseTables.expenseCategories,
      columns: [ExpenseCategoryColumns.id],
      where: '${ExpenseCategoryColumns.id} = ?',
      whereArgs: [categoryId],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw const ValidationException('Expense category is not available');
    }
  }

  Future<void> _appendOutbox(
    sqflite.Transaction transaction, {
    required String entryId,
    required String operation,
    required DateTime now,
  }) {
    return transaction.insert(DatabaseTables.syncOutbox, {
      SyncOutboxColumns.entityType: SyncEntityType.entry,
      SyncOutboxColumns.entityId: entryId,
      SyncOutboxColumns.operation: operation,
      SyncOutboxColumns.createdAt: now.millisecondsSinceEpoch,
      SyncOutboxColumns.attemptCount: 0,
    });
  }
}
