import 'dart:io';

import 'package:burrr/core/database/database_migrations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  group(DatabaseMigrations, () {
    test('standard schema reports version 1', () {
      expect(DatabaseMigrations.standard.latestVersion, 1);
    });

    test('onCreate creates entries and sync_outbox tables', () async {
      final database = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: DatabaseMigrations.standard.latestVersion,
          onCreate: DatabaseMigrations.standard.onCreate,
        ),
      );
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
          'sync_outbox',
          'idx_sync_outbox_entity',
        ]),
      );

      final entryId = await database.insert('entries', {
        'id': 'entry-1',
        'amount': 1000,
        'occurred_at': 1766650000000,
        'created_at': 1766650000000,
        'updated_at': 1766650000000,
      });
      expect(entryId, 1);

      final entry = (await database.query('entries')).single;
      expect(entry['payment_mode'], 'cash');
      expect(entry['note'], isNull);
      expect(entry['deleted_at'], isNull);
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
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: migrations.onCreate,
        ),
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
