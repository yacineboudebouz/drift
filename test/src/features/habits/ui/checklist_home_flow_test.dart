import 'package:drift/native.dart';
import 'package:drift_app/src/features/habits/data/providers/habit_repository_providers.dart';
import 'package:drift_app/src/features/habits/domain/domain.dart';
import 'package:drift_app/src/features/habits/ui/screens/habit_detail_screen.dart';
import 'package:drift_app/src/features/habits/ui/screens/today_screen.dart';
import 'package:drift_app/src/features/habits/ui/widgets/habit_card.dart';
import 'package:drift_app/src/providers/database_provider.dart';
import 'package:drift_app/src/providers/today_provider.dart';
import 'package:drift_app/src/shared/design/design.dart';
import 'package:drift_app/src/shared/services/database/app_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The exact reported flow, at widget level: home → checklist card's check
/// button → detail screen → tick an item → back home. The home card's
/// subtitle must follow without any restart.
void main() {
  testWidgets('ticking a checklist item in detail updates the home card', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final Day today = Day.of(DateTime.now());
    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final Habit habit = Habit(
      id: 'h1',
      title: 'Gym',
      type: HabitType.build,
      tracking: TrackingType.checklist,
      schedule: const EverydaySchedule(),
      hue: 142,
      startDay: today.addDays(-3),
      checklistItemIds: const <String>['Warm-up', 'Cool-down'],
    );

    final ProviderContainer seed = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    await seed.read(habitRepositoryProvider).create(habit);
    seed.dispose();

    Future<void> pumpUntil(Finder finder) async {
      for (int i = 0; i < 50; i++) {
        if (finder.evaluate().isNotEmpty) {
          return;
        }
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
      }
    }

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          todayProvider.overrideWith((Ref ref) => today),
        ],
        child: const MaterialApp(home: TodayScreen()),
      ),
    );
    await pumpUntil(find.text('Gym'));
    await tester.pumpAndSettle();

    // Home shows the untouched checklist progress.
    expect(find.text('0 of 2 items'), findsOneWidget);

    // The card's check button opens the detail screen for a checklist.
    await tester.tap(
      find.descendant(
        of: find.byType(HabitCard),
        matching: find.byIcon(AppIcons.check),
      ),
    );
    await pumpUntil(find.byType(HabitDetailScreen));
    await tester.pumpAndSettle();
    await pumpUntil(find.text('Warm-up'));

    // Tick the first item in detail.
    await tester.tap(find.text('Warm-up'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 400)),
    );
    await tester.pumpAndSettle();

    // Back home: the card must already reflect the tick.
    Navigator.of(
      tester.element(find.byType(HabitDetailScreen)),
    ).pop();
    await tester.pumpAndSettle();
    await pumpUntil(find.text('1 of 2 items'));

    expect(find.text('1 of 2 items'), findsOneWidget);
    expect(find.text('0 of 2 items'), findsNothing);
  });
}
