import 'package:drift_app/src/features/habits/data/repositories/habit_mappers.dart';
import 'package:drift_app/src/features/habits/domain/domain.dart';
import 'package:drift_app/src/shared/services/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

/// Rebuilds the row the database would have handed back, from the companion we
/// would have written. This is what lets the mapping be tested without a
/// database: every field is carried through the companion and read back out.
HabitRow _rowFrom(HabitsCompanion companion) {
  return HabitRow(
    id: companion.id.value,
    title: companion.title.value,
    description: companion.description.value,
    type: companion.type.value,
    tracking: companion.tracking.value,
    frequency: companion.frequency.value,
    weekdays: companion.weekdays.value,
    monthDays: companion.monthDays.value,
    quotaTarget: companion.quotaTarget.value,
    quotaUnit: companion.quotaUnit.value,
    hue: companion.hue.value,
    iconIndex: companion.iconIndex.value,
    categoryId: companion.categoryId.value,
    reminderMinuteOfDay: companion.reminderMinuteOfDay.value,
    startDay: companion.startDay.value,
    countGoal: companion.countGoal.value,
    countUnit: companion.countUnit.value,
    countStep: companion.countStep.value,
    checklistItemIds: companion.checklistItemIds.value,
    isArchived: companion.isArchived.value,
    showStreaksOnTimeline: companion.showStreaksOnTimeline.value,
    sortIndex: companion.sortIndex.value,
    createdAt: companion.createdAt.value,
  );
}

Habit _habit({
  HabitSchedule schedule = const EverydaySchedule(),
  HabitType type = HabitType.build,
  TrackingType tracking = TrackingType.tick,
  int? countGoal,
  List<String> checklistItemIds = const <String>[],
  String? categoryId,
  bool isArchived = false,
  int? reminderMinuteOfDay,
}) {
  return Habit(
    id: 'h1',
    title: 'Read 20 pages',
    description: 'Before bed',
    type: type,
    tracking: tracking,
    schedule: schedule,
    hue: 224,
    iconIndex: 7,
    categoryId: categoryId,
    reminderMinuteOfDay: reminderMinuteOfDay,
    startDay: const Day(2026, 12, 1),
    countGoal: countGoal,
    countUnit: 'pages',
    countStep: 2,
    checklistItemIds: checklistItemIds,
    isArchived: isArchived,
    showStreaksOnTimeline: false,
  );
}

HabitRow _roundTrip(Habit habit) => _rowFrom(
  habitsCompanionForInsert(
    habit,
    sortIndex: 3,
    now: DateTime(2026, 12, 10, 9, 30),
  ),
);

void main() {
  group('habit round trip', () {
    test('every scalar field survives a write and a read', () {
      final Habit original = _habit();
      final Habit restored = _roundTrip(original).toDomain();

      expect(restored.id, original.id);
      expect(restored.title, original.title);
      expect(restored.description, original.description);
      expect(restored.type, original.type);
      expect(restored.tracking, original.tracking);
      expect(restored.hue, original.hue);
      expect(restored.iconIndex, original.iconIndex);
      expect(restored.startDay, original.startDay);
      expect(restored.countGoal, original.countGoal);
      expect(restored.countUnit, original.countUnit);
      expect(restored.countStep, original.countStep);
      expect(restored.checklistItemIds, original.checklistItemIds);
      expect(restored.isArchived, original.isArchived);
      expect(restored.showStreaksOnTimeline, original.showStreaksOnTimeline);
    });

    test('an everyday schedule round trips', () {
      final Habit restored = _roundTrip(
        _habit(schedule: const EverydaySchedule()),
      ).toDomain();
      expect(restored.schedule, isA<EverydaySchedule>());
    });

    test('a weekday schedule round trips through JSON, sorted', () {
      final Habit restored = _roundTrip(
        _habit(schedule: const WeekdaySchedule(<int>{5, 1, 3})),
      ).toDomain();
      final HabitSchedule schedule = restored.schedule;
      expect(schedule, isA<WeekdaySchedule>());
      expect(
        (schedule as WeekdaySchedule).weekdays,
        <int>{1, 3, 5},
      );
    });

    test('a month-day schedule round trips', () {
      final Habit restored = _roundTrip(
        _habit(schedule: const MonthDaySchedule(<int>{1, 15, 28})),
      ).toDomain();
      expect(
        (restored.schedule as MonthDaySchedule).monthDays,
        <int>{1, 15, 28},
      );
    });

    test('a quota schedule round trips with its unit', () {
      final Habit restored = _roundTrip(
        _habit(
          schedule: const QuotaSchedule(target: 3, unit: PeriodUnit.week),
        ),
      ).toDomain();
      final HabitSchedule schedule = restored.schedule;
      expect(schedule, isA<QuotaSchedule>());
      expect((schedule as QuotaSchedule).target, 3);
      expect(schedule.unit, PeriodUnit.week);
    });

    test('a monthly quota keeps month as its unit', () {
      final Habit restored = _roundTrip(
        _habit(
          schedule: const QuotaSchedule(target: 10, unit: PeriodUnit.month),
        ),
      ).toDomain();
      expect((restored.schedule as QuotaSchedule).unit, PeriodUnit.month);
    });

    test('quit habits and their tracking mode survive', () {
      final Habit restored = _roundTrip(
        _habit(type: HabitType.quit, tracking: TrackingType.tick),
      ).toDomain();
      expect(restored.type, HabitType.quit);
      expect(restored.isQuit, isTrue);
    });

    test('a count habit keeps its goal and unit', () {
      final Habit restored = _roundTrip(
        _habit(tracking: TrackingType.count, countGoal: 20),
      ).toDomain();
      expect(restored.tracking, TrackingType.count);
      expect(restored.countGoal, 20);
      expect(restored.countUnit, 'pages');
    });

    test('a checklist habit keeps ordered item ids', () {
      final Habit restored = _roundTrip(
        _habit(
          tracking: TrackingType.checklist,
          checklistItemIds: const <String>['b', 'a', 'c'],
        ),
      ).toDomain();
      // Order matters: it is the display order of the checklist.
      expect(restored.checklistItemIds, <String>['b', 'a', 'c']);
    });

    test('a reminder time survives a write and a read', () {
      final Habit restored = _roundTrip(
        _habit(reminderMinuteOfDay: 7 * 60 + 30),
      ).toDomain();
      expect(restored.reminderMinuteOfDay, 450);
    });

    test('no reminder stays null', () {
      expect(_roundTrip(_habit()).toDomain().reminderMinuteOfDay, isNull);
    });

    test('a null category stays null', () {
      expect(_roundTrip(_habit()).toDomain().categoryId, isNull);
      expect(
        _roundTrip(_habit(categoryId: 'cat_1')).toDomain().categoryId,
        'cat_1',
      );
    });
  });

  group('insert versus update companions', () {
    test('insert carries order and creation time', () {
      final HabitsCompanion insert = habitsCompanionForInsert(
        _habit(),
        sortIndex: 4,
        now: DateTime(2026, 12, 10),
      );
      expect(insert.sortIndex.value, 4);
      expect(insert.createdAt.value, DateTime(2026, 12, 10));
    });

    test('update never clobbers order or creation time', () {
      final HabitsCompanion update = habitsCompanionForUpdate(_habit());
      // Absent, not null: the column is left out of the statement entirely, so
      // a save cannot silently reorder the list.
      expect(update.sortIndex.present, isFalse);
      expect(update.createdAt.present, isFalse);
      expect(update.id.present, isFalse);
    });

    test('update writes the editable fields', () {
      final HabitsCompanion update = habitsCompanionForUpdate(
        _habit(categoryId: 'cat_9', isArchived: true),
      );
      expect(update.title.value, 'Read 20 pages');
      expect(update.categoryId.value, 'cat_9');
      expect(update.isArchived.value, isTrue);
    });
  });

  group('corrupt rows are loud, not silent', () {
    HabitRow rowWith({String? type, String? tracking, String? frequency}) {
      final HabitsCompanion companion = habitsCompanionForInsert(
        _habit(),
        sortIndex: 0,
        now: DateTime(2026, 12, 10),
      );
      final HabitRow base = _rowFrom(companion);
      return HabitRow(
        id: base.id,
        title: base.title,
        description: base.description,
        type: type ?? base.type,
        tracking: tracking ?? base.tracking,
        frequency: frequency ?? base.frequency,
        weekdays: base.weekdays,
        monthDays: base.monthDays,
        quotaTarget: base.quotaTarget,
        quotaUnit: base.quotaUnit,
        hue: base.hue,
        iconIndex: base.iconIndex,
        categoryId: base.categoryId,
        startDay: base.startDay,
        countGoal: base.countGoal,
        countUnit: base.countUnit,
        countStep: base.countStep,
        checklistItemIds: base.checklistItemIds,
        isArchived: base.isArchived,
        showStreaksOnTimeline: base.showStreaksOnTimeline,
        sortIndex: base.sortIndex,
        createdAt: base.createdAt,
      );
    }

    test('an unknown type throws instead of guessing', () {
      expect(
        () => rowWith(type: 'someday').toDomain(),
        throwsA(isA<CorruptHabitRow>()),
      );
    });

    test('an unknown tracking mode throws', () {
      expect(
        () => rowWith(tracking: 'timer').toDomain(),
        throwsA(isA<CorruptHabitRow>()),
      );
    });

    test('an unknown frequency throws', () {
      expect(
        () => rowWith(frequency: 'fortnightly').toDomain(),
        throwsA(isA<CorruptHabitRow>()),
      );
    });

    test('the error names the habit and the field', () {
      try {
        rowWith(frequency: 'fortnightly').toDomain();
        fail('expected CorruptHabitRow');
      } on CorruptHabitRow catch (error) {
        expect(error.habitId, 'h1');
        expect(error.field, 'frequency');
        expect(error.value, 'fortnightly');
        expect(error.toString(), contains('fortnightly'));
      }
    });
  });

  group('day log mapping', () {
    test('a ticked day round trips', () {
      const DayLog log = DayLog(isCompleted: true);
      final DayLogsCompanion companion = dayLogsCompanion(
        habitId: 'h1',
        day: const Day(2026, 12, 10),
        log: log,
        now: DateTime(2026, 12, 10, 8),
      );
      expect(companion.habitId.value, 'h1');
      expect(companion.day.value, const Day(2026, 12, 10));
      expect(companion.isCompleted.value, isTrue);
      expect(companion.isSlip.value, isFalse);
    });

    test('a slip round trips', () {
      final DayLogsCompanion companion = dayLogsCompanion(
        habitId: 'h1',
        day: const Day(2026, 12, 10),
        log: const DayLog(isSlip: true),
        now: DateTime(2026, 12, 10),
      );
      expect(companion.isSlip.value, isTrue);
    });

    test('count and checklist progress round trip', () {
      final DayLogsCompanion companion = dayLogsCompanion(
        habitId: 'h1',
        day: const Day(2026, 12, 10),
        log: const DayLog(count: 7, doneChecklistItemIds: <String>{'a', 'b'}),
        now: DateTime(2026, 12, 10),
      );
      expect(companion.count.value, 7);
      expect(companion.doneChecklistItemIds.value, <String>{'a', 'b'});
    });

    test('a row maps back to the domain log', () {
      final DayLogRow row = DayLogRow(
        habitId: 'h1',
        day: const Day(2026, 12, 10),
        isCompleted: true,
        count: 3,
        doneChecklistItemIds: const <String>{'x'},
        isSlip: false,
        updatedAt: DateTime(2026, 12, 10),
      );
      final DayLog log = row.toDomain();
      expect(log.isCompleted, isTrue);
      expect(log.count, 3);
      expect(log.doneChecklistItemIds, <String>{'x'});
      expect(log.isSlip, isFalse);
      expect(log.isEmpty, isFalse);
    });

    test('an all-zero row maps to an empty log', () {
      final DayLogRow row = DayLogRow(
        habitId: 'h1',
        day: const Day(2026, 12, 10),
        isCompleted: false,
        count: 0,
        doneChecklistItemIds: const <String>{},
        isSlip: false,
        updatedAt: DateTime(2026, 12, 10),
      );
      expect(row.toDomain().isEmpty, isTrue);
    });
  });
}
