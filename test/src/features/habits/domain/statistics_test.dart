import 'package:drift_app/src/features/habits/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

import './habit_fixture.dart';

void main() {
  const Day today = Day(2026, 12, 10);

  HabitStatistics build({
    Habit? habit,
    required Map<Day, DayLog> history,
    Day? at,
  }) => StatisticsRules.build(
    habit: habit ?? aHabit(startDay: const Day(2026, 12, 1)),
    history: history,
    today: at ?? today,
  );

  group('totals', () {
    test('counts only the days the habit asked for', () {
      // Every day, three of ten done.
      final HabitStatistics stats = build(
        history: logsOf(<Day, DayLog>{
          const Day(2026, 12, 1): ticked,
          const Day(2026, 12, 2): ticked,
          const Day(2026, 12, 3): ticked,
        }),
      );
      expect(stats.requiredDays, 10);
      expect(stats.completedDays, 3);
      expect(stats.completionRate, closeTo(0.3, 0.001));
    });

    test('a weekday habit is not punished for off-days', () {
      // Mondays only: Dec 1 2026 is a Tuesday, so the Mondays are 7 and (not yet)
      // the 14th. Start on the 7th and tick it.
      final HabitStatistics stats = build(
        habit: aHabit(
          startDay: const Day(2026, 12, 7),
          schedule: const WeekdaySchedule(<int>{1}),
        ),
        history: logsOf(<Day, DayLog>{const Day(2026, 12, 7): ticked}),
      );
      expect(stats.requiredDays, 1);
      expect(stats.completedDays, 1);
      expect(stats.completionRate, 1);
    });

    test('no history is empty rather than zero percent', () {
      final HabitStatistics stats = build(
        habit: aHabit(startDay: const Day(2027, 1, 1)),
        history: const <Day, DayLog>{},
      );
      expect(stats.isEmpty, isTrue);
      expect(stats.completionRate, isNull);
    });
  });

  group('best weekday', () {
    test('picks the weekday with the highest rate', () {
      // Four Mondays, all kept, nothing else kept. Mondays therefore have the only
      // weekday with enough samples *and* the best rate.
      final HabitStatistics stats = build(
        habit: aHabit(startDay: const Day(2026, 11, 16)),
        history: logsOf(<Day, DayLog>{
          const Day(2026, 11, 16): ticked,
          const Day(2026, 11, 23): ticked,
          const Day(2026, 11, 30): ticked,
          const Day(2026, 12, 7): ticked,
        }),
      );
      expect(stats.bestWeekday, DateTime.monday);
      expect(stats.bestWeekdayRate, 1);
    });

    test('is null when no weekday has enough samples', () {
      // Two days of data cannot describe a weekday.
      final HabitStatistics stats = build(
        habit: aHabit(startDay: const Day(2026, 12, 9)),
        history: logsOf(<Day, DayLog>{
          const Day(2026, 12, 9): ticked,
          today: ticked,
        }),
      );
      expect(stats.bestWeekday, isNull);
    });
  });

  group('months', () {
    test('are oldest first and grouped correctly', () {
      final HabitStatistics stats = build(
        habit: aHabit(startDay: const Day(2026, 11, 1)),
        history: everyDay(const Day(2026, 11, 1), today, ticked),
      );
      expect(stats.months.first.month, 11);
      expect(stats.months.last.month, 12);
      expect(stats.months.first.required, 30);
      expect(stats.months.first.completed, 30);
    });

    test('a month with nothing required has no rate', () {
      final HabitStatistics stats = build(
        habit: aHabit(
          startDay: const Day(2026, 12, 8),
          schedule: const MonthDaySchedule(<int>{1}),
        ),
        history: logsOf(<Day, DayLog>{const Day(2026, 12, 1): ticked}),
      );
      // December's only required day is the 1st, which is before the start day.
      expect(stats.requiredDays, 0);
    });

    test('older months are trimmed', () {
      final HabitStatistics stats = StatisticsRules.build(
        habit: aHabit(startDay: const Day(2025, 1, 1)),
        history: const <Day, DayLog>{},
        today: const Day(2026, 12, 10),
        monthsBack: 3,
      );
      expect(stats.months.length, lessThanOrEqualTo(3));
    });
  });

  group('quit habits', () {
    test('slips are counted and days are otherwise complete', () {
      final HabitStatistics stats = build(
        habit: aHabit(type: HabitType.quit, startDay: const Day(2026, 12, 1)),
        history: logsOf(<Day, DayLog>{
          const Day(2026, 12, 3): slipped,
          const Day(2026, 12, 6): slipped,
        }),
      );
      expect(stats.slipDays, 2);
      expect(stats.requiredDays, 10);
      expect(stats.completedDays, 8);
    });

    test('a build habit never reports slips', () {
      final HabitStatistics stats = build(
        history: logsOf(<Day, DayLog>{const Day(2026, 12, 3): slipped}),
      );
      expect(stats.slipDays, 0);
    });
  });

  group('weekday rates', () {
    test('give all seven weekdays, not just the winner', () {
      final HabitStatistics stats = build(
        habit: aHabit(startDay: const Day(2026, 11, 16)),
        history: everyDay(const Day(2026, 11, 16), today, ticked),
      );
      expect(stats.weekdayRates, hasLength(7));
      expect(stats.weekdayRates.every((double? rate) => rate == 1), isTrue);
    });

    test('a weekday with too few samples is null, not zero', () {
      final HabitStatistics stats = build(
        habit: aHabit(startDay: const Day(2026, 12, 9)),
        history: const <Day, DayLog>{},
      );
      expect(stats.weekdayRates.whereType<double>(), isEmpty);
    });
  });

  group('score trend', () {
    test('has one point per recent day that can be scored', () {
      final HabitStatistics stats = build(
        habit: aHabit(startDay: const Day(2026, 11, 1)),
        history: everyDay(const Day(2026, 11, 1), today, ticked),
      );
      expect(stats.scoreTrend, hasLength(StatisticsRules.trendDays));
      // Oldest first, ending today.
      expect(stats.scoreTrend.last.day, today);
      expect(stats.scoreTrend.last.score, 100);
    });

    test('a brand new habit still produces a point for today', () {
      final HabitStatistics stats = build(
        habit: aHabit(startDay: today),
        history: logsOf(<Day, DayLog>{today: ticked}),
      );
      expect(stats.scoreTrend, hasLength(1));
      expect(stats.scoreTrend.single.score, 100);
    });
  });

  group('streaks', () {
    test('match what the streak rules report', () {
      final Map<Day, DayLog> history = everyDay(
        const Day(2026, 12, 1),
        today,
        ticked,
      );
      final HabitStatistics stats = build(history: history);
      final StreakResult streak = StreakRules.compute(
        habit: aHabit(startDay: const Day(2026, 12, 1)),
        logs: history,
        today: today,
      );
      expect(stats.currentStreak, streak.current);
      expect(stats.bestStreak, streak.best);
    });
  });

  group('period range', () {
    test('best streak and completions are scoped to the range', () {
      // Done Dec 1-5 and Dec 9-10. All-time best is 5; from Dec 8 the best
      // run inside the range is the 9th-10th.
      final Habit habit = aHabit(startDay: const Day(2026, 12, 1));
      final Map<Day, DayLog> history = logsOf(<Day, DayLog>{
        for (int day = 1; day <= 5; day++) Day(2026, 12, day): ticked,
        const Day(2026, 12, 9): ticked,
        today: ticked,
      });

      final HabitStatistics scoped = StatisticsRules.build(
        habit: habit,
        history: history,
        today: today,
        from: const Day(2026, 12, 8),
      );
      expect(scoped.completedDays, 2);
      expect(scoped.bestStreak, 2);

      final HabitStatistics all = StatisticsRules.build(
        habit: habit,
        history: history,
        today: today,
      );
      expect(all.completedDays, 7);
      expect(all.bestStreak, 5);
    });
  });

  group('streakRanges', () {
    test('splits runs at misses and flags the live one', () {
      final List<StreakRange> ranges = StatisticsRules.streakRanges(
        habit: aHabit(startDay: const Day(2026, 12, 1)),
        history: logsOf(<Day, DayLog>{
          const Day(2026, 12, 1): ticked,
          const Day(2026, 12, 2): ticked,
          const Day(2026, 12, 4): ticked,
          const Day(2026, 12, 5): ticked,
          const Day(2026, 12, 6): ticked,
          const Day(2026, 12, 9): ticked,
          today: ticked,
        }),
        today: today,
      );

      expect(ranges, hasLength(3));
      expect(ranges.first.isCurrent, isTrue);
      expect(ranges.first.days, 2);
      expect(ranges.first.start, const Day(2026, 12, 9));
      expect(ranges[1].days, 3);
      expect(ranges[1].isCurrent, isFalse);
      expect(ranges.last.days, 2);
    });

    test('an unfinished today keeps the run current (grace day)', () {
      final List<StreakRange> ranges = StatisticsRules.streakRanges(
        habit: aHabit(startDay: const Day(2026, 12, 1)),
        history: logsOf(<Day, DayLog>{
          const Day(2026, 12, 8): ticked,
          const Day(2026, 12, 9): ticked,
        }),
        today: today,
      );

      expect(ranges, hasLength(1));
      expect(ranges.single.days, 2);
      expect(ranges.single.isCurrent, isTrue);
    });
  });
}
