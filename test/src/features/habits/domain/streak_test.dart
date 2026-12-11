import 'package:drift_app/src/features/habits/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

import './habit_fixture.dart';

void main() {
  const Day today = Day(2026, 12, 10);
  const Day start = Day(2026, 12, 1);

  group('build habits, everyday schedule', () {
    test('counts a run ending today', () {
      final Habit habit = aHabit(startDay: start);
      final StreakResult result = StreakRules.compute(
        habit: habit,
        logs: logsOf(<Day, DayLog>{
          const Day(2026, 12, 8): ticked,
          const Day(2026, 12, 9): ticked,
          today: ticked,
        }),
        today: today,
      );
      expect(result.current, 3);
      expect(result.best, 3);
      expect(result.isActive, isTrue);
    });

    test('treats an unfinished today as grace, not as a break', () {
      final Habit habit = aHabit(startDay: start);
      final StreakResult result = StreakRules.compute(
        habit: habit,
        logs: logsOf(<Day, DayLog>{
          const Day(2026, 12, 7): ticked,
          const Day(2026, 12, 8): ticked,
          const Day(2026, 12, 9): ticked,
        }),
        today: today,
      );
      // Opening the app in the morning must not read as a broken streak.
      expect(result.current, 3);
    });

    test('breaks when the most recent counted day was missed', () {
      final Habit habit = aHabit(startDay: start);
      final StreakResult result = StreakRules.compute(
        habit: habit,
        logs: logsOf(<Day, DayLog>{const Day(2026, 12, 8): ticked}),
        today: today,
      );
      expect(result.current, 0);
      expect(result.best, 1);
      expect(result.isActive, isFalse);
    });

    test('a single ticked today is a streak of one', () {
      final Habit habit = aHabit(startDay: start);
      final StreakResult result = StreakRules.compute(
        habit: habit,
        logs: logsOf(<Day, DayLog>{today: ticked}),
        today: today,
      );
      expect(result.current, 1);
      expect(result.best, 1);
    });

    test('keeps the best streak higher than the current one', () {
      final Habit habit = aHabit(startDay: start);
      final StreakResult result = StreakRules.compute(
        habit: habit,
        logs: logsOf(<Day, DayLog>{
          const Day(2026, 12, 1): ticked,
          const Day(2026, 12, 2): ticked,
          const Day(2026, 12, 3): ticked,
          const Day(2026, 12, 4): ticked,
          const Day(2026, 12, 5): ticked,
          const Day(2026, 12, 8): ticked,
          const Day(2026, 12, 9): ticked,
          today: ticked,
        }),
        today: today,
      );
      expect(result.current, 3);
      expect(result.best, 5);
    });

    test('a brand new habit with nothing logged has no streak', () {
      final Habit habit = aHabit(startDay: today);
      final StreakResult result = StreakRules.compute(
        habit: habit,
        logs: const <Day, DayLog>{},
        today: today,
      );
      expect(result.current, 0);
      expect(result.best, 0);
    });
  });

  group('fixed weekday schedule', () {
    test('skips off-days instead of treating them as misses', () {
      // Nov 30 2026 is a Monday. Mon/Wed/Fri only.
      final Habit habit = aHabit(
        startDay: const Day(2026, 11, 30),
        schedule: const WeekdaySchedule(<int>{1, 3, 5}),
      );
      final StreakResult result = StreakRules.compute(
        habit: habit,
        logs: logsOf(<Day, DayLog>{
          const Day(2026, 11, 30): ticked,
          const Day(2026, 12, 2): ticked,
          const Day(2026, 12, 4): ticked,
          const Day(2026, 12, 7): ticked,
          const Day(2026, 12, 9): ticked,
        }),
        today: today,
      );
      // Five scheduled hits, and Tuesday/Thursday never broke anything.
      expect(result.current, 5);
      expect(result.best, 5);
    });

    test('a missed scheduled day still breaks the run', () {
      final Habit habit = aHabit(
        startDay: const Day(2026, 11, 30),
        schedule: const WeekdaySchedule(<int>{1, 3, 5}),
      );
      final StreakResult result = StreakRules.compute(
        habit: habit,
        logs: logsOf(<Day, DayLog>{
          const Day(2026, 11, 30): ticked,
          // Wednesday Dec 2 missed.
          const Day(2026, 12, 4): ticked,
          const Day(2026, 12, 7): ticked,
          const Day(2026, 12, 9): ticked,
        }),
        today: today,
      );
      expect(result.current, 3);
      expect(result.best, 3);
    });
  });

  group('quit habits', () {
    test('a clean habit counts every day since it started', () {
      final Habit habit = aHabit(type: HabitType.quit, startDay: start);
      final StreakResult result = StreakRules.compute(
        habit: habit,
        logs: const <Day, DayLog>{},
        today: today,
      );
      expect(result.current, 10);
      expect(result.best, 10);
    });

    test('a slip resets the run but keeps the record', () {
      final Habit habit = aHabit(type: HabitType.quit, startDay: start);
      final StreakResult result = StreakRules.compute(
        habit: habit,
        logs: logsOf(<Day, DayLog>{const Day(2026, 12, 7): slipped}),
        today: today,
      );
      expect(result.current, 3);
      expect(result.best, 6);
    });

    test('a slip today ends the run immediately — no grace for a decision', () {
      final Habit habit = aHabit(type: HabitType.quit, startDay: start);
      final StreakResult result = StreakRules.compute(
        habit: habit,
        logs: logsOf(<Day, DayLog>{today: slipped}),
        today: today,
      );
      expect(result.current, 0);
      expect(result.best, 9);
    });

    test('ignores the schedule entirely', () {
      // A quit habit that is only "scheduled" on Mondays still counts Tuesdays:
      // a slip on a Tuesday is still a slip.
      final Habit habit = aHabit(
        type: HabitType.quit,
        startDay: start,
        schedule: const WeekdaySchedule(<int>{1}),
      );
      final StreakResult result = StreakRules.compute(
        habit: habit,
        logs: logsOf(<Day, DayLog>{const Day(2026, 12, 8): slipped}),
        today: today,
      );
      expect(result.current, 2);
    });
  });

  group('quit and build differ only in the satisfied predicate', () {
    test('a missing log satisfies a quit habit but not a build habit', () {
      final Habit quit = aHabit(type: HabitType.quit);
      final Habit build = aHabit();
      expect(quit.isSatisfiedBy(null), isTrue);
      expect(build.isSatisfiedBy(null), isFalse);
      expect(quit.isSatisfiedBy(slipped), isFalse);
    });
  });

  group('tracking types', () {
    test('a count habit is satisfied only at or above the goal', () {
      final Habit habit = aHabit(
        tracking: TrackingType.count,
        countGoal: 5,
      );
      expect(habit.isSatisfiedBy(const DayLog(count: 4)), isFalse);
      expect(habit.isSatisfiedBy(const DayLog(count: 5)), isTrue);
      expect(habit.isSatisfiedBy(const DayLog(count: 9)), isTrue);
    });

    test('a count habit with no goal is satisfied by any progress', () {
      final Habit habit = aHabit(tracking: TrackingType.count);
      expect(habit.isSatisfiedBy(const DayLog(count: 0)), isFalse);
      expect(habit.isSatisfiedBy(const DayLog(count: 1)), isTrue);
    });

    test('a checklist habit needs every item', () {
      final Habit habit = aHabit(
        tracking: TrackingType.checklist,
        checklistItemIds: const <String>['a', 'b', 'c'],
      );
      expect(
        habit.isSatisfiedBy(
          const DayLog(doneChecklistItemIds: <String>{'a', 'b'}),
        ),
        isFalse,
      );
      expect(
        habit.isSatisfiedBy(
          const DayLog(doneChecklistItemIds: <String>{'a', 'b', 'c'}),
        ),
        isTrue,
      );
    });

    test('a checklist habit with no items is never satisfied', () {
      final Habit habit = aHabit(tracking: TrackingType.checklist);
      expect(
        habit.isSatisfiedBy(
          const DayLog(doneChecklistItemIds: <String>{'a'}),
        ),
        isFalse,
      );
    });

    test('an empty log is reported empty', () {
      expect(const DayLog().isEmpty, isTrue);
      expect(const DayLog(count: 1).isEmpty, isFalse);
      expect(const DayLog(isSlip: true).isEmpty, isFalse);
    });
  });

  group('a log before the start day', () {
    test('re-basing makes earlier records count', () {
      // The bug: a habit created on the 11th ignored a tick on the 10th, so the row said Done and
      // the streak said 0.
      final Habit rebased = aHabit(startDay: const Day(2026, 12, 11))
          .startingFromEarliest(
        <Day, DayLog>{
          const Day(2026, 12, 10): ticked,
          const Day(2026, 12, 11): ticked,
        },
      );
      expect(rebased.startDay, const Day(2026, 12, 10));

      final StreakResult result = StreakRules.compute(
        habit: rebased,
        logs: logsOf(<Day, DayLog>{
          const Day(2026, 12, 10): ticked,
          const Day(2026, 12, 11): ticked,
        }),
        today: const Day(2026, 12, 11),
      );
      expect(result.current, 2);
    });

    test('no earlier log leaves the start day alone', () {
      final Habit habit = aHabit(startDay: const Day(2026, 12, 11));
      expect(
        habit.startingFromEarliest(<Day, DayLog>{
          const Day(2026, 12, 11): ticked,
        }).startDay,
        const Day(2026, 12, 11),
      );
    });
  });

  group('boundaries', () {
    test('a habit that has not started has no streaks', () {
      final Habit habit = aHabit(startDay: const Day(2026, 12, 25));
      final StreakResult result = StreakRules.compute(
        habit: habit,
        logs: const <Day, DayLog>{},
        today: today,
      );
      expect(result, StreakResult.none);
    });

    test('days before the start day never break a streak', () {
      final Habit habit = aHabit(startDay: const Day(2026, 12, 9));
      final StreakResult result = StreakRules.compute(
        habit: habit,
        logs: logsOf(<Day, DayLog>{
          const Day(2026, 12, 9): ticked,
          today: ticked,
        }),
        today: today,
      );
      expect(result.current, 2);
      expect(result.best, 2);
    });
  });
}
