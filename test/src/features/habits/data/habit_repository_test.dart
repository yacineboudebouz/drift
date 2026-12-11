import 'package:drift/native.dart';
import 'package:drift_app/src/features/habits/data/repositories/habit_repository.dart';
import 'package:drift_app/src/features/habits/domain/domain.dart';
import 'package:drift_app/src/shared/services/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

/// The repository against a real SQLite database, in memory.
///
/// This is the layer the UI trusts and the one thing that could never be verified
/// from code alone: whether a write actually makes a `watch()` stream emit. Two
/// bugs have already come from guessing about that.
Habit aHabit({
  String id = 'h1',
  String title = 'Read',
  int? reminderMinuteOfDay,
}) => Habit(
  id: id,
  title: title,
  type: HabitType.build,
  tracking: TrackingType.tick,
  schedule: const EverydaySchedule(),
  hue: 224,
  reminderMinuteOfDay: reminderMinuteOfDay,
  startDay: const Day(2026, 12, 1),
);

void main() {
  late AppDatabase db;
  late HabitRepository habits;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    habits = HabitRepository(db);
  });

  tearDown(() => db.close());

  /// Lets the stream's initial event and any follow-up land.
  Future<void> settle() => Future<void>.delayed(
    const Duration(milliseconds: 30),
  );

  group('watchActive reflects writes', () {
    test('an insert appears without re-subscribing', () async {
      final List<List<Habit>> emitted = <List<Habit>>[];
      final subscription = habits.watchActive().listen(emitted.add);
      addTearDown(subscription.cancel);

      await settle();
      expect(emitted.last, isEmpty);

      await habits.create(aHabit());
      await settle();

      expect(emitted.last.map((Habit h) => h.id), <String>['h1']);
    });

    test('archiving removes the habit from the active list', () async {
      await habits.create(aHabit());

      final List<List<Habit>> emitted = <List<Habit>>[];
      final subscription = habits.watchActive().listen(emitted.add);
      addTearDown(subscription.cancel);

      await settle();
      expect(emitted.last, hasLength(1));

      await habits.setArchived('h1', archived: true);
      await settle();

      // This is the assertion the reported bug needed: the running stream must
      // notice, not just a fresh one-shot read.
      expect(
        emitted.last,
        isEmpty,
        reason: 'watchActive did not re-emit after isArchived changed',
      );
    });

    test('unarchiving puts it back', () async {
      await habits.create(aHabit());
      await habits.setArchived('h1', archived: true);

      final List<List<Habit>> emitted = <List<Habit>>[];
      final subscription = habits.watchActive().listen(emitted.add);
      addTearDown(subscription.cancel);

      await settle();
      expect(emitted.last, isEmpty);

      await habits.setArchived('h1', archived: false);
      await settle();

      expect(emitted.last, hasLength(1));
    });

    test('watchArchived sees the same change from the other side', () async {
      await habits.create(aHabit());

      final List<List<Habit>> emitted = <List<Habit>>[];
      final subscription = habits.watchArchived().listen(emitted.add);
      addTearDown(subscription.cancel);

      await settle();
      expect(emitted.last, isEmpty);

      await habits.setArchived('h1', archived: true);
      await settle();

      expect(emitted.last, hasLength(1));
    });

    test('a delete removes the habit', () async {
      await habits.create(aHabit());

      final List<List<Habit>> emitted = <List<Habit>>[];
      final subscription = habits.watchActive().listen(emitted.add);
      addTearDown(subscription.cancel);

      await settle();
      await habits.delete('h1');
      await settle();

      expect(emitted.last, isEmpty);
    });

    test('an edit is reflected', () async {
      await habits.create(aHabit());

      final List<List<Habit>> emitted = <List<Habit>>[];
      final subscription = habits.watchActive().listen(emitted.add);
      addTearDown(subscription.cancel);

      await settle();
      await habits.update(aHabit(title: 'Read 30 pages'));
      await settle();

      expect(emitted.last.single.title, 'Read 30 pages');
    });
  });

  group('setArchived', () {
    test('persists the flag', () async {
      await habits.create(aHabit());
      await habits.setArchived('h1', archived: true);

      expect(await habits.findById('h1'), isNotNull);
      expect((await habits.findById('h1'))!.isArchived, isTrue);
    });

    test('does not disturb the display order of the others', () async {
      await habits.create(aHabit(id: 'a', title: 'A'));
      await habits.create(aHabit(id: 'b', title: 'B'));
      await habits.setArchived('a', archived: true);

      final List<Habit> active = await habits.watchActive().first;
      expect(active.map((Habit h) => h.id), <String>['b']);
    });
  });

  group('reminders', () {
    test('a reminder time is persisted and read back', () async {
      await habits.create(aHabit(reminderMinuteOfDay: 8 * 60));
      expect((await habits.findById('h1'))!.reminderMinuteOfDay, 480);
    });

    test('updating a habit changes its reminder', () async {
      await habits.create(aHabit(reminderMinuteOfDay: 8 * 60));
      await habits.update(aHabit(reminderMinuteOfDay: 21 * 60 + 15));
      expect((await habits.findById('h1'))!.reminderMinuteOfDay, 1275);
    });

    test('clearing a reminder stores null', () async {
      await habits.create(aHabit(reminderMinuteOfDay: 8 * 60));
      await habits.update(aHabit());
      expect((await habits.findById('h1'))!.reminderMinuteOfDay, isNull);
    });
  });

  group('reorder', () {
    test('applies the given order', () async {
      await habits.create(aHabit(id: 'a'));
      await habits.create(aHabit(id: 'b'));
      await habits.create(aHabit(id: 'c'));

      await habits.reorder(<String>['c', 'a', 'b']);

      final List<Habit> active = await habits.watchActive().first;
      expect(active.map((Habit h) => h.id), <String>['c', 'a', 'b']);
    });

    test('a later create still lands last', () async {
      await habits.create(aHabit(id: 'a'));
      await habits.create(aHabit(id: 'b'));
      await habits.reorder(<String>['b', 'a']);
      await habits.create(aHabit(id: 'c'));

      final List<Habit> active = await habits.watchActive().first;
      expect(active.map((Habit h) => h.id), <String>['b', 'a', 'c']);
    });

    test('archiving does not disturb the remaining order', () async {
      await habits.create(aHabit(id: 'a'));
      await habits.create(aHabit(id: 'b'));
      await habits.create(aHabit(id: 'c'));
      await habits.reorder(<String>['c', 'b', 'a']);
      await habits.setArchived('b', archived: true);

      final List<Habit> active = await habits.watchActive().first;
      expect(active.map((Habit h) => h.id), <String>['c', 'a']);
    });
  });

  group('create', () {
    test('puts a new habit last', () async {
      await habits.create(aHabit(id: 'a'));
      await habits.create(aHabit(id: 'b'));

      final List<Habit> active = await habits.watchActive().first;
      expect(active.map((Habit h) => h.id), <String>['a', 'b']);
    });

    test('rejects a duplicate id rather than overwriting', () async {
      await habits.create(aHabit());
      expect(
        () => habits.create(aHabit(title: 'Different')),
        throwsA(anything),
      );
    });
  });
}
