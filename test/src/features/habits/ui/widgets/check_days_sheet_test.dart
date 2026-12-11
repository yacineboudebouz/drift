import 'package:drift_app/src/features/habits/domain/domain.dart';
import 'package:drift_app/src/features/habits/ui/widgets/check_days_sheet.dart';
import 'package:drift_app/src/shared/content/app_strings.dart';
import 'package:drift_app/src/shared/design/design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../domain/habit_fixture.dart';

/// The check-days calendar: tap days, confirm once. A tick habit
/// multi-selects (the batch back-fill); other tracking types single-select.
void main() {
  const Day today = Day(2026, 12, 10); // A Thursday.
  const DayAgendaBuilder builder = DayAgendaBuilder();

  HabitDayEntry entryFor({
    Habit? habit,
    Map<Day, DayLog> logs = const <Day, DayLog>{},
  }) => builder
      .build(
        habits: <Habit>[habit ?? aHabit(startDay: today)],
        logsByHabit: <String, Map<Day, DayLog>>{'h1': logsOf(logs)},
        day: today,
        historyEnd: today,
      )
      .entries
      .single;

  Future<void> pumpSheet(
    WidgetTester tester,
    HabitDayEntry entry, {
    required ValueChanged<Set<Day>> onConfirm,
    Day? focusedDay,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: CheckDaysSheet(
          entry: entry,
          focusedDay: focusedDay ?? today,
          onConfirm: onConfirm,
          onCancel: () {},
        ),
      ),
    ),
  );

  Future<void> tapDay(WidgetTester tester, String semanticsLabel) async {
    await tester.tap(find.bySemanticsLabel(semanticsLabel));
    await tester.pump();
  }

  testWidgets('tick habits select several days, then confirm them all', (
    WidgetTester tester,
  ) async {
    Set<Day>? confirmed;
    await pumpSheet(
      tester,
      entryFor(),
      onConfirm: (Set<Day> days) => confirmed = days,
    );

    expect(find.text('December 2026'), findsOneWidget);
    expect(find.text(AppStrings.checkDaysSelected(0)), findsOneWidget);

    await tapDay(tester, 'Tuesday 8, not done');
    await tapDay(tester, 'Monday 7, not done');
    expect(find.text(AppStrings.checkDaysSelected(2)), findsOneWidget);

    // Tapping a selected day takes it back out of the batch.
    await tapDay(tester, 'Tuesday 8, not done');
    expect(find.text(AppStrings.checkDaysSelected(1)), findsOneWidget);

    await tester.tap(find.text(AppStrings.confirm));
    expect(confirmed, <Day>{const Day(2026, 12, 7)});
  });

  testWidgets('done and future days cannot be picked; months are bounded', (
    WidgetTester tester,
  ) async {
    await pumpSheet(
      tester,
      entryFor(logs: <Day, DayLog>{const Day(2026, 12, 9): ticked}),
      onConfirm: (_) {},
    );

    // Already done: shown done, and picking it changes nothing — confirming
    // a batch adds checks, it never removes them.
    await tapDay(tester, 'Wednesday 9, done');
    // Tomorrow: not yet a day that can be checked.
    await tapDay(tester, 'Friday 11, not done');
    expect(find.text(AppStrings.checkDaysSelected(0)), findsOneWidget);

    // December is today's month: no stepping into the future.
    await tester.tap(find.bySemanticsLabel(AppStrings.nextMonth));
    await tester.pump();
    expect(find.text('December 2026'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel(AppStrings.previousMonth));
    await tester.pump();
    expect(find.text('November 2026'), findsOneWidget);
  });

  testWidgets('count habits single-select, starting from the focused day', (
    WidgetTester tester,
  ) async {
    Set<Day>? confirmed;
    await pumpSheet(
      tester,
      entryFor(habit: aHabit(startDay: today, tracking: TrackingType.count, countGoal: 10)),
      onConfirm: (Set<Day> days) => confirmed = days,
    );

    // Pre-selected to today, and picking another day replaces it — a count
    // day is focused, not batch-marked.
    expect(find.text(AppStrings.checkDaysSelected(1)), findsOneWidget);
    await tapDay(tester, 'Tuesday 8, not done');
    expect(find.text(AppStrings.checkDaysSelected(1)), findsOneWidget);

    await tester.tap(find.text(AppStrings.confirm));
    expect(confirmed, <Day>{const Day(2026, 12, 8)});
  });
}
