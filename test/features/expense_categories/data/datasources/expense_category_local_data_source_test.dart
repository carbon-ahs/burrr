import 'dart:io';

import 'package:burrr/core/database/app_database.dart';
import 'package:burrr/core/database/database_backup.dart';
import 'package:burrr/core/database/database_migrations.dart';
import 'package:burrr/core/database/database_tables.dart';
import 'package:burrr/core/error/exceptions.dart' as app;
import 'package:burrr/core/sync/sync_outbox.dart';
import 'package:burrr/features/expense_categories/data/datasources/expense_category_local_data_source.dart';
import 'package:burrr/features/expense_categories/domain/entities/expense_category.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  group(ExpenseCategoryLocalDataSource, () {
    final now = DateTime(2026, 12, 25, 10, 30);
    late Directory temporaryDirectory;
    late AppDatabase appDatabase;
    late ExpenseCategoryLocalDataSource dataSource;

    setUp(() async {
      temporaryDirectory = await Directory.systemTemp.createTemp(
        'burrr_category_datasource_',
      );
      appDatabase = AppDatabase(
        databaseFactory: databaseFactoryFfi,
        databasePath: p.join(temporaryDirectory.path, 'burrr.db'),
        backup: DatabaseBackup(
          backupDirectory: Directory(
            p.join(temporaryDirectory.path, 'backups'),
          ),
        ),
        migrations: DatabaseMigrations.standard,
      );
      dataSource = ExpenseCategoryLocalDataSource(appDatabase);
    });

    tearDown(() async {
      await appDatabase.close();
      if (await temporaryDirectory.exists()) {
        await temporaryDirectory.delete(recursive: true);
      }
    });

    test('getCategories returns active categories ordered by id', () async {
      final second = await dataSource.insertCategory(
        name: 'Groceries',
        now: now,
      );
      final third = await dataSource.insertCategory(name: 'Rent', now: now);

      final categories = await dataSource.getCategories();

      expect(categories.map((category) => category.id), [
        ExpenseCategory.othersId,
        second.id,
        third.id,
      ]);
      expect(categories.first.name, 'Others');
      expect(categories[1], second);
    });

    test('insertCategory writes the row and an outbox upsert', () async {
      final category = await dataSource.insertCategory(
        name: '  Groceries  ',
        now: now,
      );

      expect(category.id, greaterThanOrEqualTo(2));
      expect(category.name, 'Groceries');
      expect(category.createdAt, now);
      expect(category.updatedAt, now);
      expect(category.deletedAt, isNull);

      final database = await appDatabase.database;
      final row = (await database.query(
        DatabaseTables.expenseCategories,
        where: '${ExpenseCategoryColumns.id} = ?',
        whereArgs: [category.id],
      )).single;
      expect(row[ExpenseCategoryColumns.name], 'Groceries');
      expect(row[ExpenseCategoryColumns.createdAt], now.millisecondsSinceEpoch);
      expect(row[ExpenseCategoryColumns.updatedAt], now.millisecondsSinceEpoch);
      expect(row[ExpenseCategoryColumns.deletedAt], isNull);

      final outbox = await database.query(DatabaseTables.syncOutbox);
      expect(outbox, hasLength(1));
      expect(
        outbox.single[SyncOutboxColumns.entityType],
        SyncEntityType.expenseCategory,
      );
      expect(outbox.single[SyncOutboxColumns.entityId], '${category.id}');
      expect(outbox.single[SyncOutboxColumns.operation], SyncOperation.upsert);
      expect(
        outbox.single[SyncOutboxColumns.createdAt],
        now.millisecondsSinceEpoch,
      );
    });

    test('insertCategory rejects blank and too-long names', () async {
      await expectLater(
        dataSource.insertCategory(name: '   ', now: now),
        throwsA(isA<app.ValidationException>()),
      );
      await expectLater(
        dataSource.insertCategory(name: 'a' * 41, now: now),
        throwsA(isA<app.ValidationException>()),
      );
      final database = await appDatabase.database;
      expect(
        await database.query(DatabaseTables.expenseCategories),
        hasLength(1),
      );
      expect(await database.query(DatabaseTables.syncOutbox), isEmpty);
    });

    test('insertCategory rejects case-insensitive duplicates', () async {
      await dataSource.insertCategory(name: 'Food', now: now);

      await expectLater(
        dataSource.insertCategory(name: 'food', now: now),
        throwsA(isA<app.ValidationException>()),
      );
      await expectLater(
        dataSource.insertCategory(name: 'OTHERS', now: now),
        throwsA(isA<app.ValidationException>()),
      );

      final database = await appDatabase.database;
      expect(
        await database.query(DatabaseTables.expenseCategories),
        hasLength(2),
      );
      expect(await database.query(DatabaseTables.syncOutbox), hasLength(1));
    });

    test('insertCategory rolls back when the outbox insert fails', () async {
      final database = await appDatabase.database;
      await database.execute('''
        CREATE TRIGGER fail_outbox_insert BEFORE INSERT ON ${DatabaseTables.syncOutbox}
        BEGIN
          SELECT RAISE(ABORT, 'outbox unavailable');
        END
      ''');

      await expectLater(
        dataSource.insertCategory(name: 'Food', now: now),
        throwsA(isA<app.DatabaseException>()),
      );

      expect(
        await database.query(DatabaseTables.expenseCategories),
        hasLength(1),
      );
    });

    test(
      'updateCategoryName renames, updates updated_at, and writes outbox',
      () async {
        final category = await dataSource.insertCategory(
          name: 'Groceries',
          now: DateTime(2026, 12, 20),
        );
        final renamedAt = now.add(const Duration(days: 1));

        await dataSource.updateCategoryName(
          id: category.id,
          name: '  Food  ',
          now: renamedAt,
        );

        final database = await appDatabase.database;
        final row = (await database.query(
          DatabaseTables.expenseCategories,
          where: '${ExpenseCategoryColumns.id} = ?',
          whereArgs: [category.id],
        )).single;
        expect(row[ExpenseCategoryColumns.name], 'Food');
        expect(
          row[ExpenseCategoryColumns.createdAt],
          category.createdAt.millisecondsSinceEpoch,
        );
        expect(
          row[ExpenseCategoryColumns.updatedAt],
          renamedAt.millisecondsSinceEpoch,
        );

        final outbox = await database.query(
          DatabaseTables.syncOutbox,
          orderBy: '${SyncOutboxColumns.id} ASC',
        );
        expect(outbox, hasLength(2));
        expect(outbox.last[SyncOutboxColumns.operation], SyncOperation.upsert);
        expect(outbox.last[SyncOutboxColumns.entityId], '${category.id}');
        expect(
          outbox.last[SyncOutboxColumns.createdAt],
          renamedAt.millisecondsSinceEpoch,
        );
      },
    );

    test(
      'updateCategoryName rejects Others, missing, inactive, and duplicates',
      () async {
        final food = await dataSource.insertCategory(name: 'Food', now: now);
        final travel = await dataSource.insertCategory(
          name: 'Travel',
          now: now,
        );
        await dataSource.deleteCategory(id: travel.id, now: now);

        await expectLater(
          dataSource.updateCategoryName(id: 1, name: 'Misc', now: now),
          throwsA(isA<app.ValidationException>()),
        );
        await expectLater(
          dataSource.updateCategoryName(id: 999, name: 'Misc', now: now),
          throwsA(isA<app.ValidationException>()),
        );
        await expectLater(
          dataSource.updateCategoryName(id: travel.id, name: 'Misc', now: now),
          throwsA(isA<app.ValidationException>()),
        );
        await expectLater(
          dataSource.updateCategoryName(id: food.id, name: 'others', now: now),
          throwsA(isA<app.ValidationException>()),
        );
        final database = await appDatabase.database;
        final row = (await database.query(
          DatabaseTables.expenseCategories,
          where: '${ExpenseCategoryColumns.id} = ?',
          whereArgs: [food.id],
        )).single;
        expect(row[ExpenseCategoryColumns.name], 'Food');
      },
    );

    test(
      'updateCategoryName allows reusing a soft-deleted category name',
      () async {
        final food = await dataSource.insertCategory(name: 'Food', now: now);
        final travel = await dataSource.insertCategory(
          name: 'Travel',
          now: now,
        );
        await dataSource.deleteCategory(id: travel.id, now: now);

        await dataSource.updateCategoryName(
          id: food.id,
          name: '  travel  ',
          now: now,
        );

        final database = await appDatabase.database;
        final row = (await database.query(
          DatabaseTables.expenseCategories,
          where: '${ExpenseCategoryColumns.id} = ?',
          whereArgs: [food.id],
        )).single;
        expect(row[ExpenseCategoryColumns.name], 'travel');
      },
    );

    test('deleteCategory soft-deletes and writes an outbox delete', () async {
      final category = await dataSource.insertCategory(name: 'Food', now: now);

      await dataSource.deleteCategory(id: category.id, now: now);

      final database = await appDatabase.database;
      final row = (await database.query(
        DatabaseTables.expenseCategories,
        where: '${ExpenseCategoryColumns.id} = ?',
        whereArgs: [category.id],
      )).single;
      expect(row[ExpenseCategoryColumns.deletedAt], now.millisecondsSinceEpoch);
      expect(row[ExpenseCategoryColumns.updatedAt], now.millisecondsSinceEpoch);

      final outbox = await database.query(
        DatabaseTables.syncOutbox,
        orderBy: '${SyncOutboxColumns.id} ASC',
      );
      expect(outbox, hasLength(2));
      expect(outbox.last[SyncOutboxColumns.operation], SyncOperation.delete);
      expect(outbox.last[SyncOutboxColumns.entityId], '${category.id}');
      expect(
        outbox.last[SyncOutboxColumns.createdAt],
        now.millisecondsSinceEpoch,
      );

      final categories = await dataSource.getCategories();
      expect(categories.map((item) => item.id), [ExpenseCategory.othersId]);
    });

    test('deleteCategory rejects Others and missing categories', () async {
      await expectLater(
        dataSource.deleteCategory(id: ExpenseCategory.othersId, now: now),
        throwsA(isA<app.ValidationException>()),
      );
      await expectLater(
        dataSource.deleteCategory(id: 999, now: now),
        throwsA(isA<app.ValidationException>()),
      );
    });

    Future<void> insertEntryRow({
      required String id,
      required String kind,
      int? categoryId,
      int? deletedAt,
    }) async {
      final database = await appDatabase.database;
      await database.insert(DatabaseTables.entries, {
        EntryColumns.id: id,
        EntryColumns.amount: 500,
        EntryColumns.occurredAt: now.millisecondsSinceEpoch,
        EntryColumns.paymentMode: 'cash',
        EntryColumns.kind: kind,
        EntryColumns.categoryId: categoryId,
        EntryColumns.createdAt: now.millisecondsSinceEpoch,
        EntryColumns.updatedAt: now.millisecondsSinceEpoch,
        EntryColumns.deletedAt: deletedAt,
      });
    }

    test('deleteCategory is blocked when active entries use it', () async {
      final category = await dataSource.insertCategory(name: 'Food', now: now);
      await insertEntryRow(
        id: 'entry-1',
        kind: 'expense',
        categoryId: category.id,
      );
      await insertEntryRow(
        id: 'entry-2',
        kind: 'expense',
        categoryId: category.id,
      );

      await expectLater(
        dataSource.deleteCategory(id: category.id, now: now),
        throwsA(
          isA<app.CategoryInUseException>().having(
            (error) => error.entryCount,
            'entryCount',
            2,
          ),
        ),
      );

      final database = await appDatabase.database;
      final row = (await database.query(
        DatabaseTables.expenseCategories,
        where: '${ExpenseCategoryColumns.id} = ?',
        whereArgs: [category.id],
      )).single;
      expect(row[ExpenseCategoryColumns.deletedAt], isNull);
      expect(
        await database.query(
          DatabaseTables.syncOutbox,
          where: '${SyncOutboxColumns.operation} = ?',
          whereArgs: [SyncOperation.delete],
        ),
        isEmpty,
      );
    });

    test('deleteCategory is blocked by soft-deleted entries too', () async {
      final category = await dataSource.insertCategory(name: 'Food', now: now);
      await insertEntryRow(
        id: 'entry-1',
        kind: 'expense',
        categoryId: category.id,
        deletedAt: now.millisecondsSinceEpoch,
      );

      await expectLater(
        dataSource.deleteCategory(id: category.id, now: now),
        throwsA(isA<app.CategoryInUseException>()),
      );

      final database = await appDatabase.database;
      final row = (await database.query(
        DatabaseTables.expenseCategories,
        where: '${ExpenseCategoryColumns.id} = ?',
        whereArgs: [category.id],
      )).single;
      expect(row[ExpenseCategoryColumns.deletedAt], isNull);
    });

    test('deleteCategory rolls back when the outbox insert fails', () async {
      final category = await dataSource.insertCategory(name: 'Food', now: now);
      final database = await appDatabase.database;
      await database.execute('''
        CREATE TRIGGER fail_outbox_insert BEFORE INSERT ON ${DatabaseTables.syncOutbox}
        BEGIN
          SELECT RAISE(ABORT, 'outbox unavailable');
        END
      ''');

      await expectLater(
        dataSource.deleteCategory(id: category.id, now: now),
        throwsA(isA<app.DatabaseException>()),
      );

      final row = (await database.query(
        DatabaseTables.expenseCategories,
        where: '${ExpenseCategoryColumns.id} = ?',
        whereArgs: [category.id],
      )).single;
      expect(row[ExpenseCategoryColumns.deletedAt], isNull);
    });
  });
}
