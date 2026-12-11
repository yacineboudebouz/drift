import 'package:drift_app/src/features/habits/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

import './habit_fixture.dart';

/// The bug this file exists for: ticking today, then stepping back a few days,
/// made today's work vanish and left the rings empty.
///
/// The cause was loading history only up to the *viewed* day. The fix is that the
/// entry is evaluated **as of** the viewed day while its history reaches
/// [HabitDayEntry.historyEnd] — usually today.
void main() {
  const Day today = Day(2026, 12, 10);
  const Day started = Day(2026, 12, 8);
  const DayAgendaBuilder builder = DayAgendaBuilder();

  /// Dec 8, 9 and 10 all done.
  Map<String, Map<Day, DayLog>> fullHistory() => <String, Map<Day, DayLog>>{
    'h1': logsOf(<Day, DayLog>{
      const Day(2026, 12, 8): ticked,
      const Day(2026, 12, 9): ticked,
      today: ticked,
    }),
  };

  group('history reaching past the viewed day', () {
    test('keeps the later days in the entry so a grid can draw them', () {
      final DayAgenda agenda = builder.build(
        habits: <Habit>[aHabit(startDay: started)],
        logsByHabit: fullHistory(),
        day: const Day(2026, 12, 7),
        historyEnd: today,
      );
      final HabitDayEntry entry = agenda.entries.single;

      expect(entry.historyEnd, today);
      // The three days the user actually did are still here, even though the
      // viewed day is before any of them.
      expect(entry.history[const Day(2026, 12, 8)]?.isCompleted, isTrue);
      expect(entry.history[const Day(2026, 12, 9)]?.isCompleted, isTrue);
      expect(entry.history[today]?.isCompleted, isTrue);
    });

    test('does not borrow the future for the viewed day itself', () {
      // Viewing Dec 9, where nothing was recorded, while Dec 10 was done.
      final DayAgenda agenda = builder.build(
        habits: <Habit>[aHabit(startDay: started)],
        logsByHabit: <String, Map<Day, DayLog>>{
          'h1': logsOf(<Day, DayLog>{today: ticked}),
        },
        day: const Day(2026, 12, 9),
        historyEnd: today,
      );
      final HabitDayEntry entry = agenda.entries.single;

      // The row must describe the 9th, not the 10th.
      expect(entry.log, isNull);
      expect(entry.isSatisfied, isFalse);
      expect(entry.countsTowardsDay, isTrue);
    });

    test('streaks and scores are evaluated as of the viewed day', () {
      final DayAgenda agenda = builder.build(
        habits: <Habit>[aHabit(startDay: started)],
        logsByHabit: fullHistory(),
        day: const Day(2026, 12, 9),
        historyEnd: today,
      );
      final HabitDayEntry entry = agenda.entries.single;

      // Two days existed by the 9th: the 8th and the 9th.
      expect(entry.streak.current, 2);
      expect(entry.streak.best, 2);
      expect(entry.score?.consideredDays, 2);
      expect(entry.score?.value, 100);
    });

    test('the same habit evaluated today sees the third day', () {
      final DayAgenda agenda = builder.build(
        habits: <Habit>[aHabit(startDay: started)],
        logsByHabit: fullHistory(),
        day: today,
        historyEnd: today,
      );
      expect(agenda.entries.single.streak.current, 3);
      expect(agenda.entries.single.score?.consideredDays, 3);
    });

    test('a missing historyEnd defaults to the viewed day', () {
      // The pre-existing behaviour, kept so a caller that only has one day of
      // data does not have to say so twice.
      final DayAgenda agenda = builder.build(
        habits: <Habit>[aHabit(startDay: started)],
        logsByHabit: fullHistory(),
        day: const Day(2026, 12, 9),
      );
      expect(agenda.entries.single.historyEnd, const Day(2026, 12, 9));
    });
  });
}
