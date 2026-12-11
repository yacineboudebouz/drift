import 'package:drift/native.dart';
import 'package:drift_app/src/features/habits/data/providers/habit_repository_providers.dart';
import 'package:drift_app/src/features/habits/domain/domain.dart';
import 'package:drift_app/src/features/habits/ui/providers/day_agenda_provider.dart';
import 'package:drift_app/src/features/habits/ui/providers/habit_history_provider.dart';
import 'package:drift_app/src/features/habits/ui/state/completion_controller.dart';
import 'package:drift_app/src/providers/database_provider.dart';
import 'package:drift_app/src/shared/services/database/app_database.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The reported flow: a checklist habit's check button opens the detail
/// screen, items are ticked there, and the home screen must follow without
/// a restart. This drives the real controller write against the real
/// provider chain the home screen watches.
void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late final Day today;

  setUp(() {
    today = Day.of(DateTime.now());
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<void> settle([int ms = 150]) =>
      Future<void>.delayed(Duration(milliseconds: ms));

  Habit checklistHabit() => Habit(
    id: 'h1',
    title: 'Gym',
    type: HabitType.build,
    tracking: TrackingType.checklist,
    schedule: const EverydaySchedule(),
    hue: 142,
    startDay: today.addDays(-3),
    checklistItemIds: const <String>['Warm-up', 'Cool-down'],
  );

  /// The entry the detail screen would act on: built from a fresh read of
  /// the log range, evaluated as of today.
  Future<HabitDayEntry> detailEntry() async {
    final Map<Day, DayLog> history = await container
        .read(dayLogRepositoryProvider)
        .range(habitId: 'h1', from: today.addDays(-30), to: today);
    return DayAgendaBuilder()
        .build(
          habits: <Habit>[checklistHabit()],
          logsByHabit: <String, Map<Day, DayLog>>{'h1': history},
          day: today,
          historyEnd: today,
        )
        .entries
        .single;
  }

  test('ticking checklist items on detail updates the home agenda', () async {
    await container.read(habitRepositoryProvider).create(checklistHabit());

    // The home screen's subscription, held across the "navigation".
    final ProviderSubscription<AsyncValue<HabitHistory>> sub = container
        .listen<AsyncValue<HabitHistory>>(habitHistoryProvider, (_, _) {});
    addTearDown(sub.close);
    await container.read(habitHistoryProvider.future);
    await settle();

    HabitDayEntry agendaEntry() => container
        .read(dayAgendaProvider)!
        .entries
        .single;

    expect(agendaEntry().checklistProgress, (done: 0, total: 2));
    expect(agendaEntry().isSatisfied, isFalse);

    // The detail screen watches the controller's loading state, which is
    // what keeps this auto-dispose provider alive while it is on screen.
    final ProviderSubscription<AsyncValue<void>> controllerSub = container
        .listen<AsyncValue<void>>(
          completionControllerProvider('h1'),
          (_, _) {},
        );
    addTearDown(controllerSub.close);
    final CompletionController controller = container.read(
      completionControllerProvider('h1').notifier,
    );

    // Tick the first item, as ChecklistControl does.
    await controller.toggleChecklistItem(await detailEntry(), 'Warm-up');
    await settle();

    expect(agendaEntry().checklistProgress, (done: 1, total: 2));
    expect(agendaEntry().isSatisfied, isFalse);

    // Tick the second: the day is now satisfied everywhere.
    await controller.toggleChecklistItem(await detailEntry(), 'Cool-down');
    await settle();

    expect(agendaEntry().checklistProgress, (done: 2, total: 2));
    expect(agendaEntry().isSatisfied, isTrue);

    // And unticking brings it back down — the stream follows both ways.
    await controller.toggleChecklistItem(await detailEntry(), 'Warm-up');
    await settle();

    expect(agendaEntry().checklistProgress, (done: 1, total: 2));
    expect(agendaEntry().isSatisfied, isFalse);
  });
}
