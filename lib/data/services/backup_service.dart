import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import '../database/app_database.dart';

/// A problem with a backup file, with a message that is safe to show.
class BackupException implements Exception {
  const BackupException(this.message);

  final String message;
}

/// Makes backups of all your records, and restores them.
class BackupService {
  BackupService({AppDatabase? database})
      : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;

  /// Copies all your records into a temporary file and returns its path.
  Future<String> createBackupFile() async {
    final db = await _database.database;
    final dir = await getTemporaryDirectory();
    final day = DateTime.now().toIso8601String().substring(0, 10);
    final path = '${dir.path}/chickBook-backup-$day.db';

    final file = File(path);
    if (await file.exists()) await file.delete();

    try {
      // A clean, complete copy made by SQLite itself.
      final safePath = path.replaceAll("'", "''");
      await db.execute("VACUUM INTO '$safePath'");
    } catch (_) {
      // Older phones can't do that, so copy the database file instead.
      if (await file.exists()) await file.delete();
      await File(await _database.filePath).copy(path);
    }
    return path;
  }

  /// Replaces ALL current records with the ones inside [bytes] (a backup file).
  /// Throws a [BackupException] if the file is not a chickBook backup.
  Future<void> restore(List<int> bytes) async {
    final dir = await getTemporaryDirectory();
    final temp = File('${dir.path}/restore-check.db');
    await temp.writeAsBytes(bytes, flush: true);

    await _validate(temp.path);

    final current = await _database.filePath;
    final currentFile = File(current);

    // Keep a safety copy of what is on the phone right now.
    if (await currentFile.exists()) {
      await currentFile.copy('$current.before_restore');
    }

    await _database.close();
    for (final extra in ['-wal', '-shm', '-journal']) {
      final leftover = File('$current$extra');
      if (await leftover.exists()) await leftover.delete();
    }

    await temp.copy(current);
    await temp.delete();
  }

  /// Checks that the file is really a chickBook database we can read.
  Future<void> _validate(String path) async {
    Database? db;
    try {
      db = await openReadOnlyDatabase(path);
      final tables = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'batches'",
      );
      if (tables.isEmpty) {
        throw const BackupException('This file is not a chickBook backup.');
      }
      final version = await db.getVersion();
      if (version < 1) {
        throw const BackupException('This file is not a chickBook backup.');
      }
      if (version > AppDatabase.schemaVersion) {
        throw const BackupException(
          'This backup was made by a newer version of chickBook. '
          'Please update the app first.',
        );
      }
    } on BackupException {
      rethrow;
    } catch (_) {
      throw const BackupException('This file is not a chickBook backup.');
    } finally {
      await db?.close();
    }
  }
}