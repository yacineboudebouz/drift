import 'dart:io';

import 'package:drift/drift.dart' show Batch;
import 'package:path_provider/path_provider.dart';

import '../database/app_database.dart';
import 'backup_codec.dart';

/// Reads the whole database out, and puts it back.
///
/// Backups are files in the app's documents directory rather than a cloud account:
/// this app has no accounts, and a backup that requires signing in is a backup that
/// half the users never take.
final class BackupService {
  BackupService(this._db);

  final AppDatabase _db;

  static const String folderName = 'backups';

  /// Everything currently stored.
  Future<BackupSnapshot> snapshot() async {
    final List<HabitRow> habits = await _db.select(_db.habits).get();
    final List<DayLogRow> dayLogs = await _db.select(_db.dayLogs).get();
    final List<NoteRow> notes = await _db.select(_db.notes).get();
    final List<CategoryRow> categories = await _db.select(_db.categories).get();
    final List<SettingRow> settings = await _db.select(_db.settings).get();

    return BackupSnapshot(
      habits: habits,
      dayLogs: dayLogs,
      notes: notes,
      categories: categories,
      settings: settings,
    );
  }

  /// Replaces everything with [snapshot], in one transaction.
  ///
  /// Delete-then-insert rather than merge: a restore is "make this device match the
  /// file", and merging two histories would silently produce a third. Children go
  /// before parents and come back after, so foreign keys hold throughout.
  Future<void> restore(BackupSnapshot snapshot) async {
    await _db.transaction(() async {
      await _db.delete(_db.achievementUnlocks).go();
      await _db.delete(_db.timelineEvents).go();
      await _db.delete(_db.notes).go();
      await _db.delete(_db.dayLogs).go();
      await _db.delete(_db.habits).go();
      await _db.delete(_db.categories).go();
      await _db.delete(_db.settings).go();

      await _db.batch((Batch batch) {
        batch.insertAll(_db.categories, snapshot.categories);
        batch.insertAll(_db.habits, snapshot.habits);
        batch.insertAll(_db.dayLogs, snapshot.dayLogs);
        batch.insertAll(_db.notes, snapshot.notes);
        batch.insertAll(_db.settings, snapshot.settings);
      });
    });
  }

  /// The folder backups live in, created on demand.
  Future<Directory> backupDirectory() async {
    final Directory documents = await getApplicationDocumentsDirectory();
    final Directory folder = Directory(
      '${documents.path}${Platform.pathSeparator}$folderName',
    );
    if (!await folder.exists()) {
      await folder.create(recursive: true);
    }
    return folder;
  }

  /// Writes a snapshot and returns the file.
  Future<File> writeBackup(BackupSnapshot snapshot, {DateTime? now}) async {
    final Directory folder = await backupDirectory();
    final String stamp = _stamp(now ?? DateTime.now());
    final File file = File(
      '${folder.path}${Platform.pathSeparator}drift-$stamp.json',
    );
    await file.writeAsString(BackupCodec.encode(snapshot), flush: true);
    return file;
  }

  /// Existing backups, newest first.
  Future<List<File>> listBackups() async {
    final Directory folder = await backupDirectory();
    final List<FileSystemEntity> entries = await folder.list().toList();
    final List<File> files = entries
        .whereType<File>()
        .where((File file) => file.path.endsWith('.json'))
        .toList();
    files.sort(
      (File a, File b) => b.path.compareTo(a.path),
    );
    return files;
  }

  Future<BackupSnapshot> readBackup(File file) async =>
      BackupCodec.decode(await file.readAsString());

  /// `20261210-2215` — sorts lexicographically in chronological order, which is what
  /// makes "newest first" a filename comparison.
  static String _stamp(DateTime now) {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${now.year}${two(now.month)}${two(now.day)}'
        '-${two(now.hour)}${two(now.minute)}';
  }
}
