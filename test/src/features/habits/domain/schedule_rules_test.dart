import 'package:drift_app/src/features/habits/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

import './habit_fixture.dart';

void main() {
  // 2026-12-07 is a Monday, so the rest of this week is easy to read.
  const Day monday = Day(2026, 12, 7);
  const Day tuesday = Day(2026, 12, 8);
  const Day wednesday = Day(2026, 12, 9);
  const Day thursday = Day(2026, 12, 10);
  const Day saturday = Day(2026, 12, 12);
  const Day sunday = Day(2026, 12, 13);

  group('isScheduledOn', () {
    test('everyday is scheduled on every day', () {
      for (final Day day in <Day>[monday, tuesday, sunday]) {
        expect(ScheduleRules.isScheduledOn(const EverydaySchedule(), day), isTrue);
      }
    });

    test('weekday schedule matches ISO weekdays only', () {
      const WeekdaySchedule schedule = WeekdaySchedule(<int>{1, 3, 5});
      expect(ScheduleRules.isScheduledOn(schedule, monday), isTrue);
      expect(ScheduleRules.isScheduledOn(schedule, tuesday), isFalse);
      expect(ScheduleRules.isScheduledOn(schedule, wednesday), isTrue);
      expect(ScheduleRules.isScheduledOn(schedule, sunday), isFalse);
    });

    test('month day schedule matches day-of-month only', () {
      const MonthDaySchedule schedule = MonthDaySchedule(<int>{1, 10, 28});
      expect(
        ScheduleRules.isScheduledOn(schedule, const Day(2026, 12, 10)),
        isTrue,
      );
      expect(
        ScheduleRules.isScheduledOn(schedule, const Day(2026, 12, 11)),
        isFalse,
      );
      expect(
        ScheduleRules.isScheduledOn(schedule, const Day(2027, 2, 28)),
        isTrue,
      );
    });

    test('a quota has no obligatory day', () {
      const QuotaSchedule schedule = QuotaSchedule(
        target: 3,
        unit: PeriodUnit.week,
      );
      for (final Day day in <Day>[monday, thursday, sunday]) {
        expect(ScheduleRules.isScheduledOn(schedule, day), isFalse);
      }
    });

    test('an empty weekday set never schedules anything', () {
      const WeekdaySchedule schedule = WeekdaySchedule(<int>{});
      expect(ScheduleRules.isScheduledOn(schedule, monday), isFalse);
    });
  });

  group('countsForHistory', () {
    test('a fixed weekday habit does not count off-days', () {
      final Habit habit = aHabit(
        schedule: const WeekdaySchedule(<int>{1, 3, 5}),
      );
      expect(ScheduleRules.countsForHistory(habit, monday), isTrue);
      expect(ScheduleRules.countsForHistory(habit, tuesday), isFalse);
    });

    test('a quit habit counts every day, because a slip can land on any day', () {
      final Habit habit = aHabit(type: HabitType.quit);
      for (final Day day in <Day>[monday, tuesday, sunday]) {
        expect(ScheduleRules.countsForHistory(habit, day), isTrue);
      }
    });

    test('a quota counts every day, because any day may serve it', () {
      final Habit habit = aHabit(
        schedule: const QuotaSchedule(target: 3, unit: PeriodUnit.week),
      );
      expect(ScheduleRules.countsForHistory(habit, tuesday), isTrue);
    });
  });

  group('needsAttentionOn', () {
    test('a quit habit never needs attention — its days are clean by default', () {
      final Habit habit = aHabit(type: HabitType.quit);
      expect(
        ScheduleRules.needsAttentionOn(
          habit: habit,
          day: thursday,
          logs: const <Day, DayLog>{},
        ),
        isFalse,
      );
    });

    test('a day before the habit started is not due', () {
      final Habit habit = aHabit(startDay: thursday);
      expect(
        ScheduleRules.needsAttentionOn(
          habit: habit,
          day: wednesday,
          logs: const <Day, DayLog>{},
        ),
        isFalse,
      );
    });

    test('an unticked everyday habit wants attention, a ticked one does not', () {
      final Habit habit = aHabit();
      expect(
        ScheduleRules.needsAttentionOn(
          habit: habit,
          day: thursday,
          logs: const <Day, DayLog>{},
        ),
        isTrue,
      );
      expect(
        ScheduleRules.needsAttentionOn(
          habit: habit,
          day: thursday,
          logs: logsOf(<Day, DayLog>{thursday: ticked}),
        ),
        isFalse,
      );
    });

    test('an off-schedule day never wants attention', () {
      final Habit habit = aHabit(
        schedule: const WeekdaySchedule(<int>{1, 3, 5}),
      );
      expect(
        ScheduleRules.needsAttentionOn(
          habit: habit,
          day: tuesday,
          logs: const <Day, DayLog>{},
        ),
        isFalse,
      );
    });

    test('a count habit wants attention until the goal is met', () {
      final Habit habit = aHabit(tracking: TrackingType.count, countGoal: 5);
      expect(
        ScheduleRules.needsAttentionOn(
          habit: habit,
          day: thursday,
          logs: logsOf(<Day, DayLog>{thursday: const DayLog(count: 4)}),
        ),
        isTrue,
      );
      expect(
        ScheduleRules.needsAttentionOn(
          habit: habit,
          day: thursday,
          logs: logsOf(<Day, DayLog>{thursday: const DayLog(count: 5)}),
        ),
        isFalse,
      );
    });

    test('a checklist habit wants attention until every item is ticked', () {
      final Habit habit = aHabit(
        tracking: TrackingType.checklist,
        checklistItemIds: const <String>['a', 'b'],
      );
      expect(
        ScheduleRules.needsAttentionOn(
          habit: habit,
          day: thursday,
          logs: logsOf(<Day, DayLog>{
            thursday: const DayLog(doneChecklistItemIds: <String>{'a'}),
          }),
        ),
        isTrue,
      );
      expect(
        ScheduleRules.needsAttentionOn(
          habit: habit,
          day: thursday,
          logs: logsOf(<Day, DayLog>{
            thursday: const DayLog(doneChecklistItemIds: <String>{'a', 'b'}),
          }),
        ),
        isFalse,
      );
    });

    test('a quota stops asking once the period target is met', () {
      final Habit habit = aHabit(
        schedule: const QuotaSchedule(target: 3, unit: PeriodUnit.week),
      );
      final Map<Day, DayLog> met = logsOf(<Day, DayLog>{
        monday: ticked,
        tuesday: ticked,
        thursday: ticked,
      });
      expect(
        ScheduleRules.needsAttentionOn(
          habit: habit,
          day: thursday,
          logs: met,
        ),
        isFalse,
      );
      expect(
        ScheduleRules.needsAttentionOn(
          habit: habit,
          day: thursday,
          logs: const <Day, DayLog>{},
        ),
        isTrue,
      );
    });
  });

  group('quotaProgress', () {
    final Habit quotaWeek = aHabit(
      schedule: const QuotaSchedule(target: 3, unit: PeriodUnit.week),
    );

    test('a weekly quota is bounded by the configured week start', () {
      final QuotaProgress progress = ScheduleRules.quotaProgress(
        habit: quotaWeek,
        schedule: const QuotaSchedule(target: 3, unit: PeriodUnit.week),
        day: thursday,
        logs: logsOf(<Day, DayLog>{monday: ticked, tuesday: ticked}),
        weekStartDay: DateTime.monday,
      );
      expect(progress.periodStart, monday);
      expect(progress.periodEnd, sunday);
      expect(progress.completed, 2);
      expect(progress.remaining, 1);
      expect(progress.isMet, isFalse);
      expect(progress.daysRemainingInPeriod, 4);
    });

    test('a monthly quota is bounded by the month', () {
      final Habit monthly = aHabit(
        schedule: const QuotaSchedule(target: 10, unit: PeriodUnit.month),
      );
      final QuotaProgress progress = ScheduleRules.quotaProgress(
        habit: monthly,
        schedule: const QuotaSchedule(
          target: 10,
          unit: PeriodUnit.month,
        ),
        day: thursday,
        logs: const <Day, DayLog>{},
      );
      expect(progress.periodStart, const Day(2026, 12, 1));
      expect(progress.periodEnd, const Day(2026, 12, 31));
      expect(progress.remaining, 10);
    });

    test('counts completions that fall in the same period only', () {
      final QuotaProgress progress = ScheduleRules.quotaProgress(
        habit: quotaWeek,
        schedule: const QuotaSchedule(target: 3, unit: PeriodUnit.week),
        day: thursday,
        logs: logsOf(<Day, DayLog>{
          // Previous week — must not count.
          const Day(2026, 12, 6): ticked,
          monday: ticked,
        }),
      );
      expect(progress.completed, 1);
    });

    test('never reports a negative remaining count', () {
      final QuotaProgress progress = ScheduleRules.quotaProgress(
        habit: quotaWeek,
        schedule: const QuotaSchedule(target: 2, unit: PeriodUnit.week),
        day: thursday,
        logs: logsOf(<Day, DayLog>{
          monday: ticked,
          tuesday: ticked,
          wednesday: ticked,
        }),
      );
      expect(progress.completed, 3);
      expect(progress.remaining, 0);
      expect(progress.isMet, isTrue);
    });

    test('flags a quota that can no longer fit in the period', () {
      final QuotaProgress atRisk = ScheduleRules.quotaProgress(
        habit: quotaWeek,
        schedule: const QuotaSchedule(target: 3, unit: PeriodUnit.week),
        day: saturday,
        logs: const <Day, DayLog>{},
      );
      // Saturday and Sunday remain: two days for three completions.
      expect(atRisk.daysRemainingInPeriod, 2);
      expect(atRisk.remaining, 3);
      expect(atRisk.isAtRisk, isTrue);

      final QuotaProgress comfortable = ScheduleRules.quotaProgress(
        habit: quotaWeek,
        schedule: const QuotaSchedule(target: 3, unit: PeriodUnit.week),
        day: thursday,
        logs: const <Day, DayLog>{},
      );
      expect(comfortable.isAtRisk, isFalse);
    });
  });

  group('periodFor', () {
    test('a week period starts on the configured weekday', () {
      final (Day start, Day end) = ScheduleRules.periodFor(
        const QuotaSchedule(target: 1, unit: PeriodUnit.week),
        thursday,
        weekStartDay: DateTime.sunday,
      );
      expect(start, const Day(2026, 12, 6));
      expect(end, const Day(2026, 12, 12));
    });

    test('a non-quota schedule still reports the enclosing week', () {
      final (Day start, Day end) = ScheduleRules.periodFor(
        const EverydaySchedule(),
        thursday,
      );
      expect(start, monday);
      expect(end, sunday);
    });
  });

  group('earliestCheckableDay', () {
    test('a habit created today can be checked a year back', () {
      final Day earliest = ScheduleRules.earliestCheckableDay(
        habit: aHabit(startDay: thursday),
        today: thursday,
      );
      // Days before the habit existed are checkable: checking one is what
      // re-bases the habit to that day.
      expect(earliest, thursday.addDays(-ScheduleRules.backfillWindowDays));
      expect(earliest.isBefore(thursday), isTrue);
    });

    test('a recently started habit can be checked to before its start', () {
      const Day started = Day(2026, 9, 1);
      final Day earliest = ScheduleRules.earliestCheckableDay(
        habit: aHabit(startDay: started),
        today: thursday,
      );
      expect(earliest.isBefore(started), isTrue);
    });

    test('a habit older than the window cannot be checked before it began', () {
      const Day started = Day(2024, 1, 1);
      expect(
        ScheduleRules.earliestCheckableDay(
          habit: aHabit(startDay: started),
          today: thursday,
        ),
        started,
      );
    });
  });
}
