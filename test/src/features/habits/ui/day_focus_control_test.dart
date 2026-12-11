import 'package:drift_app/src/features/habits/domain/domain.dart';
import 'package:drift_app/src/features/habits/ui/screens/habit_detail_screen.dart';
import 'package:drift_app/src/shared/content/app_strings.dart';
import 'package:drift_app/src/shared/design/design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../domain/habit_fixture.dart';

/// The day picker on the detail screen: the affordance that makes checking a
/// previous day — including one before the habit started — possible there.
void main() {
  const Day today = Day(2026, 12, 10); // A Thursday.
  const Day beforeStart = Day(2026, 12, 8);

  HabitDayEntry todayEntry() => const DayAgendaBuilder()
      .build(
        habits: <Habit>[aHabit(startDay: today)],
        logsByHabit: const <String, Map<Day, DayLog>>{},
        day: today,
        historyEnd: today,
      )
      .entries
      .single;

  Future<void> pumpControl(
    WidgetTester tester, {
    required Day focusedDay,
    ValueChanged<Day>? onSelectDay,
    VoidCallback? onOpenCheckDays,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: DayFocusControl(
          entry: todayEntry(),
          focusedDay: focusedDay,
          onSelectDay: onSelectDay ?? (_) {},
          onOpenCheckDays: onOpenCheckDays ?? () {},
        ),
      ),
    ),
  );

  testWidgets('today shows the day chip and no way back to today', (
    WidgetTester tester,
  ) async {
    await pumpControl(tester, focusedDay: today);

    expect(find.text(AppStrings.detailCheckOtherDates), findsOneWidget);
    expect(find.text('Today, 10th Dec'), findsOneWidget);
    // Already on today: a reset to today would be a button to nowhere.
    expect(find.text(AppStrings.detailBackToToday), findsNothing);
    expect(find.text(AppStrings.detailBeforeStartHint), findsNothing);
  });

  testWidgets('a day before the habit started says so, and offers today', (
    WidgetTester tester,
  ) async {
    Day? selected;
    await pumpControl(
      tester,
      focusedDay: beforeStart,
      onSelectDay: (Day day) => selected = day,
    );

    expect(find.text('Tue, 8th Dec'), findsOneWidget);
    expect(find.text(AppStrings.detailBeforeStartHint), findsOneWidget);

    await tester.tap(find.text(AppStrings.detailBackToToday));
    expect(selected, today);
  });

  testWidgets('tapping the day chip opens the check-days calendar', (
    WidgetTester tester,
  ) async {
    bool opened = false;
    await pumpControl(
      tester,
      focusedDay: today,
      onOpenCheckDays: () => opened = true,
    );

    await tester.tap(find.text('Today, 10th Dec'));
    expect(opened, isTrue);
  });
}
