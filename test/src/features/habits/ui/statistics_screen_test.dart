import 'package:drift_app/src/features/habits/domain/domain.dart';
import 'package:drift_app/src/features/habits/ui/screens/statistics_screen.dart';
import 'package:drift_app/src/shared/design/design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../domain/habit_fixture.dart';

/// The statistics body under the reference layout: period pills, the four
/// stat cards, the month calendar and the streak-history card.
void main() {
  testWidgets('shows score, completions, calendar and streak history', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    const Day today = Day(2026, 12, 10);
    final HabitDayEntry entry = DayAgendaBuilder()
        .build(
          habits: <Habit>[aHabit(startDay: const Day(2026, 12, 1))],
          logsByHabit: <String, Map<Day, DayLog>>{
            'h1': everyDay(const Day(2026, 12, 1), today, ticked),
          },
          day: today,
          historyEnd: today,
        )
        .entries
        .single;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: StatisticsBody(
            entry: entry,
            period: StatsPeriod.month,
            onPeriod: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Habit score'), findsOneWidget);
    expect(find.text('100%'), findsWidgets);
    expect(find.text('Completions'), findsOneWidget);
    expect(find.text('10 / 10 elapsed'), findsOneWidget);
    expect(find.text('By day of week'), findsOneWidget);

    // The streak-history card is below the fold at first; scroll to it.
    await tester.drag(find.byType(ListView), const Offset(0, -800));
    await tester.pumpAndSettle();
    expect(find.text('Streak history'), findsOneWidget);
    expect(find.text('Active streak · Started 1st Dec 2026'), findsOneWidget);
  });
}
