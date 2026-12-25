import 'dart:io';

import 'package:burrr/core/database/app_database.dart';
import 'package:burrr/core/database/database_backup.dart';
import 'package:burrr/core/database/database_migrations.dart';
import 'package:burrr/core/database/database_tables.dart';
import 'package:burrr/core/error/exceptions.dart' as app;
import 'package:burrr/features/entries/data/datasources/entry_local_data_source.dart';
import 'package:burrr/features/entries/domain/entities/income_entry.dart';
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
    final entry = IncomeEntry(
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

    test('inserts the entry and appends an outbox upsert', () async {
      await dataSource.insertEntry(entry);

      final database = await appDatabase.database;
      final entries = await database.query(DatabaseTables.entries);
      expect(entries, hasLength(1));
      final row = entries.single;
      expect(row[EntryColumns.id], 'entry-1');
      expect(row[EntryColumns.amount], 1000);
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
  });
}
