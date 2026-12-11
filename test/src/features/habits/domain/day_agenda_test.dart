import 'package:drift_app/src/features/habits/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

import './habit_fixture.dart';

void main() {
  const Day today = Day(2026, 12, 10);
  const Day yesterday = Day(2026, 12, 9);
  const DayAgendaBuilder builder = DayAgendaBuilder();

  group('assembly', () {
    test('builds one entry per habit, in the order given', () {
      final DayAgenda agenda = builder.build(
        habits: <Habit>[
          aHabit(id: 'b', title: 'Second'),
          aHabit(id: 'a', title: 'First'),
        ],
        logsByHabit: const <String, Map<Day, DayLog>>{},
        day: today,
      );
      expect(agenda.entries.map((HabitDayEntry e) => e.habit.id).toList(),
          <String>['b', 'a']);
    });

    test('no habits is a designed empty state, not an error', () {
      final DayAgenda agenda = builder.build(
        habits: const <Habit>[],
        logsByHabit: const <String, Map<Day, DayLog>>{},
        day: today,
      );
      expect(agenda.isEmpty, isTrue);
      expect(agenda.pendingCount, 0);
      expect(agenda.completionRate, isNull);
      expect(agenda.overallScore, isNull);
    });

    test('a habit with no logs is the common case and does not throw', () {
      final DayAgenda agenda = builder.build(
        habits: <Habit>[aHabit()],
        logsByHabit: const <String, Map<Day, DayLog>>{},
        day: today,
      );
      expect(agenda.entries.single.log, isNull);
      expect(agenda.entries.single.isSatisfied, isFalse);
    });
  });

  group('what counts towards the day', () {
    test('a scheduled build habit counts', () {
      final DayAgenda agenda = builder.build(
        habits: <Habit>[aHabit()],
        logsByHabit: const <String, Map<Day, DayLog>>{},
        day: today,
      );
      expect(agenda.entries.single.countsTowardsDay, isTrue);
    });

    test('a quit habit never counts — its days are satisfied by default', () {
      final DayAgenda agenda = builder.build(
        habits: <Habit>[aHabit(type: HabitType.quit)],
        logsByHabit: const <String, Map<Day, DayLog>>{},
        day: today,
      );
      expect(agenda.entries.single.countsTowardsDay, isFalse);
      expect(agenda.entries.single.isSatisfied, isTrue);
    });

    test('an off-schedule day does not count', () {
      // 2026-12-10 is a Thursday; this habit is Mondays only.
      final DayAgenda agenda = builder.build(
        habits: <Habit>[
          aHabit(schedule: const WeekdaySchedule(<int>{1})),
        ],
        logsByHabit: const <String, Map<Day, DayLog>>{},
        day: today,
      );
      expect(agenda.entries.single.countsTowardsDay, isFalse);
      expect(agenda.entries.single.isScheduled, isFalse);
    });

    test('a flexible quota always counts', () {
      final DayAgenda agenda = builder.build(
        habits: <Habit>[
          aHabit(
            schedule: const QuotaSchedule(target: 3, unit: PeriodUnit.week),
          ),
        ],
        logsByHabit: const <String, Map<Day, DayLog>>{},
        day: today,
      );
      expect(agenda.entries.single.countsTowardsDay, isTrue);
      expect(agenda.entries.single.quotaProgress, isNotNull);
    });
  });

  group('aggregates', () {
    test('completion rate is satisfied over counted', () {
      final DayAgenda agenda = builder.build(
        habits: <Habit>[
          aHabit(id: 'done'),
          aHabit(id: 'notDone'),
        ],
        logsByHabit: <String, Map<Day, DayLog>>{
          'done': logsOf(<Day, DayLog>{today: ticked}),
        },
        day: today,
      );
      expect(agenda.countedToday, 2);
      expect(agenda.completedToday, 1);
      expect(agenda.completionRate, 0.5);
    });

    test('completion rate is null when nothing is scheduled', () {
      final DayAgenda agenda = builder.build(
        habits: <Habit>[aHabit(type: HabitType.quit)],
        logsByHabit: const <String, Map<Day, DayLog>>{},
        day: today,
      );
      expect(agenda.completionRate, isNull);
    });

    test('pending lists only what still needs attention', () {
      final DayAgenda agenda = builder.build(
        habits: <Habit>[
          aHabit(id: 'done'),
          aHabit(id: 'todo'),
          aHabit(id: 'quit', type: HabitType.quit),
        ],
        logsByHabit: <String, Map<Day, DayLog>>{
          'done': logsOf(<Day, DayLog>{today: ticked}),
        },
        day: today,
      );
      expect(agenda.pendingCount, 1);
      expect(agenda.pending.single.habit.id, 'todo');
    });

    test('overall score is the mean of the habits that have one', () {
      final DayAgenda agenda = builder.build(
        habits: <Habit>[
          // Started yesterday and ticked both days: 100.
          aHabit(id: 'perfect', startDay: yesterday),
          // Started today and not ticked: 0.
          aHabit(id: 'fresh', startDay: today),
        ],
        logsByHabit: <String, Map<Day, DayLog>>{
          'perfect': logsOf(<Day, DayLog>{yesterday: ticked, today: ticked}),
        },
        day: today,
      );
      expect(agenda.entries[0].score?.value, 100);
      expect(agenda.entries[1].score?.value, 0);
      expect(agenda.overallScore, 50);
    });

    test('overall score ignores quota habits, which have no day score', () {
      final DayAgenda agenda = builder.build(
        habits: <Habit>[
          aHabit(id: 'quota',
              schedule: const QuotaSchedule(target: 3, unit: PeriodUnit.week)),
        ],
        logsByHabit: const <String, Map<Day, DayLog>>{},
        day: today,
      );
      expect(agenda.entries.single.score, isNull);
      expect(agenda.overallScore, isNull);
    });
  });

  group('per-entry wiring', () {
    test('streak, score and achievement all come from the same logs', () {
      final DayAgenda agenda = builder.build(
        habits: <Habit>[aHabit(startDay: const Day(2026, 12, 8))],
        logsByHabit: <String, Map<Day, DayLog>>{
          'h1': logsOf(<Day, DayLog>{
            const Day(2026, 12, 8): ticked,
            yesterday: ticked,
            today: ticked,
          }),
        },
        day: today,
      );
      final HabitDayEntry entry = agenda.entries.single;
      expect(entry.streak.current, 3);
      expect(entry.score?.value, 100);
      expect(entry.nextAchievement?.threshold, 7);
      expect(entry.daysToNextAchievement, 4);
    });

    test('count progress is reported against the goal', () {
      final DayAgenda agenda = builder.build(
        habits: <Habit>[
          aHabit(tracking: TrackingType.count, countGoal: 10),
        ],
        logsByHabit: <String, Map<Day, DayLog>>{
          'h1': logsOf(<Day, DayLog>{today: const DayLog(count: 5)}),
        },
        day: today,
      );
      expect(agenda.entries.single.countProgress, 0.5);
    });

    test('checklist progress counts only items that exist', () {
      final DayAgenda agenda = builder.build(
        habits: <Habit>[
          aHabit(
            tracking: TrackingType.checklist,
            checklistItemIds: const <String>['a', 'b', 'c'],
          ),
        ],
        logsByHabit: <String, Map<Day, DayLog>>{
          'h1': logsOf(<Day, DayLog>{
            today: const DayLog(doneChecklistItemIds: <String>{'a', 'gone'}),
          }),
        },
        day: today,
      );
      final ({int done, int total})? progress =
          agenda.entries.single.checklistProgress;
      expect(progress?.done, 1);
      expect(progress?.total, 3);
    });

    test('a past day is evaluated as of that day', () {
      // Viewing yesterday from the ring selector must not borrow today's data.
      final DayAgenda agenda = builder.build(
        habits: <Habit>[aHabit(startDay: const Day(2026, 12, 8))],
        logsByHabit: <String, Map<Day, DayLog>>{
          'h1': logsOf(<Day, DayLog>{today: ticked}),
        },
        day: yesterday,
      );
      expect(agenda.entries.single.isSatisfied, isFalse);
      expect(agenda.entries.single.streak.current, 0);
    });
  });
}
