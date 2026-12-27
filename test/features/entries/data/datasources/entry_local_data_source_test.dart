import 'dart:io';

import 'package:burrr/core/database/app_database.dart';
import 'package:burrr/core/database/database_backup.dart';
import 'package:burrr/core/database/database_migrations.dart';
import 'package:burrr/core/database/database_tables.dart';
import 'package:burrr/core/error/exceptions.dart' as app;
import 'package:burrr/core/sync/sync_outbox.dart';
import 'package:burrr/features/entries/data/datasources/entry_local_data_source.dart';
import 'package:burrr/features/entries/data/models/entry_model.dart';
import 'package:burrr/features/entries/domain/entities/entry_kind.dart';
import 'package:burrr/features/entries/domain/entities/money_entry.dart';
import 'package:burrr/features/entries/domain/entities/payment_mode.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  group(EntryLocalDataSource, () {
    final occurredAt = DateTime(2026, 12, 25, 9, 30);
    final createdAt = DateTime(2026, 12, 25, 10);
    final updatedAt = DateTime(2026, 12, 25, 10, 5);
    final entry = MoneyEntry(
      id: 'entry-1',
      amount: 1000,
      occurredAt: occurredAt,
      paymentMode: PaymentMode.card,
      note: 'follow-up',
      createdAt: createdAt,
      updatedAt: updatedAt,
    );

    late Directory temporaryDirectory;
    late AppDatabase appDatabase;
    late EntryLocalDataSource dataSource;

    setUp(() async {
      temporaryDirectory = await Directory.systemTemp.createTemp(
        'burrr_entry_datasource_',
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
      dataSource = EntryLocalDataSource(appDatabase);
    });

    tearDown(() async {
      await appDatabase.close();
      if (await temporaryDirectory.exists()) {
        await temporaryDirectory.delete(recursive: true);
      }
    });

    Future<void> insertCategoryRow({
      required int id,
      required String name,
      int? deletedAt,
    }) async {
      final database = await appDatabase.database;
      await database.insert(DatabaseTables.expenseCategories, {
        ExpenseCategoryColumns.id: id,
        ExpenseCategoryColumns.name: name,
        ExpenseCategoryColumns.createdAt: 100,
        ExpenseCategoryColumns.updatedAt: 100,
        ExpenseCategoryColumns.deletedAt: deletedAt,
      });
    }

    MoneyEntry buildEntry({
      required String id,
      required int amount,
      required DateTime occurredAt,
      EntryKind kind = EntryKind.income,
      int? categoryId,
      String? categoryName,
      String? note,
      PaymentMode paymentMode = PaymentMode.cash,
      DateTime? createdAtOverride,
      DateTime? updatedAtOverride,
      DateTime? deletedAt,
    }) {
      return MoneyEntry(
        id: id,
        amount: amount,
        kind: kind,
        categoryId: categoryId,
        categoryName: categoryName,
        occurredAt: occurredAt,
        paymentMode: paymentMode,
        note: note,
        createdAt: createdAtOverride ?? occurredAt,
        updatedAt: updatedAtOverride ?? occurredAt,
        deletedAt: deletedAt,
      );
    }

    Future<void> insertRawEntry(MoneyEntry value) async {
      final database = await appDatabase.database;
      await database.insert(
        DatabaseTables.entries,
        EntryModel.fromEntity(value).toDatabaseMap(),
      );
    }

    test('inserts an income entry and appends an outbox upsert', () async {
      await dataSource.insertEntry(entry);

      final database = await appDatabase.database;
      final entries = await database.query(DatabaseTables.entries);
      expect(entries, hasLength(1));
      final row = entries.single;
      expect(row[EntryColumns.id], 'entry-1');
      expect(row[EntryColumns.amount], 1000);
      expect(row[EntryColumns.kind], 'income');
      expect(row[EntryColumns.categoryId], isNull);
      expect(row[EntryColumns.occurredAt], occurredAt.millisecondsSinceEpoch);
      expect(row[EntryColumns.paymentMode], 'card');
      expect(row[EntryColumns.note], 'follow-up');
      expect(row[EntryColumns.createdAt], createdAt.millisecondsSinceEpoch);
      expect(row[EntryColumns.updatedAt], updatedAt.millisecondsSinceEpoch);
      expect(row[EntryColumns.deletedAt], isNull);

      final outbox = await database.query(DatabaseTables.syncOutbox);
      expect(outbox, hasLength(1));
      final outboxRow = outbox.single;
      expect(outboxRow[SyncOutboxColumns.entityType], 'entry');
      expect(outboxRow[SyncOutboxColumns.entityId], 'entry-1');
      expect(outboxRow[SyncOutboxColumns.operation], 'upsert');
      expect(
        outboxRow[SyncOutboxColumns.createdAt],
        updatedAt.millisecondsSinceEpoch,
      );
      expect(outboxRow[SyncOutboxColumns.attemptCount], 0);
      expect(outboxRow[SyncOutboxColumns.lastError], isNull);
    });

    test('inserts an expense entry with its category id', () async {
      await insertCategoryRow(id: 2, name: 'Groceries');
      final expense = buildEntry(
        id: 'expense-1',
        amount: 500,
        occurredAt: occurredAt,
        kind: EntryKind.expense,
        categoryId: 2,
      );

      await dataSource.insertEntry(expense);

      final database = await appDatabase.database;
      final row = (await database.query(DatabaseTables.entries)).single;
      expect(row[EntryColumns.kind], 'expense');
      expect(row[EntryColumns.categoryId], 2);
    });

    test('rejects expense entries without a category via the CHECK', () async {
      final invalid = buildEntry(
        id: 'expense-1',
        amount: 500,
        occurredAt: occurredAt,
        kind: EntryKind.expense,
      );

      await expectLater(
        dataSource.insertEntry(invalid),
        throwsA(isA<app.DatabaseException>()),
      );
      final database = await appDatabase.database;
      expect(await database.query(DatabaseTables.entries), isEmpty);
      expect(await database.query(DatabaseTables.syncOutbox), isEmpty);
    });

    test('rejects income entries that carry a category id', () async {
      final invalid = buildEntry(
        id: 'income-1',
        amount: 500,
        occurredAt: occurredAt,
        categoryId: 1,
      );

      await expectLater(
        dataSource.insertEntry(invalid),
        throwsA(isA<app.DatabaseException>()),
      );
      final database = await appDatabase.database;
      expect(await database.query(DatabaseTables.entries), isEmpty);
      expect(await database.query(DatabaseTables.syncOutbox), isEmpty);
    });

    test('rejects an expense whose category is missing or inactive', () async {
      await insertCategoryRow(id: 3, name: 'Old', deletedAt: 200);
      final missing = buildEntry(
        id: 'missing-category',
        amount: 500,
        occurredAt: occurredAt,
        kind: EntryKind.expense,
        categoryId: 99,
      );
      final inactive = buildEntry(
        id: 'inactive-category',
        amount: 500,
        occurredAt: occurredAt,
        kind: EntryKind.expense,
        categoryId: 3,
      );

      await expectLater(
        dataSource.insertEntry(missing),
        throwsA(isA<app.ValidationException>()),
      );
      await expectLater(
        dataSource.insertEntry(inactive),
        throwsA(isA<app.ValidationException>()),
      );
      final database = await appDatabase.database;
      expect(await database.query(DatabaseTables.entries), isEmpty);
      expect(await database.query(DatabaseTables.syncOutbox), isEmpty);
    });

    test('rolls back the outbox row when the entry insert fails', () async {
      await dataSource.insertEntry(entry);

      await expectLater(
        dataSource.insertEntry(entry),
        throwsA(isA<app.DatabaseException>()),
      );

      final database = await appDatabase.database;
      expect(await database.query(DatabaseTables.entries), hasLength(1));
      expect(await database.query(DatabaseTables.syncOutbox), hasLength(1));
    });

    group('updateEntry', () {
      test(
        'updates fields, keeps created_at, and appends outbox upsert',
        () async {
          await dataSource.insertEntry(entry);
          final editedAt = DateTime(2026, 12, 26, 12);
          final edited = buildEntry(
            id: 'entry-1',
            amount: 1500,
            occurredAt: occurredAt.add(const Duration(hours: 1)),
            note: 'updated note',
            paymentMode: PaymentMode.mobileBanking,
            createdAtOverride: createdAt,
            updatedAtOverride: editedAt,
          );

          await dataSource.updateEntry(edited);

          final database = await appDatabase.database;
          final row = (await database.query(DatabaseTables.entries)).single;
          expect(row[EntryColumns.amount], 1500);
          expect(
            row[EntryColumns.occurredAt],
            edited.occurredAt.millisecondsSinceEpoch,
          );
          expect(row[EntryColumns.paymentMode], 'mobileBanking');
          expect(row[EntryColumns.note], 'updated note');
          expect(row[EntryColumns.kind], 'income');
          expect(row[EntryColumns.categoryId], isNull);
          expect(row[EntryColumns.createdAt], createdAt.millisecondsSinceEpoch);
          expect(row[EntryColumns.updatedAt], editedAt.millisecondsSinceEpoch);

          final outbox = await database.query(
            DatabaseTables.syncOutbox,
            orderBy: '${SyncOutboxColumns.id} ASC',
          );
          expect(outbox, hasLength(2));
          expect(
            outbox.last[SyncOutboxColumns.operation],
            SyncOperation.upsert,
          );
          expect(outbox.last[SyncOutboxColumns.entityId], 'entry-1');
          expect(
            outbox.last[SyncOutboxColumns.createdAt],
            editedAt.millisecondsSinceEpoch,
          );
        },
      );

      test('updates kind and category id for an expense', () async {
        await insertCategoryRow(id: 2, name: 'Groceries');
        await dataSource.insertEntry(entry);
        final editedAt = DateTime(2026, 12, 26, 12);
        final edited = buildEntry(
          id: 'entry-1',
          amount: 1000,
          occurredAt: occurredAt,
          kind: EntryKind.expense,
          categoryId: 2,
          paymentMode: PaymentMode.card,
          createdAtOverride: createdAt,
          updatedAtOverride: editedAt,
        );

        await dataSource.updateEntry(edited);

        final database = await appDatabase.database;
        final row = (await database.query(DatabaseTables.entries)).single;
        expect(row[EntryColumns.kind], 'expense');
        expect(row[EntryColumns.categoryId], 2);
        expect(row[EntryColumns.updatedAt], editedAt.millisecondsSinceEpoch);
      });

      test(
        'rejects an expense update with a missing or inactive category',
        () async {
          await insertCategoryRow(id: 2, name: 'Groceries');
          await insertCategoryRow(id: 3, name: 'Old', deletedAt: 200);
          final expense = buildEntry(
            id: 'expense-1',
            amount: 500,
            occurredAt: occurredAt,
            kind: EntryKind.expense,
            categoryId: 2,
            createdAtOverride: createdAt,
            updatedAtOverride: occurredAt,
          );
          await dataSource.insertEntry(expense);
          final editedAt = DateTime(2026, 12, 26, 12);

          await expectLater(
            dataSource.updateEntry(
              buildEntry(
                id: 'expense-1',
                amount: 600,
                occurredAt: occurredAt,
                kind: EntryKind.expense,
                categoryId: 3,
                createdAtOverride: createdAt,
                updatedAtOverride: editedAt,
              ),
            ),
            throwsA(isA<app.ValidationException>()),
          );
          await expectLater(
            dataSource.updateEntry(
              buildEntry(
                id: 'expense-1',
                amount: 600,
                occurredAt: occurredAt,
                kind: EntryKind.expense,
                categoryId: 99,
                createdAtOverride: createdAt,
                updatedAtOverride: editedAt,
              ),
            ),
            throwsA(isA<app.ValidationException>()),
          );

          final database = await appDatabase.database;
          final row = (await database.query(DatabaseTables.entries)).single;
          expect(row[EntryColumns.amount], 500);
          expect(row[EntryColumns.categoryId], 2);
          expect(await database.query(DatabaseTables.syncOutbox), hasLength(1));
        },
      );

      test('fails with EntryNotFoundException for missing rows', () async {
        await expectLater(
          dataSource.updateEntry(
            buildEntry(id: 'missing', amount: 500, occurredAt: occurredAt),
          ),
          throwsA(isA<app.EntryNotFoundException>()),
        );
        final database = await appDatabase.database;
        expect(await database.query(DatabaseTables.syncOutbox), isEmpty);
      });

      test('fails with EntryNotFoundException for soft-deleted rows', () async {
        final deleted = buildEntry(
          id: 'deleted',
          amount: 500,
          occurredAt: occurredAt,
          deletedAt: DateTime(2026, 12, 25, 11),
        );
        await insertRawEntry(deleted);

        await expectLater(
          dataSource.updateEntry(
            buildEntry(id: 'deleted', amount: 700, occurredAt: occurredAt),
          ),
          throwsA(isA<app.EntryNotFoundException>()),
        );
        final database = await appDatabase.database;
        final row = (await database.query(DatabaseTables.entries)).single;
        expect(row[EntryColumns.amount], 500);
        expect(await database.query(DatabaseTables.syncOutbox), isEmpty);
      });

      test('rolls back the update when the outbox insert fails', () async {
        await dataSource.insertEntry(entry);
        final database = await appDatabase.database;
        await database.execute('''
          CREATE TRIGGER fail_outbox_insert BEFORE INSERT ON ${DatabaseTables.syncOutbox}
          BEGIN
            SELECT RAISE(ABORT, 'outbox unavailable');
          END
        ''');
        final edited = buildEntry(
          id: 'entry-1',
          amount: 2000,
          occurredAt: occurredAt,
          updatedAtOverride: DateTime(2026, 12, 26, 12),
        );

        await expectLater(
          dataSource.updateEntry(edited),
          throwsA(isA<app.DatabaseException>()),
        );

        final row = (await database.query(DatabaseTables.entries)).single;
        expect(row[EntryColumns.amount], 1000);
        expect(await database.query(DatabaseTables.syncOutbox), hasLength(1));
      });
    });

    group('deleteEntry', () {
      test(
        'soft-deletes the row, keeps category, and appends outbox delete',
        () async {
          await insertCategoryRow(id: 2, name: 'Groceries');
          final expense = buildEntry(
            id: 'expense-1',
            amount: 500,
            occurredAt: occurredAt,
            kind: EntryKind.expense,
            categoryId: 2,
          );
          await dataSource.insertEntry(expense);
          final deletedAt = DateTime(2026, 12, 26, 13);

          await dataSource.deleteEntry(id: 'expense-1', deletedAt: deletedAt);

          final database = await appDatabase.database;
          final row = (await database.query(DatabaseTables.entries)).single;
          expect(row[EntryColumns.deletedAt], deletedAt.millisecondsSinceEpoch);
          expect(row[EntryColumns.updatedAt], deletedAt.millisecondsSinceEpoch);
          expect(row[EntryColumns.categoryId], 2);

          final outbox = await database.query(
            DatabaseTables.syncOutbox,
            orderBy: '${SyncOutboxColumns.id} ASC',
          );
          expect(outbox, hasLength(2));
          expect(
            outbox.last[SyncOutboxColumns.entityType],
            SyncEntityType.entry,
          );
          expect(outbox.last[SyncOutboxColumns.entityId], 'expense-1');
          expect(
            outbox.last[SyncOutboxColumns.operation],
            SyncOperation.delete,
          );
          expect(
            outbox.last[SyncOutboxColumns.createdAt],
            deletedAt.millisecondsSinceEpoch,
          );

          expect(await dataSource.getAllEntries(), isEmpty);
          expect(await dataSource.getRecentEntries(limit: 3), isEmpty);
        },
      );

      test('fails with EntryNotFoundException for missing rows', () async {
        await expectLater(
          dataSource.deleteEntry(id: 'missing', deletedAt: occurredAt),
          throwsA(isA<app.EntryNotFoundException>()),
        );
        final database = await appDatabase.database;
        expect(await database.query(DatabaseTables.syncOutbox), isEmpty);
      });

      test('fails with EntryNotFoundException for soft-deleted rows', () async {
        final deletedAt = DateTime(2026, 12, 25, 11);
        final deleted = buildEntry(
          id: 'deleted',
          amount: 500,
          occurredAt: occurredAt,
          deletedAt: deletedAt,
        );
        await insertRawEntry(deleted);

        await expectLater(
          dataSource.deleteEntry(
            id: 'deleted',
            deletedAt: DateTime(2026, 12, 26),
          ),
          throwsA(isA<app.EntryNotFoundException>()),
        );
        final database = await appDatabase.database;
        final outbox = await database.query(DatabaseTables.syncOutbox);
        expect(outbox, isEmpty);
        final row = (await database.query(DatabaseTables.entries)).single;
        expect(row[EntryColumns.deletedAt], deletedAt.millisecondsSinceEpoch);
      });

      test('rolls back the delete when the outbox insert fails', () async {
        await dataSource.insertEntry(entry);
        final database = await appDatabase.database;
        await database.execute('''
          CREATE TRIGGER fail_outbox_insert BEFORE INSERT ON ${DatabaseTables.syncOutbox}
          BEGIN
            SELECT RAISE(ABORT, 'outbox unavailable');
          END
        ''');

        await expectLater(
          dataSource.deleteEntry(
            id: 'entry-1',
            deletedAt: DateTime(2026, 12, 26),
          ),
          throwsA(isA<app.DatabaseException>()),
        );

        final row = (await database.query(DatabaseTables.entries)).single;
        expect(row[EntryColumns.deletedAt], isNull);
      });
    });

    group('reads', () {
      test(
        'getEntriesInRange returns active entries inside the range',
        () async {
          final start = DateTime(2026, 12, 19);
          final end = DateTime(2026, 12, 26);
          await insertRawEntry(
            buildEntry(
              id: 'before',
              amount: 100,
              occurredAt: DateTime(2026, 12, 18, 23, 59),
            ),
          );
          await insertRawEntry(
            buildEntry(id: 'first', amount: 200, occurredAt: start),
          );
          await insertRawEntry(
            buildEntry(
              id: 'second',
              amount: 300,
              occurredAt: DateTime(2026, 12, 22, 12),
            ),
          );
          await insertRawEntry(
            buildEntry(id: 'boundary', amount: 400, occurredAt: end),
          );
          await insertRawEntry(
            buildEntry(
              id: 'deleted',
              amount: 500,
              occurredAt: DateTime(2026, 12, 21, 9),
              deletedAt: DateTime(2026, 12, 21, 10),
            ),
          );

          final result = await dataSource.getEntriesInRange(
            start: start,
            end: end,
          );

          expect(result.map((item) => item.id), ['first', 'second']);
        },
      );

      test(
        'getRecentEntries returns newest active entries first up to limit',
        () async {
          await insertRawEntry(
            buildEntry(
              id: 'oldest',
              amount: 100,
              occurredAt: DateTime(2026, 12, 20),
            ),
          );
          await insertRawEntry(
            buildEntry(
              id: 'middle',
              amount: 200,
              occurredAt: DateTime(2026, 12, 21),
            ),
          );
          await insertRawEntry(
            buildEntry(
              id: 'newest',
              amount: 300,
              occurredAt: DateTime(2026, 12, 22),
            ),
          );
          await insertRawEntry(
            buildEntry(
              id: 'deleted-newest',
              amount: 400,
              occurredAt: DateTime(2026, 12, 23),
              deletedAt: DateTime(2026, 12, 23, 1),
            ),
          );

          final result = await dataSource.getRecentEntries(limit: 2);

          expect(result.map((item) => item.id), ['newest', 'middle']);
        },
      );

      test(
        'getRecentEntries returns an empty list for a non-positive limit',
        () async {
          await insertRawEntry(
            buildEntry(id: 'entry', amount: 100, occurredAt: occurredAt),
          );

          expect(await dataSource.getRecentEntries(limit: 0), isEmpty);
        },
      );

      test('getAllEntries returns every active entry newest first', () async {
        await insertRawEntry(
          buildEntry(
            id: 'oldest',
            amount: 100,
            occurredAt: DateTime(2026, 12, 20),
          ),
        );
        await insertRawEntry(
          buildEntry(
            id: 'newest',
            amount: 300,
            occurredAt: DateTime(2026, 12, 22),
          ),
        );
        await insertRawEntry(
          buildEntry(
            id: 'deleted',
            amount: 400,
            occurredAt: DateTime(2026, 12, 23),
            deletedAt: DateTime(2026, 12, 23, 1),
          ),
        );

        final result = await dataSource.getAllEntries();

        expect(result.map((item) => item.id), ['newest', 'oldest']);
      });

      test('list queries return category names and reflect renames', () async {
        await insertCategoryRow(id: 2, name: 'Groceries');
        await dataSource.insertEntry(entry);
        await dataSource.insertEntry(
          buildEntry(
            id: 'expense-1',
            amount: 500,
            occurredAt: occurredAt,
            kind: EntryKind.expense,
            categoryId: 2,
          ),
        );

        final beforeRename = await dataSource.getAllEntries();
        expect(beforeRename, hasLength(2));
        final expenseBefore = beforeRename.firstWhere(
          (item) => item.id == 'expense-1',
        );
        expect(expenseBefore.categoryName, 'Groceries');
        final incomeBefore = beforeRename.firstWhere(
          (item) => item.id == 'entry-1',
        );
        expect(incomeBefore.categoryName, isNull);

        final database = await appDatabase.database;
        await database.update(
          DatabaseTables.expenseCategories,
          {ExpenseCategoryColumns.name: 'Food'},
          where: '${ExpenseCategoryColumns.id} = ?',
          whereArgs: [2],
        );

        final afterRename = await dataSource.getRecentEntries(limit: 3);
        expect(
          afterRename.firstWhere((item) => item.id == 'expense-1').categoryName,
          'Food',
        );
        final inRange = await dataSource.getEntriesInRange(
          start: DateTime(2026, 12, 25),
          end: DateTime(2026, 12, 26),
        );
        expect(
          inRange.firstWhere((item) => item.id == 'expense-1').categoryName,
          'Food',
        );
      });
    });
  });
}
