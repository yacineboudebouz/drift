import 'package:drift/native.dart';
import 'package:drift_app/src/features/habits/data/repositories/category_repository.dart';
import 'package:drift_app/src/features/habits/data/repositories/habit_repository.dart';
import 'package:drift_app/src/features/habits/domain/domain.dart';
import 'package:drift_app/src/shared/services/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

/// Categories against a real in-memory database.
void main() {
  late AppDatabase db;
  late CategoryRepository categories;
  late HabitRepository habits;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    categories = CategoryRepository(db);
    habits = HabitRepository(db);
  });

  tearDown(() => db.close());

  Habit aHabit({String id = 'h1', String? categoryId}) => Habit(
    id: id,
    title: 'Read',
    type: HabitType.build,
    tracking: TrackingType.tick,
    schedule: const EverydaySchedule(),
    hue: 224,
    categoryId: categoryId,
    startDay: const Day(2026, 12, 1),
  );

  group('create', () {
    test('trims the name and returns an id', () async {
      final String? id = await categories.create(name: '  Health ', hue: 142);
      expect(id, isNotNull);

      final List<Category> stored = await categories.watchAll().first;
      expect(stored.single.name, 'Health');
      expect(stored.single.hue, 142);
    });

    test('refuses a blank name', () async {
      expect(await categories.create(name: '   ', hue: 142), isNull);
      expect(await categories.watchAll().first, isEmpty);
    });

    test('refuses a duplicate, ignoring case', () async {
      await categories.create(name: 'Health', hue: 142);
      expect(await categories.create(name: 'health', hue: 12), isNull);
      expect(await categories.watchAll().first, hasLength(1));
    });

    test('orders by insertion', () async {
      await categories.create(name: 'Health', hue: 142);
      await categories.create(name: 'Work', hue: 224);
      final List<Category> stored = await categories.watchAll().first;
      expect(stored.map((Category c) => c.name), <String>['Health', 'Work']);
    });
  });

  group('rename', () {
    test('changes the name', () async {
      final String id = (await categories.create(name: 'Health', hue: 142))!;
      await categories.rename(id, 'Body');
      expect((await categories.watchAll().first).single.name, 'Body');
    });

    test('a blank rename is ignored rather than applied', () async {
      final String id = (await categories.create(name: 'Health', hue: 142))!;
      await categories.rename(id, '  ');
      expect((await categories.watchAll().first).single.name, 'Health');
    });
  });

  group('delete', () {
    test('un-files the habits that were in it', () async {
      final String id = (await categories.create(name: 'Health', hue: 142))!;
      await habits.create(aHabit(categoryId: id));
      expect((await habits.findById('h1'))!.categoryId, id);

      await categories.delete(id);

      expect(await categories.watchAll().first, isEmpty);
      // The habit survives, unfiled. This is the whole reason delete is a
      // transaction: a habit pointing at a category that no longer exists would be
      // unfixable from the UI.
      final Habit? habit = await habits.findById('h1');
      expect(habit, isNotNull);
      expect(habit!.categoryId, isNull);
    });

    test('leaves other habits alone', () async {
      final String health = (await categories.create(name: 'Health', hue: 142))!;
      final String work = (await categories.create(name: 'Work', hue: 224))!;
      await habits.create(aHabit(id: 'a', categoryId: health));
      await habits.create(aHabit(id: 'b', categoryId: work));

      await categories.delete(health);

      expect((await habits.findById('b'))!.categoryId, work);
      expect((await habits.findById('a'))!.categoryId, isNull);
    });
  });

  group('assignToHabit', () {
    test('files and unfiles', () async {
      final String id = (await categories.create(name: 'Health', hue: 142))!;
      await habits.create(aHabit());

      await categories.assignToHabit(habitId: 'h1', categoryId: id);
      expect((await habits.findById('h1'))!.categoryId, id);

      await categories.assignToHabit(habitId: 'h1', categoryId: null);
      expect((await habits.findById('h1'))!.categoryId, isNull);
    });

    test('the category stream notices a change', () async {
      final List<List<Category>> emitted = <List<Category>>[];
      final subscription = categories.watchAll().listen(emitted.add);
      addTearDown(subscription.cancel);

      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(emitted.last, isEmpty);

      await categories.create(name: 'Health', hue: 142);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(emitted.last, hasLength(1));
    });
  });
}
