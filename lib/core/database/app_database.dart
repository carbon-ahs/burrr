import 'dart:io';

import 'package:sqflite/sqflite.dart';

import 'database_backup.dart';
import 'database_migrations.dart';

/// Owns the single SQLite database connection and protects user data during
/// schema upgrades.
class AppDatabase {
  AppDatabase({
    required DatabaseFactory databaseFactory,
    required String databasePath,
    required DatabaseBackup backup,
    required DatabaseMigrations migrations,
  }) : _databaseFactory = databaseFactory,
       _databasePath = databasePath,
       _backup = backup,
       _migrations = migrations;

  final DatabaseFactory _databaseFactory;
  final String _databasePath;
  final DatabaseBackup _backup;
  final DatabaseMigrations _migrations;

  Database? _database;

  Future<Database> get database async => _database ??= await _open();

  Future<void> close() async {
    final database = _database;
    _database = null;
    await database?.close();
  }

  Future<Database> _open() async {
    final schemaVersion = _migrations.latestVersion;
    final currentVersion = await _readCurrentVersion();

    File? backupFile;
    if (currentVersion > 0 && currentVersion < schemaVersion) {
      backupFile = await _backup.backupBeforeUpgrade(
        databaseFile: File(_databasePath),
        fromVersion: currentVersion,
      );
    }

    try {
      return await _databaseFactory.openDatabase(
        _databasePath,
        options: OpenDatabaseOptions(
          version: schemaVersion,
          onCreate: _migrations.onCreate,
          onUpgrade: _migrations.onUpgrade,
        ),
      );
    } catch (_) {
      if (backupFile != null) {
        await _backup.restoreBackup(
          backupFile: backupFile,
          databaseFile: File(_databasePath),
        );
      }
      rethrow;
    }
  }

  Future<int> _readCurrentVersion() async {
    final databaseFile = File(_databasePath);
    if (!await databaseFile.exists()) {
      return 0;
    }

    final database = await _databaseFactory.openDatabase(
      _databasePath,
      options: OpenDatabaseOptions(readOnly: true, singleInstance: false),
    );
    try {
      final result = await database.rawQuery('PRAGMA user_version');
      final version = result.first.values.first;
      return version is int ? version : 0;
    } finally {
      await database.close();
    }
  }
}
