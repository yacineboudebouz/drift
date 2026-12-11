import 'package:drift/native.dart';
import 'package:drift_app/src/features/habits/data/providers/habit_repository_providers.dart';
import 'package:drift_app/src/features/habits/domain/domain.dart';
import 'package:drift_app/src/features/habits/ui/state/completion_controller.dart';
import 'package:drift_app/src/providers/database_provider.dart';
import 'package:drift_app/src/shared/services/database/app_database.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Batch marking from the check-days calendar, over a real in-memory
/// database — the same setup the agenda provider tests use.
void main() {
  const Day today = Day(2026, 12, 10);
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    // Keep the controller alive for the write, as the detail screen does by
    // watching its loading state.
    final ProviderSubscription<AsyncValue<void>> sub = container.listen(
      completionControllerProvider('h1'),
      (_, _) {},
    );
    addTearDown(sub.close);
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Habit habit() => Habit(
    id: 'h1',
    title: 'Read',
    type: HabitType.build,
    tracking: TrackingType.tick,
    schedule: const EverydaySchedule(),
    hue: 142,
    startDay: today,
  );

  HabitDayEntry entryWith(Map<Day, DayLog> logs) => const DayAgendaBuilder()
      .build(
        habits: <Habit>[habit()],
        logsByHabit: <String, Map<Day, DayLog>>{'h1': logs},
        day: today,
        historyEnd: today,
      )
      .entries
      .single;

  Future<Map<Day, DayLog>> storedLogs() =>
      container
          .read(dayLogRepositoryProvider)
          .watchRange(
            habitId: 'h1',
            from: const Day(2026, 12, 1),
            to: today,
          )
          .first;

  test('marking several days writes them all, and skips the done one', () async {
    await container.read(habitRepositoryProvider).create(habit());
    const DayLog done = DayLog(isCompleted: true);
    // The done day is really in the database, as the loaded history would be.
    await container
        .read(dayLogRepositoryProvider)
        .write(habitId: 'h1', day: const Day(2026, 12, 9), log: done);
    final HabitDayEntry entry = entryWith(<Day, DayLog>{
      const Day(2026, 12, 9): done,
    });
    final CompletionController controller = container.read(
      completionControllerProvider('h1').notifier,
    );

    await controller.markTickedOnDays(entry, <Day>[
      const Day(2026, 12, 7),
      const Day(2026, 12, 8),
      const Day(2026, 12, 9), // Already done: must stay done, not un-tick.
    ]);

    final Map<Day, DayLog> logs = await storedLogs();
    expect(logs[const Day(2026, 12, 7)]?.isCompleted, isTrue);
    expect(logs[const Day(2026, 12, 8)]?.isCompleted, isTrue);
    expect(logs[const Day(2026, 12, 9)]?.isCompleted, isTrue);
  });

  test('marking only done days writes nothing and does not throw', () async {
    await container.read(habitRepositoryProvider).create(habit());
    const DayLog done = DayLog(isCompleted: true);
    await container
        .read(dayLogRepositoryProvider)
        .write(habitId: 'h1', day: today, log: done);
    final HabitDayEntry entry = entryWith(<Day, DayLog>{today: done});
    final CompletionController controller = container.read(
      completionControllerProvider('h1').notifier,
    );

    await controller.markTickedOnDays(entry, <Day>[today]);

    final Map<Day, DayLog> logs = await storedLogs();
    expect(logs[today]?.isCompleted, isTrue);
    expect(logs, hasLength(1));
  });
}
