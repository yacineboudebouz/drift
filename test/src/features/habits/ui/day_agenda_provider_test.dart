import 'package:drift/native.dart';
import 'package:drift_app/src/features/habits/data/repositories/habit_repository.dart';
import 'package:drift_app/src/features/habits/data/providers/habit_repository_providers.dart';
import 'package:drift_app/src/features/habits/domain/domain.dart';
import 'package:drift_app/src/features/habits/ui/providers/habit_history_provider.dart';
import 'package:drift_app/src/features/habits/ui/state/today_holder.dart';
import 'package:drift_app/src/features/habits/ui/providers/day_agenda_provider.dart';
import 'package:drift_app/src/providers/database_provider.dart';
import 'package:drift_app/src/shared/services/database/app_database.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Habit aHabit({String id = 'h1', String title = 'Read'}) => Habit(
  id: id,
  title: title,
  type: HabitType.build,
  tracking: TrackingType.tick,
  schedule: const EverydaySchedule(),
  hue: 224,
  startDay: Day.of(DateTime.now()).addDays(-3),
);

/// The provider chain, over a real in-memory database.
///
/// The repository tests prove drift emits. This proves whether the agenda the home
/// screen watches actually follows it — which is where the reported staleness has to
/// be coming from.
void main() {
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<void> settle([int ms = 120]) =>
      Future<void>.delayed(Duration(milliseconds: ms));

  /// Waits for the history to arrive, then reads the synchronously derived agenda.
  Future<DayAgenda> agendaOf(ProviderContainer container) async {
    await container.read(habitHistoryProvider.future);
    final DayAgenda? agenda = container.read(dayAgendaProvider);
    expect(agenda, isNotNull);
    return agenda!;
  }

  test('the agenda drops a habit the moment it is archived', () async {
    final HabitRepository habits = container.read(habitRepositoryProvider);
    await habits.create(aHabit());

    // Keep the history alive for the duration, as the screen does.
    final ProviderSubscription<AsyncValue<HabitHistory>> sub = container
        .listen<AsyncValue<HabitHistory>>(habitHistoryProvider, (_, _) {});
    addTearDown(sub.close);

    expect((await agendaOf(container)).entries, hasLength(1));

    await habits.setArchived('h1', archived: true);
    await settle();

    expect((await agendaOf(container)).entries, isEmpty);
  });

  test('the agenda brings a habit back when it is unarchived', () async {
    final HabitRepository habits = container.read(habitRepositoryProvider);
    await habits.create(aHabit());
    await habits.setArchived('h1', archived: true);

    final ProviderSubscription<AsyncValue<HabitHistory>> sub = container
        .listen<AsyncValue<HabitHistory>>(habitHistoryProvider, (_, _) {});
    addTearDown(sub.close);

    expect((await agendaOf(container)).entries, isEmpty);

    await habits.setArchived('h1', archived: false);
    await settle();

    expect((await agendaOf(container)).entries, hasLength(1));
  });

  test('switching days does not re-enter a loading state', () async {
    // The reported bug: every day tap tore down the query and flashed a skeleton.
    final HabitRepository habits = container.read(habitRepositoryProvider);
    await habits.create(aHabit());

    final ProviderSubscription<AsyncValue<HabitHistory>> sub = container
        .listen<AsyncValue<HabitHistory>>(habitHistoryProvider, (_, _) {});
    addTearDown(sub.close);
    await settle();

    final TodayHolder holder = container.read(todayHolderProvider.notifier);
    final Day before = container.read(dayAgendaProvider)!.day;
    holder.selectDay(before.addDays(-2));

    // No await: the new agenda is available on the very next read.
    final DayAgenda? after = container.read(dayAgendaProvider);
    expect(after, isNotNull);
    expect(after!.day, before.addDays(-2));
    expect(container.read(habitHistoryProvider).isLoading, isFalse);
  });

  test('a day before the habit started still shows the habit', () async {
    // Back-filling used to write fine and then be invisible: the log range began at the
    // habit's start day, so the read never saw the row.
    final HabitRepository habits = container.read(habitRepositoryProvider);
    await habits.create(aHabit());

    final ProviderSubscription<AsyncValue<HabitHistory>> sub = container
        .listen<AsyncValue<HabitHistory>>(habitHistoryProvider, (_, _) {});
    addTearDown(sub.close);
    await settle();

    final Day beforeStart =
        container.read(dayAgendaProvider)!.entries.single.habit.startDay.addDays(-3);
    container.read(todayHolderProvider.notifier).selectDay(beforeStart);

    final DayAgenda agenda = container.read(dayAgendaProvider)!;
    expect(agenda.entries, hasLength(1));
    expect(agenda.day, beforeStart);
  });
}
