import 'package:drift/native.dart';
import 'package:drift_app/src/features/habits/data/repositories/category_repository.dart';
import 'package:drift_app/src/features/habits/data/repositories/habit_repository.dart';
import 'package:drift_app/src/features/habits/data/repositories/note_repository.dart';
import 'package:drift_app/src/features/habits/domain/domain.dart';
import 'package:drift_app/src/shared/services/backup/backup_codec.dart';
import 'package:drift_app/src/shared/services/backup/backup_service.dart';
import 'package:drift_app/src/shared/services/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

/// Backup round-trips against real in-memory databases.
void main() {
  const Day today = Day(2026, 12, 10);

  Habit aHabit({String id = 'h1'}) => Habit(
    id: id,
    title: 'Read 20 pages',
    description: 'Before bed',
    type: HabitType.build,
    tracking: TrackingType.count,
    schedule: const QuotaSchedule(target: 4, unit: PeriodUnit.week),
    hue: 224,
    iconIndex: 3,
    categoryId: 'c1',
    reminderMinuteOfDay: 8 * 60,
    startDay: const Day(2026, 12, 1),
    countGoal: 20,
    countUnit: 'pages',
    countStep: 2,
    checklistItemIds: const <String>['a', 'b'],
    isArchived: false,
    showStreaksOnTimeline: false,
  );

  /// Fills a database with one of everything.
  Future<void> populate(AppDatabase db) async {
    await CategoryRepository(db).create(name: 'Health', hue: 142);
    await HabitRepository(db).create(aHabit());
    await DayLogRepository(db).write(
      habitId: 'h1',
      day: today,
      log: const DayLog(count: 12, doneChecklistItemIds: <String>{'a'}),
    );
    await NoteRepository(db).addText(
      habitId: 'h1',
      day: today,
      body: 'good day',
    );
    await SettingsRepositoryProbe.put(db, 'theme_mode', 'light');
  }

  group('codec', () {
    test('a snapshot survives encode and decode unchanged', () async {
      final AppDatabase db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await populate(db);

      final BackupService service = BackupService(db);
      final BackupSnapshot before = await service.snapshot();
      final BackupSnapshot after = BackupCodec.decode(
        BackupCodec.encode(before),
      );

      expect(after.rowCount, before.rowCount);

      final HabitRow habit = after.habits.single;
      expect(habit.title, 'Read 20 pages');
      // The fields the domain model does not carry are the whole reason this codec
      // works on rows.
      expect(habit.sortIndex, before.habits.single.sortIndex);
      expect(habit.createdAt, before.habits.single.createdAt);
      expect(habit.reminderMinuteOfDay, 480);
      expect(habit.countUnit, 'pages');
      expect(habit.checklistItemIds, <String>['a', 'b']);

      final DayLogRow log = after.dayLogs.single;
      expect(log.day, today);
      expect(log.count, 12);
      expect(log.doneChecklistItemIds, <String>{'a'});

      expect(after.notes.single.body, 'good day');
      expect(after.categories.single.name, 'Health');
      expect(
        after.settings.singleWhere((SettingRow r) => r.key == 'theme_mode').value,
        'light',
      );
    });

    test('rejects a file that is not a backup', () {
      expect(
        () => BackupCodec.decode('{"hello":1}'),
        throwsA(isA<CorruptBackup>()),
      );
    });

    test('rejects invalid JSON', () {
      expect(
        () => BackupCodec.decode('not json'),
        throwsA(isA<CorruptBackup>()),
      );
    });

    test('refuses a backup from a newer app version', () {
      expect(
        () => BackupCodec.decode(
          '{"format":"drift-backup","version":99,"habits":[]}',
        ),
        throwsA(
          isA<CorruptBackup>().having(
            (CorruptBackup e) => e.reason,
            'reason',
            contains('newer version'),
          ),
        ),
      );
    });

    test('a backup with no lists at all is empty, not broken', () {
      final BackupSnapshot snapshot = BackupCodec.decode(
        '{"format":"drift-backup","version":1}',
      );
      expect(snapshot.isEmpty, isTrue);
    });

    test('a bad row names the field', () {
      expect(
        () => BackupCodec.decode(
          '{"format":"drift-backup","version":1,'
          '"habits":[{"id":"h1"}]}',
        ),
        throwsA(
          isA<CorruptBackup>().having(
            (CorruptBackup e) => e.reason,
            'reason',
            contains('title'),
          ),
        ),
      );
    });
  });

  group('restore', () {
    test('brings everything back into an empty database', () async {
      final AppDatabase source = AppDatabase(NativeDatabase.memory());
      final AppDatabase target = AppDatabase(NativeDatabase.memory());
      addTearDown(source.close);
      addTearDown(target.close);

      await populate(source);
      final BackupService from = BackupService(source);
      final BackupService into = BackupService(target);

      final BackupSnapshot snapshot = await from.snapshot();
      await into.restore(BackupCodec.decode(BackupCodec.encode(snapshot)));

      final BackupSnapshot restored = await into.snapshot();
      expect(restored.habits.single.title, 'Read 20 pages');
      expect(restored.dayLogs.single.count, 12);
      expect(restored.notes.single.body, 'good day');
      expect(restored.categories.single.name, 'Health');
      expect(
        restored.habits.single.reminderMinuteOfDay,
        480,
      );
    });

    test('a restore replaces rather than merges', () async {
      final AppDatabase db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      await populate(db);
      final BackupService service = BackupService(db);
      final BackupSnapshot snapshot = await service.snapshot();

      // Something is added after the backup was taken.
      await HabitRepository(db).create(aHabit(id: 'h2'));
      expect((await service.snapshot()).habits, hasLength(2));

      await service.restore(snapshot);

      // The habit that was not in the file is gone: restore means "match the file".
      expect((await service.snapshot()).habits, hasLength(1));
      expect((await service.snapshot()).habits.single.id, 'h1');
    });

    test('an empty backup clears everything', () async {
      final AppDatabase db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await populate(db);

      final BackupService service = BackupService(db);
      await service.restore(
        const BackupSnapshot(
          habits: <HabitRow>[],
          dayLogs: <DayLogRow>[],
          notes: <NoteRow>[],
          categories: <CategoryRow>[],
          settings: <SettingRow>[],
        ),
      );

      expect((await service.snapshot()).isEmpty, isTrue);
    });
  });
}

/// Small helper so the test can write a setting without reaching for a repository
/// that lives in another feature.
abstract final class SettingsRepositoryProbe {
  static Future<void> put(AppDatabase db, String key, String value) =>
      db
          .into(db.settings)
          .insertOnConflictUpdate(
            SettingsCompanion.insert(key: key, value: value),
          );
}
