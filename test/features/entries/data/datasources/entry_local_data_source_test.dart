import 'dart:io';

import 'package:burrr/core/database/app_database.dart';
import 'package:burrr/core/database/database_backup.dart';
import 'package:burrr/core/database/database_migrations.dart';
import 'package:burrr/core/database/database_tables.dart';
import 'package:burrr/core/error/exceptions.dart' as app;
import 'package:burrr/features/entries/data/datasources/entry_local_data_source.dart';
import 'package:burrr/features/entries/data/models/entry_model.dart';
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

    IncomeEntry buildEntry({
      required String id,
      required int amount,
      required DateTime occurredAt,
      PaymentMode paymentMode = PaymentMode.cash,
      DateTime? deletedAt,
    }) {
      return IncomeEntry(
        id: id,
        amount: amount,
        occurredAt: occurredAt,
        paymentMode: paymentMode,
        createdAt: occurredAt,
        updatedAt: occurredAt,
        deletedAt: deletedAt,
      );
    }

    Future<void> insertEntry(IncomeEntry value) async {
      final database = await appDatabase.database;
      await database.insert(
        DatabaseTables.entries,
        EntryModel.fromEntity(value).toDatabaseMap(),
      );
    }

    test('getEntriesInRange returns active entries inside the range', () async {
      final start = DateTime(2026, 12, 19);
      final end = DateTime(2026, 12, 26);
      await insertEntry(
        buildEntry(
          id: 'before',
          amount: 100,
          occurredAt: DateTime(2026, 12, 18, 23, 59),
        ),
      );
      await insertEntry(
        buildEntry(id: 'first', amount: 200, occurredAt: start),
      );
      await insertEntry(
        buildEntry(
          id: 'second',
          amount: 300,
          occurredAt: DateTime(2026, 12, 22, 12),
        ),
      );
      await insertEntry(
        buildEntry(id: 'boundary', amount: 400, occurredAt: end),
      );
      await insertEntry(
        buildEntry(
          id: 'deleted',
          amount: 500,
          occurredAt: DateTime(2026, 12, 21, 9),
          deletedAt: DateTime(2026, 12, 21, 10),
        ),
      );

      final result = await dataSource.getEntriesInRange(start: start, end: end);

      expect(result.map((item) => item.id), ['first', 'second']);
    });

    test(
      'getRecentEntries returns newest active entries first up to limit',
      () async {
        await insertEntry(
          buildEntry(
            id: 'oldest',
            amount: 100,
            occurredAt: DateTime(2026, 12, 20),
          ),
        );
        await insertEntry(
          buildEntry(
            id: 'middle',
            amount: 200,
            occurredAt: DateTime(2026, 12, 21),
          ),
        );
        await insertEntry(
          buildEntry(
            id: 'newest',
            amount: 300,
            occurredAt: DateTime(2026, 12, 22),
          ),
        );
        await insertEntry(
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
        await insertEntry(
          buildEntry(id: 'entry', amount: 100, occurredAt: occurredAt),
        );

        expect(await dataSource.getRecentEntries(limit: 0), isEmpty);
      },
    );

    test('getAllEntries returns every active entry newest first', () async {
      await insertEntry(
        buildEntry(
          id: 'oldest',
          amount: 100,
          occurredAt: DateTime(2026, 12, 20),
        ),
      );
      await insertEntry(
        buildEntry(
          id: 'newest',
          amount: 300,
          occurredAt: DateTime(2026, 12, 22),
        ),
      );
      await insertEntry(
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
  });
}
