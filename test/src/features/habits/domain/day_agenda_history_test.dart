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

    test('streaks are evaluated as of the viewed day', () {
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
    });

    test('the score is general: anchored at historyEnd, not the viewed day', () {
      // The reported bug: the score showed `—` on every previous date. It is
      // a property of the habit as of the latest data, so browsing backwards
      // must show the same number as today does.
      final DayAgenda viewingPast = builder.build(
        habits: <Habit>[aHabit(startDay: started)],
        logsByHabit: fullHistory(),
        day: const Day(2026, 12, 9),
        historyEnd: today,
      );
      expect(viewingPast.entries.single.score?.consideredDays, 3);
      expect(viewingPast.entries.single.score?.value, 100);
      expect(viewingPast.overallScore, 100);
    });

    test('the score survives viewing a day before the habit started', () {
      // Dec 7 is before the Dec 8 start day: there is no window ending on
      // the 7th, which used to blank the score. Anchored at historyEnd it
      // is the habit's ordinary overall score.
      final DayAgenda agenda = builder.build(
        habits: <Habit>[aHabit(startDay: started)],
        logsByHabit: fullHistory(),
        day: const Day(2026, 12, 7),
        historyEnd: today,
      );
      expect(agenda.entries.single.score, isNotNull);
      expect(agenda.entries.single.score?.value, 100);
      expect(agenda.overallScore, 100);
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

  group('checking a day before the habit started', () {
    // The detail screen's day picker can land before the stored start day.
    // The entry for such a day must be checkable, and checking it must make
    // the habit alive from that day — not write a log every rule ignores.
    test('a pre-start day starts out unchecked, with the score intact', () {
      final DayAgenda agenda = builder.build(
        habits: <Habit>[aHabit(startDay: today)],
        logsByHabit: const <String, Map<Day, DayLog>>{},
        day: const Day(2026, 12, 8),
        historyEnd: today,
      );
      final HabitDayEntry entry = agenda.entries.single;

      expect(entry.log, isNull);
      expect(entry.isSatisfied, isFalse);
      // The score is anchored at historyEnd, so it never blanks here.
      expect(entry.score, isNotNull);
    });

    test('checking it re-bases the habit and the day reads done', () {
      const Day picked = Day(2026, 12, 8);
      final HabitDayEntry before = builder
          .build(
            habits: <Habit>[aHabit(startDay: today)],
            logsByHabit: const <String, Map<Day, DayLog>>{},
            day: picked,
            historyEnd: today,
          )
          .entries
          .single;

      // Exactly what the completion controller writes for a tap.
      final DayLog next = ToggleCompletion.toggleTick(before.log);
      final DayAgenda agenda = builder.build(
        habits: <Habit>[aHabit(startDay: today)],
        logsByHabit: <String, Map<Day, DayLog>>{
          'h1': logsOf(<Day, DayLog>{picked: next}),
        },
        day: picked,
        historyEnd: today,
      );
      final HabitDayEntry entry = agenda.entries.single;

      expect(entry.isSatisfied, isTrue);
      expect(entry.habit.startDay, picked);
      expect(entry.score?.satisfiedDays, 1);
      expect(entry.score?.consideredDays, 3);
    });
  });
}
