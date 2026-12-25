import 'dart:io';

import 'package:path/path.dart' as p;

/// Copies the SQLite database file before a schema upgrade and restores it if
/// the upgrade fails.
class DatabaseBackup {
  const DatabaseBackup({required this.backupDirectory, this.maxBackups = 3})
    : assert(maxBackups > 0, 'maxBackups must be positive');

  final Directory backupDirectory;
  final int maxBackups;

  /// Copies [databaseFile] into [backupDirectory] and returns the backup file.
  ///
  /// Returns `null` when [databaseFile] does not exist yet (fresh install).
  Future<File?> backupBeforeUpgrade({
    required File databaseFile,
    required int fromVersion,
    DateTime? timestamp,
  }) async {
    if (!await databaseFile.exists()) {
      return null;
    }

    await backupDirectory.create(recursive: true);
    final moment = timestamp ?? DateTime.now();
    final baseName = p.basenameWithoutExtension(databaseFile.path);
    final fileName =
        '${baseName}_v${fromVersion}_${_formatTimestamp(moment)}.db';
    final backupFile = File(p.join(backupDirectory.path, fileName));
    await databaseFile.copy(backupFile.path);
    await _pruneOldBackups();
    return backupFile;
  }

  /// Replaces [databaseFile] with [backupFile] and removes SQLite sidecar
  /// files that may belong to the failed upgrade.
  Future<void> restoreBackup({
    required File backupFile,
    required File databaseFile,
  }) async {
    await databaseFile.parent.create(recursive: true);
    await _deleteIfExists(databaseFile);
    for (final suffix in const ['-wal', '-shm', '-journal']) {
      await _deleteIfExists(File('${databaseFile.path}$suffix'));
    }
    await backupFile.copy(databaseFile.path);
  }

  Future<void> _pruneOldBackups() async {
    if (!await backupDirectory.exists()) {
      return;
    }

    final entities = await backupDirectory.list().toList();
    final backups =
        entities
            .whereType<File>()
            .where((file) => p.extension(file.path) == '.db')
            .toList()
          // File names contain a sortable timestamp, so the newest sort first.
          ..sort((a, b) => p.basename(b.path).compareTo(p.basename(a.path)));

    for (final file in backups.skip(maxBackups)) {
      await file.delete();
    }
  }

  Future<void> _deleteIfExists(File file) async {
    if (await file.exists()) {
      await file.delete();
    }
  }

  String _formatTimestamp(DateTime moment) {
    final year = moment.year.toString().padLeft(4, '0');
    final month = moment.month.toString().padLeft(2, '0');
    final day = moment.day.toString().padLeft(2, '0');
    final hour = moment.hour.toString().padLeft(2, '0');
    final minute = moment.minute.toString().padLeft(2, '0');
    final second = moment.second.toString().padLeft(2, '0');
    final millisecond = moment.millisecond.toString().padLeft(3, '0');
    return '$year$month$day'
        '_$hour$minute$second'
        '_$millisecond';
  }
}
