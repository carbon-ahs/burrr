import 'dart:io';

import 'package:burrr/core/database/database_migrations.dart';
import 'package:burrr/core/database/database_tables.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  Future<Database> openStandardDatabase() {
    return databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: DatabaseMigrations.standard.latestVersion,
        onCreate: DatabaseMigrations.standard.onCreate,
      ),
    );
  }

  Future<int> insertValidEntry(
    Database database, {
    String id = 'entry-1',
    String kind = 'income',
    int? categoryId,
  }) {
    return database.insert('entries', {
      'id': id,
      'amount': 1000,
      'occurred_at': 1766650000000,
      'created_at': 1766650000000,
      'updated_at': 1766650000000,
      'kind': kind,
      'category_id': categoryId,
    });
  }

  group(DatabaseMigrations, () {
    test('standard schema reports version 1', () {
      expect(DatabaseMigrations.standard.latestVersion, 1);
    });

    test('onCreate creates entries, categories, outbox, and indexes', () async {
      final database = await openStandardDatabase();
      addTearDown(database.close);

      final objects = await database.rawQuery(
        'SELECT type, name FROM sqlite_master '
        'WHERE name NOT LIKE "sqlite_%"',
      );
      final names = objects.map((row) => row['name']).toList();

      expect(
        names,
        containsAll([
          'entries',
          'idx_entries_occurred_at',
          'idx_entries_category_id',
          'expense_categories',
          'idx_expense_categories_name',
          'sync_outbox',
          'idx_sync_outbox_entity',
        ]),
      );

      final entryId = await insertValidEntry(database);
      expect(entryId, 1);

      final entry = (await database.query('entries')).single;
      expect(entry['payment_mode'], 'cash');
      expect(entry['kind'], 'income');
      expect(entry['category_id'], isNull);
      expect(entry['note'], isNull);
      expect(entry.containsKey('deleted_at'), isFalse);
    });

    test('seeds Others with id 1 and no outbox row', () async {
      final database = await openStandardDatabase();
      addTearDown(database.close);

      final categories = await database.query('expense_categories');
      expect(categories, hasLength(1));
      final others = categories.single;
      expect(others[ExpenseCategoryColumns.id], 1);
      expect(others[ExpenseCategoryColumns.name], 'Others');
      expect(others[ExpenseCategoryColumns.createdAt], 0);
      expect(others[ExpenseCategoryColumns.updatedAt], 0);

      expect(await database.query('sync_outbox'), isEmpty);
    });

    test('expense_categories has no is_default or deleted_at column', () async {
      final database = await openStandardDatabase();
      addTearDown(database.close);

      final columns = await database.rawQuery(
        'PRAGMA table_info(expense_categories)',
      );
      final names = columns.map((row) => row['name']).toList();

      expect(names, isNot(contains('is_default')));
      expect(names, isNot(contains('deleted_at')));
      expect(names, containsAll(['id', 'name', 'created_at', 'updated_at']));
    });

    test('entries has no deleted_at column', () async {
      final database = await openStandardDatabase();
      addTearDown(database.close);

      final columns = await database.rawQuery('PRAGMA table_info(entries)');
      final names = columns.map((row) => row['name']).toList();

      expect(names, isNot(contains('deleted_at')));
    });

    test('a new category gets an autoincrement id of at least 2', () async {
      final database = await openStandardDatabase();
      addTearDown(database.close);

      final id = await database.insert('expense_categories', {
        'name': 'Groceries',
        'created_at': 100,
        'updated_at': 100,
      });

      expect(id, greaterThanOrEqualTo(2));
    });

    test('category names are unique case-insensitively', () async {
      final database = await openStandardDatabase();
      addTearDown(database.close);

      Future<int> insertCategory(String name) {
        return database.insert('expense_categories', {
          'name': name,
          'created_at': 100,
          'updated_at': 100,
        });
      }

      await insertCategory('Food');

      await expectLater(
        insertCategory('food'),
        throwsA(isA<DatabaseException>()),
      );
      await expectLater(
        insertCategory('others'),
        throwsA(isA<DatabaseException>()),
      );
    });

    test('deleted category names can be reused', () async {
      final database = await openStandardDatabase();
      addTearDown(database.close);

      final id = await database.insert('expense_categories', {
        'name': 'Food',
        'created_at': 100,
        'updated_at': 100,
      });
      await database.delete(
        'expense_categories',
        where: 'id = ?',
        whereArgs: [id],
      );

      final reusedId = await database.insert('expense_categories', {
        'name': 'Food',
        'created_at': 300,
        'updated_at': 300,
      });

      expect(reusedId, greaterThan(id));
    });

    test('entries CHECK rejects invalid kind values', () async {
      final database = await openStandardDatabase();
      addTearDown(database.close);

      await expectLater(
        insertValidEntry(database, kind: 'refund'),
        throwsA(isA<DatabaseException>()),
      );
    });

    test('entries CHECK requires null category for income', () async {
      final database = await openStandardDatabase();
      addTearDown(database.close);

      await expectLater(
        insertValidEntry(database, categoryId: 1),
        throwsA(isA<DatabaseException>()),
      );
    });

    test('entries CHECK requires category for expense', () async {
      final database = await openStandardDatabase();
      addTearDown(database.close);

      await expectLater(
        insertValidEntry(database, kind: 'expense'),
        throwsA(isA<DatabaseException>()),
      );

      await expectLater(
        insertValidEntry(database, kind: 'expense', categoryId: 1),
        completes,
      );
    });

    test('onUpgrade applies only migrations newer than old version', () async {
      const migrations = DatabaseMigrations([
        Migration(
          version: 1,
          statements: [
            'CREATE TABLE notes (id INTEGER PRIMARY KEY, title TEXT NOT NULL)',
          ],
        ),
        Migration(
          version: 2,
          statements: ['ALTER TABLE notes ADD COLUMN body TEXT'],
        ),
        Migration(
          version: 3,
          statements: ['CREATE TABLE tags (id INTEGER PRIMARY KEY)'],
        ),
      ]);
      final directory = await Directory.systemTemp.createTemp(
        'burrr_migrations_test_',
      );
      addTearDown(() => directory.delete(recursive: true));
      final path = p.join(directory.path, 'test.db');

      final first = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(version: 1, onCreate: migrations.onCreate),
      );
      await first.insert('notes', {'title': 'first'});
      await first.close();

      final latest = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 3,
          onCreate: migrations.onCreate,
          onUpgrade: migrations.onUpgrade,
        ),
      );
      addTearDown(latest.close);

      final columns = await latest.rawQuery('PRAGMA table_info(notes)');
      final columnNames = columns.map((row) => row['name']).toList();
      expect(columnNames, containsAll(['title', 'body']));

      final tables = await latest.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'tags'",
      );
      expect(tables, hasLength(1));

      final notes = await latest.query('notes');
      expect(notes, hasLength(1));
      expect(notes.single['title'], 'first');
    });
  });
}
