import 'dart:io';

import 'package:get_it/get_it.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart' as sqflite;

import '../database/app_database.dart';
import '../database/database_backup.dart';
import '../database/database_migrations.dart';

final GetIt getIt = GetIt.instance;

/// Registers app-wide dependencies.
///
/// Call once from `main` after `WidgetsFlutterBinding.ensureInitialized()`.
Future<void> configureDependencies() async {
  if (getIt.isRegistered<AppDatabase>()) {
    return;
  }

  final databasesDirectory = await sqflite.getDatabasesPath();

  getIt.registerLazySingleton<AppDatabase>(
    () => AppDatabase(
      databaseFactory: sqflite.databaseFactory,
      databasePath: p.join(databasesDirectory, 'burrr.db'),
      backup: DatabaseBackup(
        backupDirectory: Directory(p.join(databasesDirectory, 'backups')),
      ),
      migrations: DatabaseMigrations.standard,
    ),
  );
}
