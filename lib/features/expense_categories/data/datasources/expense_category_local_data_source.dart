import 'package:burrr/core/constants/input_limits.dart';
import 'package:burrr/core/database/app_database.dart';
import 'package:burrr/core/database/database_tables.dart';
import 'package:burrr/core/error/exceptions.dart';
import 'package:burrr/core/sync/sync_outbox.dart';
import 'package:burrr/features/expense_categories/data/models/expense_category_model.dart';
import 'package:burrr/features/expense_categories/domain/entities/expense_category.dart';
import 'package:sqflite/sqflite.dart' as sqflite;

/// Reads and writes expense categories directly in SQLite.
class ExpenseCategoryLocalDataSource {
  const ExpenseCategoryLocalDataSource(this._appDatabase);

  final AppDatabase _appDatabase;

  /// All active categories ordered by id ascending.
  Future<List<ExpenseCategory>> getCategories() async {
    try {
      final database = await _appDatabase.database;
      final rows = await database.query(
        DatabaseTables.expenseCategories,
        where: '${ExpenseCategoryColumns.deletedAt} IS NULL',
        orderBy: '${ExpenseCategoryColumns.id} ASC',
      );
      return rows
          .map((row) => ExpenseCategoryModel.fromDatabaseMap(row).toEntity())
          .toList();
    } on sqflite.DatabaseException catch (error) {
      throw DatabaseException(error.toString());
    }
  }

  /// Inserts a new category and appends its outbox row in one transaction.
  Future<ExpenseCategory> insertCategory({
    required String name,
    required DateTime now,
  }) async {
    final normalizedName = _validateName(name);
    try {
      final database = await _appDatabase.database;
      return await database.transaction((transaction) async {
        await _ensureUniqueName(transaction, normalizedName);
        final insertedId = await transaction
            .insert(DatabaseTables.expenseCategories, {
              ExpenseCategoryColumns.name: normalizedName,
              ExpenseCategoryColumns.createdAt: now.millisecondsSinceEpoch,
              ExpenseCategoryColumns.updatedAt: now.millisecondsSinceEpoch,
            });
        await _appendOutbox(
          transaction,
          entityId: insertedId,
          operation: SyncOperation.upsert,
          now: now,
        );
        return ExpenseCategory(
          id: insertedId,
          name: normalizedName,
          createdAt: now,
          updatedAt: now,
        );
      });
    } on sqflite.DatabaseException catch (error) {
      throw DatabaseException(error.toString());
    }
  }

  /// Renames an active user category and appends its outbox row.
  Future<void> updateCategoryName({
    required int id,
    required String name,
    required DateTime now,
  }) async {
    final normalizedName = _validateName(name);
    if (id == ExpenseCategory.othersId) {
      throw const ValidationException('Others cannot be renamed');
    }
    try {
      final database = await _appDatabase.database;
      await database.transaction((transaction) async {
        await _ensureActiveCategory(transaction, id);
        await _ensureUniqueName(transaction, normalizedName, exceptId: id);
        await transaction.update(
          DatabaseTables.expenseCategories,
          {
            ExpenseCategoryColumns.name: normalizedName,
            ExpenseCategoryColumns.updatedAt: now.millisecondsSinceEpoch,
          },
          where:
              '${ExpenseCategoryColumns.id} = ? '
              'AND ${ExpenseCategoryColumns.deletedAt} IS NULL',
          whereArgs: [id],
        );
        await _appendOutbox(
          transaction,
          entityId: id,
          operation: SyncOperation.upsert,
          now: now,
        );
      });
    } on sqflite.DatabaseException catch (error) {
      throw DatabaseException(error.toString());
    }
  }

  /// Soft-deletes an unused user category and appends its outbox row.
  ///
  /// Entries that reference the category, including soft-deleted entries,
  /// block deletion with [CategoryInUseException].
  Future<void> deleteCategory({required int id, required DateTime now}) async {
    if (id == ExpenseCategory.othersId) {
      throw const ValidationException('Others cannot be deleted');
    }
    try {
      final database = await _appDatabase.database;
      await database.transaction((transaction) async {
        await _ensureActiveCategory(transaction, id);
        final countRows = await transaction.rawQuery(
          'SELECT COUNT(*) AS count FROM ${DatabaseTables.entries} '
          'WHERE ${EntryColumns.categoryId} = ?',
          [id],
        );
        final entryCount = (countRows.first['count'] as int?) ?? 0;
        if (entryCount > 0) {
          throw CategoryInUseException(entryCount);
        }
        final timestamp = now.millisecondsSinceEpoch;
        await transaction.update(
          DatabaseTables.expenseCategories,
          {
            ExpenseCategoryColumns.deletedAt: timestamp,
            ExpenseCategoryColumns.updatedAt: timestamp,
          },
          where:
              '${ExpenseCategoryColumns.id} = ? '
              'AND ${ExpenseCategoryColumns.deletedAt} IS NULL',
          whereArgs: [id],
        );
        await _appendOutbox(
          transaction,
          entityId: id,
          operation: SyncOperation.delete,
          now: now,
        );
      });
    } on sqflite.DatabaseException catch (error) {
      throw DatabaseException(error.toString());
    }
  }

  String _validateName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const ValidationException('Category name is required');
    }
    if (trimmed.length > InputLimits.maxCategoryNameLength) {
      throw const ValidationException('Category name is too long');
    }
    return trimmed;
  }

  Future<void> _ensureUniqueName(
    sqflite.Transaction transaction,
    String name, {
    int? exceptId,
  }) async {
    final rows = await transaction.rawQuery(
      'SELECT ${ExpenseCategoryColumns.id} FROM '
      '${DatabaseTables.expenseCategories} '
      'WHERE ${ExpenseCategoryColumns.deletedAt} IS NULL '
      'AND ${ExpenseCategoryColumns.name} = ? COLLATE NOCASE '
      '${exceptId == null ? '' : 'AND ${ExpenseCategoryColumns.id} != ? '}'
      'LIMIT 1',
      exceptId == null ? [name] : [name, exceptId],
    );
    if (rows.isNotEmpty) {
      throw const ValidationException('Category name already exists');
    }
  }

  Future<void> _ensureActiveCategory(
    sqflite.Transaction transaction,
    int id,
  ) async {
    final rows = await transaction.query(
      DatabaseTables.expenseCategories,
      columns: [ExpenseCategoryColumns.id],
      where:
          '${ExpenseCategoryColumns.id} = ? '
          'AND ${ExpenseCategoryColumns.deletedAt} IS NULL',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw const ValidationException('Category does not exist');
    }
  }

  Future<void> _appendOutbox(
    sqflite.Transaction transaction, {
    required int entityId,
    required String operation,
    required DateTime now,
  }) {
    return transaction.insert(DatabaseTables.syncOutbox, {
      SyncOutboxColumns.entityType: SyncEntityType.expenseCategory,
      SyncOutboxColumns.entityId: entityId.toString(),
      SyncOutboxColumns.operation: operation,
      SyncOutboxColumns.createdAt: now.millisecondsSinceEpoch,
      SyncOutboxColumns.attemptCount: 0,
    });
  }
}
