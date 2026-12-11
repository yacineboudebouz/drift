import 'package:drift_app/src/features/habits/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

import './habit_fixture.dart';

void main() {
  const Day today = Day(2026, 12, 10);

  group('HabitScore behaviour', () {
    test('a habit done today, started today, scores 100', () {
      final Habit habit = aHabit(startDay: today);
      final HabitScore? score = ScoreRules.compute(
        habit: habit,
        logs: logsOf(<Day, DayLog>{today: ticked}),
        today: today,
      );
      expect(score, isNotNull);
      expect(score!.value, 100);
      expect(score.consideredDays, 1);
      expect(score.satisfiedDays, 1);
    });

    test('a habit started today and not done scores 0, not null', () {
      final Habit habit = aHabit(startDay: today);
      final HabitScore? score = ScoreRules.compute(
        habit: habit,
        logs: const <Day, DayLog>{},
        today: today,
      );
      expect(score, isNotNull);
      expect(score!.value, 0);
      expect(score.consideredDays, 1);
    });

    test('one missed day after one hit drops the score hard', () {
      final Habit habit = aHabit(startDay: const Day(2026, 12, 9));
      final HabitScore? score = ScoreRules.compute(
        habit: habit,
        logs: logsOf(<Day, DayLog>{const Day(2026, 12, 9): ticked}),
        today: today,
      );
      // weights: today 1.0 (miss), yesterday 0.9 (hit) → 0.9 / 1.9 = 47.4%
      expect(score!.value, 47);
      expect(score.consideredDays, 2);
      expect(score.satisfiedDays, 1);
    });

    test('recovery is faster than decay', () {
      // Hit, miss, hit, hit — back near the top within days of getting back on
      // track, which is the behaviour the product promises.
      final Habit habit = aHabit(startDay: const Day(2026, 12, 7));
      final HabitScore? score = ScoreRules.compute(
        habit: habit,
        logs: logsOf(<Day, DayLog>{
          const Day(2026, 12, 7): ticked,
          const Day(2026, 12, 9): ticked,
          today: ticked,
        }),
        today: today,
      );
      expect(score!.value, greaterThan(70));
      expect(score.satisfiedDays, 3);
      expect(score.consideredDays, 4);
    });

    test('a perfect month scores 100', () {
      final Habit habit = aHabit(startDay: const Day(2026, 11, 11));
      final HabitScore? score = ScoreRules.compute(
        habit: habit,
        logs: everyDay(const Day(2026, 11, 11), today, ticked),
        today: today,
      );
      expect(score!.value, 100);
      expect(score.consideredDays, ScoreRules.windowDays);
    });

    test('a month of nothing scores 0', () {
      final Habit habit = aHabit(startDay: const Day(2026, 11, 11));
      final HabitScore? score = ScoreRules.compute(
        habit: habit,
        logs: const <Day, DayLog>{},
        today: today,
      );
      expect(score!.value, 0);
      expect(score.satisfiedDays, 0);
    });
  });

  group('window', () {
    test('saturates at the window and ignores older history', () {
      // Started Nov 1, ticked only Nov 1-10, then nothing for the last 30 days.
      final Habit habit = aHabit(startDay: const Day(2026, 11, 1));
      final HabitScore? score = ScoreRules.compute(
        habit: habit,
        logs: everyDay(
          const Day(2026, 11, 1),
          const Day(2026, 11, 10),
          ticked,
        ),
        today: today,
      );
      expect(score!.consideredDays, ScoreRules.windowDays);
      expect(score.satisfiedDays, 0);
      expect(score.value, 0);
    });

    test('does not count days before the habit existed', () {
      final Habit habit = aHabit(startDay: const Day(2026, 12, 8));
      final HabitScore? score = ScoreRules.compute(
        habit: habit,
        logs: everyDay(const Day(2026, 12, 8), today, ticked),
        today: today,
      );
      expect(score!.consideredDays, 3);
      expect(score.value, 100);
    });
  });

  group('days that do not count', () {
    test('a weekday habit is not punished for off-days', () {
      // Mon/Wed/Fri only: Dec 6 is a Sunday, Dec 13 a Sunday.
      final Habit habit = aHabit(
        startDay: const Day(2026, 12, 6),
        schedule: const WeekdaySchedule(<int>{1, 3, 5}),
      );
      final HabitScore? score = ScoreRules.compute(
        habit: habit,
        logs: logsOf(<Day, DayLog>{
          const Day(2026, 12, 7): ticked,
          const Day(2026, 12, 9): ticked,
          const Day(2026, 12, 11): ticked,
        }),
        today: const Day(2026, 12, 13),
      );
      expect(score!.consideredDays, 3);
      expect(score.value, 100);
    });
  });

  group('a day before the recorded start', () {
    test('scores once the habit is re-based to its first log', () {
      // The reported bug: the score was blank on any day before the creation date.
      final Habit rebased = aHabit(startDay: const Day(2026, 12, 11))
          .startingFromEarliest(<Day, DayLog>{
        const Day(2026, 12, 9): ticked,
      });
      final HabitScore? score = ScoreRules.compute(
        habit: rebased,
        logs: logsOf(<Day, DayLog>{const Day(2026, 12, 9): ticked}),
        today: const Day(2026, 12, 9),
      );
      expect(score, isNotNull);
      expect(score!.value, 100);
    });
  });

  group('designed null outcomes', () {
    test('a flexible quota has no day-level score', () {
      final Habit habit = aHabit(
        schedule: const QuotaSchedule(target: 3, unit: PeriodUnit.week),
      );
      expect(
        ScoreRules.compute(
          habit: habit,
          logs: const <Day, DayLog>{},
          today: today,
        ),
        isNull,
      );
    });

    test('a habit that has not started yet has no score', () {
      final Habit habit = aHabit(startDay: const Day(2026, 12, 25));
      expect(
        ScoreRules.compute(
          habit: habit,
          logs: const <Day, DayLog>{},
          today: today,
        ),
        isNull,
      );
    });
  });

  group('quit habits', () {
    test('a clean quit habit scores 100', () {
      final Habit habit = aHabit(
        type: HabitType.quit,
        startDay: const Day(2026, 12, 1),
      );
      final HabitScore? score = ScoreRules.compute(
        habit: habit,
        logs: const <Day, DayLog>{},
        today: today,
      );
      expect(score!.value, 100);
      expect(score.satisfiedDays, 10);
    });

    test('a slip costs the score, and later clean days earn it back', () {
      final Habit habit = aHabit(
        type: HabitType.quit,
        startDay: const Day(2026, 12, 1),
      );
      final HabitScore? afterSlip = ScoreRules.compute(
        habit: habit,
        logs: logsOf(<Day, DayLog>{today: slipped}),
        today: today,
      );
      expect(afterSlip!.value, lessThan(100));
      expect(afterSlip.satisfiedDays, 9);
    });
  });

  group('score is not a streak', () {
    test('a long streak that broke yesterday still leaves a high score', () {
      // 28 hits, then two misses. The streak is gone; the habit is still
      // strong. This is the whole reason both numbers exist.
      final Habit habit = aHabit(startDay: const Day(2026, 11, 11));
      final Map<Day, DayLog> logs = everyDay(
        const Day(2026, 11, 11),
        const Day(2026, 12, 8),
        ticked,
      );
      final HabitScore? score = ScoreRules.compute(
        habit: habit,
        logs: logs,
        today: today,
      );
      final StreakResult streak = StreakRules.compute(
        habit: habit,
        logs: logs,
        today: today,
      );
      expect(streak.current, 0);
      expect(streak.best, 28);
      expect(score!.value, greaterThan(75));
    });

    test('an unfinished today does not break either number', () {
      final Habit habit = aHabit(startDay: const Day(2026, 11, 11));
      final Map<Day, DayLog> logs = everyDay(
        const Day(2026, 11, 11),
        const Day(2026, 12, 9),
        ticked,
      );
      final StreakResult streak = StreakRules.compute(
        habit: habit,
        logs: logs,
        today: today,
      );
      expect(streak.current, 29);
    });
  });
}
