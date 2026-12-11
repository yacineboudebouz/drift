import 'package:drift_app/src/features/habits/domain/domain.dart';
import 'package:drift_app/src/features/habits/ui/widgets/week_strip.dart';
import 'package:flutter_test/flutter_test.dart';

import '../domain/habit_fixture.dart';

/// The completion ring is per-date: each day in the week is judged on its own
/// log. These tests pin the reported bug — rings missing on previous dates —
/// from the function's side, independent of which day is selected.
void main() {
  // 2026-12-07 is the Monday of the week containing Dec 10 (a Thursday).
  const Day weekStart = Day(2026, 12, 7);
  const Day today = Day(2026, 12, 10);
  const DayAgendaBuilder builder = DayAgendaBuilder();

  List<HabitDayEntry> entriesFor({
    required Habit habit,
    required Map<Day, DayLog> logs,
    required Day viewedDay,
  }) =>
      builder
          .build(
            habits: <Habit>[habit],
            logsByHabit: <String, Map<Day, DayLog>>{'h1': logs},
            day: viewedDay,
            historyEnd: today,
          )
          .entries;

  group('per-date progress', () {
    test('each day is judged on its own log, not the selected day', () {
      final Map<Day, double?> progress = weekProgress(
        entries: entriesFor(
          habit: aHabit(startDay: const Day(2026, 12, 8)),
          logs: logsOf(<Day, DayLog>{
            const Day(2026, 12, 8): ticked,
            today: ticked,
          }),
          viewedDay: today,
        ),
        weekStart: weekStart,
      );

      // Dec 8 done, Dec 9 missed, Dec 10 done — three different answers.
      expect(progress[const Day(2026, 12, 8)], 1.0);
      expect(progress[const Day(2026, 12, 9)], 0.0);
      expect(progress[today], 1.0);
      // Before the habit existed nothing was required: no ring at all.
      expect(progress[const Day(2026, 12, 7)], isNull);
    });

    test('rings on past dates survive viewing an earlier day', () {
      // Entries built as of Dec 7 (before the habit even started) still carry
      // the full history, so the strip can draw Dec 8–10 truthfully.
      final Map<Day, double?> progress = weekProgress(
        entries: entriesFor(
          habit: aHabit(startDay: const Day(2026, 12, 8)),
          logs: logsOf(<Day, DayLog>{
            const Day(2026, 12, 8): ticked,
            const Day(2026, 12, 9): ticked,
            today: ticked,
          }),
          viewedDay: const Day(2026, 12, 7),
        ),
        weekStart: weekStart,
      );

      expect(progress[const Day(2026, 12, 8)], 1.0);
      expect(progress[const Day(2026, 12, 9)], 1.0);
      expect(progress[today], 1.0);
    });

    test('a back-filled day before the stored start day draws its ring', () {
      // The entry's habit still carries its stored start day (Dec 10), but a
      // log on Dec 9 proves the habit was alive then. The ring must follow
      // the log, not the stored start day.
      final Map<Day, DayLog> history = logsOf(<Day, DayLog>{
        const Day(2026, 12, 9): ticked,
        today: ticked,
      });
      final HabitDayEntry entry = HabitDayEntry(
        habit: aHabit(startDay: today),
        day: today,
        log: ticked,
        history: history,
        historyEnd: today,
        isScheduled: true,
        needsAttention: false,
        isSatisfied: true,
        streak: StreakResult.none,
        score: null,
        quotaProgress: null,
        nextAchievement: null,
        daysToNextAchievement: null,
      );

      final Map<Day, double?> progress = weekProgress(
        entries: <HabitDayEntry>[entry],
        weekStart: weekStart,
      );

      expect(progress[const Day(2026, 12, 9)], 1.0);
      expect(progress[today], 1.0);
      // Dec 8 precedes the earliest log: the habit was not alive yet.
      expect(progress[const Day(2026, 12, 8)], isNull);
    });
  });
}
