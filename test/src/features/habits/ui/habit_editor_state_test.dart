import 'package:drift_app/src/features/habits/domain/domain.dart';
import 'package:drift_app/src/features/habits/ui/state/habit_editor_holder.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift_app/src/features/habits/ui/state/habit_editor_state.dart';
import 'package:drift_app/src/shared/content/app_strings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('validation', () {
    test('a blank form cannot be saved', () {
      const HabitEditorState form = HabitEditorState();
      expect(form.isValid, isFalse);
      expect(form.titleError, AppStrings.validationTitle);
    });

    test('whitespace is not a title', () {
      expect(
        const HabitEditorState(title: '   ').titleError,
        AppStrings.validationTitle,
      );
    });

    test('a title alone is enough for the simplest habit', () {
      const HabitEditorState form = HabitEditorState(title: 'Read');
      expect(form.isValid, isTrue);
    });

    test('an everyday schedule needs no further input', () {
      expect(
        const HabitEditorState(
          title: 'Read',
          schedule: EverydaySchedule(),
        ).scheduleError,
        isNull,
      );
    });

    test('a weekday schedule with no days is invalid', () {
      expect(
        const HabitEditorState(
          title: 'Read',
          schedule: WeekdaySchedule(<int>{}),
        ).scheduleError,
        AppStrings.validationWeekdays,
      );
    });

    test('a month-day schedule with no days is invalid', () {
      expect(
        const HabitEditorState(
          title: 'Read',
          schedule: MonthDaySchedule(<int>{}),
        ).scheduleError,
        AppStrings.validationMonthDays,
      );
    });

    test('a quota with a zero target is invalid', () {
      expect(
        const HabitEditorState(
          title: 'Gym',
          schedule: QuotaSchedule(target: 0, unit: PeriodUnit.week),
        ).scheduleError,
        AppStrings.validationQuota,
      );
    });

    test('a count goal is optional', () {
      const HabitEditorState form = HabitEditorState(
        title: 'Read',
        tracking: TrackingType.count,
      );
      expect(form.countGoalError, isNull);
      expect(form.isValid, isTrue);
    });

    test('a count goal must be a positive whole number', () {
      const HabitEditorState zero = HabitEditorState(
        title: 'Read',
        tracking: TrackingType.count,
        countGoalText: '0',
      );
      const HabitEditorState text = HabitEditorState(
        title: 'Read',
        tracking: TrackingType.count,
        countGoalText: 'lots',
      );
      expect(zero.countGoalError, AppStrings.validationGoal);
      expect(text.countGoalError, AppStrings.validationGoal);
      expect(zero.isValid, isFalse);
    });

    test('a count goal error does not leak into other tracking modes', () {
      const HabitEditorState tick = HabitEditorState(
        title: 'Read',
        countGoalText: 'lots',
      );
      expect(tick.countGoalError, isNull);
    });

    test('a checklist with no items is invalid', () {
      expect(
        const HabitEditorState(
          title: 'Morning',
          tracking: TrackingType.checklist,
        ).checklistError,
        AppStrings.validationChecklist,
      );
    });

    test('a checklist error does not leak into other tracking modes', () {
      expect(
        const HabitEditorState(
          title: 'Read',
          tracking: TrackingType.tick,
        ).checklistError,
        isNull,
      );
    });

    test('showValidation never changes whether a value is valid', () {
      const HabitEditorState hidden = HabitEditorState(title: 'Read');
      const HabitEditorState revealed = HabitEditorState(
        title: 'Read',
        showValidation: true,
      );
      expect(hidden.isValid, revealed.isValid);
    });
  });

  group('copyWith', () {
    test('replaces only the named fields', () {
      const HabitEditorState form = HabitEditorState(
        title: 'Read',
        description: 'Before bed',
        hue: 224,
        countStep: 3,
      );
      final HabitEditorState next = form.copyWith(title: 'Walk');
      expect(next.title, 'Walk');
      expect(next.description, 'Before bed');
      expect(next.hue, 224);
      expect(next.countStep, 3);
    });

    test('can set a field to empty without it being ignored', () {
      const HabitEditorState form = HabitEditorState(title: 'Read');
      expect(form.copyWith(title: '').title, isEmpty);
    });
  });

  group('toHabit', () {
    test('trims text and carries the chosen hue', () {
      final Habit habit = const HabitEditorState(
        title: '  Read  ',
        description: '  Before bed ',
        hue: 142,
      ).toHabit(id: 'h1', startDay: const Day(2026, 12, 10));

      expect(habit.id, 'h1');
      expect(habit.title, 'Read');
      expect(habit.description, 'Before bed');
      expect(habit.hue, 142);
      expect(habit.startDay, const Day(2026, 12, 10));
      expect(habit.isQuit, isFalse);
    });

    test('keeps the schedule exactly as chosen', () {
      final Habit habit = const HabitEditorState(
        title: 'Gym',
        schedule: QuotaSchedule(target: 4, unit: PeriodUnit.month),
      ).toHabit(id: 'h1', startDay: const Day(2026, 12, 10));

      expect(habit.schedule, isA<QuotaSchedule>());
      final QuotaSchedule schedule = habit.schedule as QuotaSchedule;
      expect(schedule.target, 4);
      expect(schedule.unit, PeriodUnit.month);
    });

    test('a quit habit stays a quit habit', () {
      final Habit habit = const HabitEditorState(
        title: 'No sugar',
        type: HabitType.quit,
      ).toHabit(id: 'h1', startDay: const Day(2026, 12, 10));
      expect(habit.type, HabitType.quit);
    });

    test('count fields are cleared when the habit is not counted', () {
      final Habit habit = const HabitEditorState(
        title: 'Read',
        tracking: TrackingType.tick,
        countGoalText: '20',
        countUnit: 'pages',
        checklistItems: <String>['a'],
      ).toHabit(id: 'h1', startDay: const Day(2026, 12, 10));

      // Otherwise a habit switched from Count to Tap would keep a goal the user
      // can no longer see or edit.
      expect(habit.countGoal, isNull);
      expect(habit.countUnit, isEmpty);
      expect(habit.checklistItemIds, isEmpty);
    });

    test('count fields survive for a counted habit', () {
      final Habit habit = const HabitEditorState(
        title: 'Read',
        tracking: TrackingType.count,
        countGoalText: '20',
        countUnit: 'pages',
        countStep: 2,
      ).toHabit(id: 'h1', startDay: const Day(2026, 12, 10));

      expect(habit.countGoal, 20);
      expect(habit.countUnit, 'pages');
      expect(habit.countStep, 2);
      expect(habit.tracking, TrackingType.count);
    });

    test('a checklist keeps its items in order', () {
      final Habit habit = const HabitEditorState(
        title: 'Morning',
        tracking: TrackingType.checklist,
        checklistItems: <String>['water', 'stretch', 'read'],
      ).toHabit(id: 'h1', startDay: const Day(2026, 12, 10));

      expect(habit.checklistItemIds, <String>['water', 'stretch', 'read']);
    });

    test('a step below one is corrected rather than stored', () {
      final Habit habit = const HabitEditorState(
        title: 'Read',
        tracking: TrackingType.count,
        countStep: 0,
      ).toHabit(id: 'h1', startDay: const Day(2026, 12, 10));
      expect(habit.countStep, 1);
    });
  });

  group('editing an existing habit', () {
    final Habit existing = Habit(
      id: 'h_edit',
      title: 'Read 20 pages',
      description: 'Before bed',
      type: HabitType.build,
      tracking: TrackingType.count,
      schedule: const QuotaSchedule(target: 4, unit: PeriodUnit.week),
      hue: 224,
      startDay: const Day(2026, 11, 3),
      countGoal: 20,
      countUnit: 'pages',
      countStep: 2,
      checklistItemIds: const <String>['a'],
    );

    HabitEditorHolder loadInto(ProviderContainer container) {
      final sub = container.listen(habitEditorHolderProvider, (_, _) {});
      addTearDown(sub.close);
      final HabitEditorHolder holder = container.read(
        habitEditorHolderProvider.notifier,
      );
      holder.load(existing);
      return holder;
    }

    test('a fresh form is not editing', () {
      expect(const HabitEditorState().isEditing, isFalse);
      expect(const HabitEditorState().editingHabitId, isNull);
    });

    test('load carries the habit into every field', () {
      final ProviderContainer container = ProviderContainer();
      addTearDown(container.dispose);
      loadInto(container);
      final HabitEditorState state = container.read(habitEditorHolderProvider);

      expect(state.isEditing, isTrue);
      expect(state.editingHabitId, 'h_edit');
      expect(state.editingStartDay, const Day(2026, 11, 3));
      expect(state.title, 'Read 20 pages');
      expect(state.description, 'Before bed');
      expect(state.hue, 224);
      expect(state.tracking, TrackingType.count);
      expect(state.countGoalText, '20');
      expect(state.countUnit, 'pages');
      expect(state.countStep, 2);
      expect((state.schedule as QuotaSchedule).target, 4);
    });

    test('a loaded form is immediately valid', () {
      final ProviderContainer container = ProviderContainer();
      addTearDown(container.dispose);
      loadInto(container);
      expect(container.read(habitEditorHolderProvider).isValid, isTrue);
    });

    test('an edit keeps its identity through a field change', () {
      // The regression this guards: if `copyWith` dropped `editingHabitId`, saving
      // an edit would insert a second habit instead of updating the first, and
      // nothing on screen would look wrong.
      final ProviderContainer container = ProviderContainer();
      addTearDown(container.dispose);
      final HabitEditorHolder holder = loadInto(container);
      holder.setTitle('Read 30 pages');

      final HabitEditorState state = container.read(habitEditorHolderProvider);
      expect(state.title, 'Read 30 pages');
      expect(state.editingHabitId, 'h_edit');
      expect(state.editingStartDay, const Day(2026, 11, 3));
    });

    test('an edit does not move the habit start day', () {
      final ProviderContainer container = ProviderContainer();
      addTearDown(container.dispose);
      loadInto(container);
      final HabitEditorState state = container.read(habitEditorHolderProvider);

      // `toHabit` is given the id and the preserved start day by the save
      // controller; this asserts the values it will be handed.
      final Habit rebuilt = state.toHabit(
        id: state.editingHabitId!,
        startDay: state.editingStartDay!,
      );
      expect(rebuilt.id, 'h_edit');
      expect(rebuilt.startDay, const Day(2026, 11, 3));
    });

    test('switching mode after load clears what that mode cannot hold', () {
      final ProviderContainer container = ProviderContainer();
      addTearDown(container.dispose);
      final HabitEditorHolder holder = loadInto(container);
      holder.setTracking(TrackingType.tick);

      final Habit rebuilt = container
          .read(habitEditorHolderProvider)
          .toHabit(id: 'h_edit', startDay: const Day(2026, 11, 3));
      expect(rebuilt.countGoal, isNull);
      expect(rebuilt.countUnit, isEmpty);
      expect(rebuilt.isQuit, isFalse);
    });
  });
}
