import 'package:drift_app/src/features/habits/domain/domain.dart';
import 'package:drift_app/src/features/habits/ui/screens/share_card_screen.dart';
import 'package:drift_app/src/shared/design/design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The month card as the reference draws it: a habit's name and done-day
/// count over a full-width row of squares, with no day-number header.
void main() {
  ShareCardData decemberCard() => ShareCardData(
    year: 2026,
    month: 12,
    daysInMonth: 31,
    period: ShareCardPeriod.month,
    habitCount: 2,
    windowStart: const Day(2026, 12, 1),
    windowEnd: const Day(2026, 12, 31),
    rows: <ShareCardRow>[
      ShareCardRow(
        title: 'Gym',
        hue: 142,
        iconIndex: 0,
        streak: 1,
        intensities: List<double>.generate(
          31,
          (int i) => (i == 10 || i == 12) ? 1.0 : 0.0,
        ),
        isQuit: false,
        startWeekdayOffset: 2,
      ),
      ShareCardRow(
        title: 'Running',
        hue: 200,
        iconIndex: 0,
        streak: 9,
        intensities: List<double>.generate(31, (int i) => i < 11 ? 1.0 : 0.0),
        isQuit: false,
        startWeekdayOffset: 2,
      ),
    ],
  );

  testWidgets('month card shows names and done-day counts, no header row', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: ShareProgressCard(
              card: decemberCard(),
              period: ShareCardPeriod.month,
              plate: SharePlate.colours.first,
              isLightCard: true,
            ),
          ),
        ),
      ),
    );

    expect(find.text('December'), findsOneWidget);
    expect(find.text("'26"), findsOneWidget);
    expect(find.text('Gym'), findsOneWidget);
    expect(find.text('Running'), findsOneWidget);
    expect(find.text('2 days'), findsOneWidget);
    expect(find.text('11 days'), findsOneWidget);
    // The old weekday/day-number header row is gone in this layout.
    expect(find.text('1'), findsNothing);
  });
}
