import 'dart:math' show max;

import 'package:sqflite/sqflite.dart';

/// One schema version and the SQL statements that move the database to it.
class Migration {
  const Migration({required this.version, required this.statements});

  final int version;
  final List<String> statements;
}

/// Ordered list of schema migrations for the Burrr database.
class DatabaseMigrations {
  const DatabaseMigrations(this.migrations);

  static const DatabaseMigrations standard = DatabaseMigrations(
    _standardMigrations,
  );

  final List<Migration> migrations;

  /// Highest schema version known to this build.
  int get latestVersion => migrations
      .map((migration) => migration.version)
      .reduce(max);

  Future<void> onCreate(Database database, int version) {
    return _run(database, fromVersion: 0, toVersion: version);
  }

  Future<void> onUpgrade(
    Database database,
    int oldVersion,
    int newVersion,
  ) {
    return _run(database, fromVersion: oldVersion, toVersion: newVersion);
  }

  Future<void> _run(
    Database database, {
    required int fromVersion,
    required int toVersion,
  }) async {
    final ordered = [...migrations]
      ..sort((a, b) => a.version.compareTo(b.version));

    for (final migration in ordered) {
      final shouldRun =
          migration.version > fromVersion && migration.version <= toVersion;
      if (!shouldRun) {
        continue;
      }
      for (final statement in migration.statements) {
        await database.execute(statement);
      }
    }
  }
}

const List<Migration> _standardMigrations = [
  Migration(
    version: 1,
    statements: [
      '''
      CREATE TABLE entries (
        id TEXT PRIMARY KEY,
        amount INTEGER NOT NULL,
        occurred_at INTEGER NOT NULL,
        note TEXT,
        payment_mode TEXT NOT NULL DEFAULT 'cash',
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        deleted_at INTEGER
      )
      ''',
      '''
      CREATE INDEX idx_entries_occurred_at ON entries (occurred_at)
      ''',
      '''
      CREATE TABLE sync_outbox (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        entity_type TEXT NOT NULL,
        entity_id TEXT NOT NULL,
        operation TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        attempt_count INTEGER NOT NULL DEFAULT 0,
        last_error TEXT
      )
      ''',
      '''
      CREATE INDEX idx_sync_outbox_entity
        ON sync_outbox (entity_type, entity_id)
      ''',
    ],
  ),
];
