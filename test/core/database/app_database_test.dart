import 'dart:io';

import 'package:burrr/core/database/app_database.dart';
import 'package:burrr/core/database/database_backup.dart';
import 'package:burrr/core/database/database_migrations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const DatabaseMigrations _versionOne = DatabaseMigrations([
  Migration(
    version: 1,
    statements: [
      'CREATE TABLE notes (id INTEGER PRIMARY KEY, title TEXT NOT NULL)',
    ],
  ),
]);

const DatabaseMigrations _versionTwo = DatabaseMigrations([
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
]);

const DatabaseMigrations _brokenVersionTwo = DatabaseMigrations([
  Migration(
    version: 1,
    statements: [
      'CREATE TABLE notes (id INTEGER PRIMARY KEY, title TEXT NOT NULL)',
    ],
  ),
  Migration(
    version: 2,
    statements: [
      'ALTER TABLE notes ADD COLUMN body TEXT',
      'THIS IS NOT VALID SQL',
    ],
  ),
]);

void main() {
  setUpAll(sqfliteFfiInit);

  group(AppDatabase, () {
    late Directory temporaryDirectory;
    late String databasePath;
    late Directory backupDirectory;

    setUp(() async {
      temporaryDirectory = await Directory.systemTemp.createTemp(
        'burrr_database_test_',
      );
      databasePath = p.join(temporaryDirectory.path, 'burrr.db');
      backupDirectory = Directory(
        p.join(temporaryDirectory.path, 'backups'),
      );
    });

    tearDown(() async {
      if (await temporaryDirectory.exists()) {
        await temporaryDirectory.delete(recursive: true);
      }
    });

    AppDatabase createApp(DatabaseMigrations migrations) {
      return AppDatabase(
        databaseFactory: databaseFactoryFfi,
        databasePath: databasePath,
        backup: DatabaseBackup(backupDirectory: backupDirectory),
        migrations: migrations,
      );
    }

    test('creates the standard schema on a fresh database', () async {
      final app = createApp(DatabaseMigrations.standard);
      addTearDown(app.close);

      final database = await app.database;
      final version = await database.rawQuery('PRAGMA user_version');
      expect(version.first.values.first, 1);

      final tables = await database.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table'",
      );
      expect(
        tables.map((row) => row['name']),
        containsAll(['entries', 'sync_outbox']),
      );
      expect(await backupDirectory.exists(), isFalse);
    });

    test('backs up before upgrade and keeps existing rows', () async {
      final firstApp = createApp(_versionOne);
      final firstDatabase = await firstApp.database;
      await firstDatabase.insert('notes', {'title': 'keep me'});
      await firstApp.close();

      final secondApp = createApp(_versionTwo);
      addTearDown(secondApp.close);
      final upgradedDatabase = await secondApp.database;

      final backups = await backupDirectory
          .list()
          .where((entity) => entity is File)
          .cast<File>()
          .toList();
      expect(backups, hasLength(1));
      expect(p.basename(backups.single.path), contains('_v1_'));

      final columns = await upgradedDatabase.rawQuery(
        'PRAGMA table_info(notes)',
      );
      expect(columns.map((row) => row['name']), contains('body'));
      final rows = await upgradedDatabase.query('notes');
      expect(rows, hasLength(1));
      expect(rows.single['title'], 'keep me');
    });

    test('restores the backup when an upgrade fails', () async {
      final firstApp = createApp(_versionOne);
      final firstDatabase = await firstApp.database;
      await firstDatabase.insert('notes', {'title': 'keep me'});
      await firstApp.close();

      final failingApp = createApp(_brokenVersionTwo);
      await expectLater(failingApp.database, throwsA(anything));

      final backups = await backupDirectory
          .list()
          .where((entity) => entity is File)
          .cast<File>()
          .toList();
      expect(backups, hasLength(1));

      final restored = await databaseFactoryFfi.openDatabase(
        databasePath,
        options: OpenDatabaseOptions(readOnly: true, singleInstance: false),
      );
      addTearDown(restored.close);

      final version = await restored.rawQuery('PRAGMA user_version');
      expect(version.first.values.first, 1);
      final columns = await restored.rawQuery('PRAGMA table_info(notes)');
      expect(columns.map((row) => row['name']), isNot(contains('body')));
      final rows = await restored.query('notes');
      expect(rows, hasLength(1));
      expect(rows.single['title'], 'keep me');
    });
  });
}
