import 'dart:io';

import 'package:burrr/core/database/database_backup.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  group(DatabaseBackup, () {
    late Directory temporaryDirectory;
    late Directory backupDirectory;
    late File databaseFile;
    late DatabaseBackup backup;

    setUp(() async {
      temporaryDirectory = await Directory.systemTemp.createTemp(
        'burrr_backup_test_',
      );
      backupDirectory = Directory(p.join(temporaryDirectory.path, 'backups'));
      databaseFile = File(p.join(temporaryDirectory.path, 'burrr.db'));
      backup = DatabaseBackup(backupDirectory: backupDirectory);
    });

    tearDown(() async {
      if (await temporaryDirectory.exists()) {
        await temporaryDirectory.delete(recursive: true);
      }
    });

    test('backupBeforeUpgrade returns null when database is missing', () async {
      final result = await backup.backupBeforeUpgrade(
        databaseFile: databaseFile,
        fromVersion: 1,
      );

      expect(result, isNull);
      expect(await backupDirectory.exists(), isFalse);
    });

    test(
      'backupBeforeUpgrade copies the database with version and timestamp',
      () async {
        await databaseFile.writeAsString('original-data');

        final result = await backup.backupBeforeUpgrade(
          databaseFile: databaseFile,
          fromVersion: 2,
          timestamp: DateTime(2026, 12, 25, 9, 12, 30, 45),
        );

        expect(result, isNotNull);
        expect(p.basename(result!.path), 'burrr_v2_20261225_091230_045.db');
        expect(result.path, isNot(databaseFile.path));
        expect(await result.readAsString(), 'original-data');
      },
    );

    test('backupBeforeUpgrade keeps only the newest backups', () async {
      await databaseFile.writeAsString('data');
      final timestamps = [
        DateTime(2026, 1, 1, 10),
        DateTime(2026, 1, 2, 10),
        DateTime(2026, 1, 3, 10),
        DateTime(2026, 1, 4, 10),
        DateTime(2026, 1, 5, 10),
      ];

      for (final timestamp in timestamps) {
        await backup.backupBeforeUpgrade(
          databaseFile: databaseFile,
          fromVersion: 1,
          timestamp: timestamp,
        );
      }

      final remaining =
          await backupDirectory
                .list()
                .where((entity) => entity is File)
                .cast<File>()
                .map((file) => p.basename(file.path))
                .toList()
            ..sort();

      expect(remaining, [
        'burrr_v1_20260103_100000_000.db',
        'burrr_v1_20260104_100000_000.db',
        'burrr_v1_20260105_100000_000.db',
      ]);
    });

    test(
      'restoreBackup overwrites the database and removes sidecar files',
      () async {
        await backupDirectory.create(recursive: true);
        final backupFile = File(p.join(backupDirectory.path, 'burrr_v1_x.db'));
        await backupFile.writeAsString('healthy-backup');
        await databaseFile.writeAsString('half-migrated');
        final writeAheadLog = File('${databaseFile.path}-wal');
        final sharedMemory = File('${databaseFile.path}-shm');
        await writeAheadLog.writeAsString('wal');
        await sharedMemory.writeAsString('shm');

        await backup.restoreBackup(
          backupFile: backupFile,
          databaseFile: databaseFile,
        );

        expect(await databaseFile.readAsString(), 'healthy-backup');
        expect(await writeAheadLog.exists(), isFalse);
        expect(await sharedMemory.exists(), isFalse);
      },
    );
  });
}
