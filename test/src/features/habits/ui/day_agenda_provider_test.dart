import 'package:drift/native.dart';
import 'package:drift_app/src/features/habits/data/repositories/habit_repository.dart';
import 'package:drift_app/src/features/habits/data/providers/habit_repository_providers.dart';
import 'package:drift_app/src/features/habits/domain/domain.dart';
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

  test('the agenda drops a habit the moment it is archived', () async {
    final HabitRepository habits = container.read(habitRepositoryProvider);
    await habits.create(aHabit());

    final List<DayAgenda> emitted = <DayAgenda>[];
    final ProviderSubscription<AsyncValue<DayAgenda>> subscription = container
        .listen<AsyncValue<DayAgenda>>(
          dayAgendaProvider,
          (AsyncValue<DayAgenda>? previous, AsyncValue<DayAgenda> next) {
            final DayAgenda? agenda = next.value;
            if (agenda != null) {
              emitted.add(agenda);
            }
          },
          fireImmediately: true,
        );
    addTearDown(subscription.close);

    await settle();
    expect(emitted, isNotEmpty);
    expect(emitted.last.entries, hasLength(1));

    await habits.setArchived('h1', archived: true);
    await settle();

    expect(
      emitted.last.entries,
      isEmpty,
      reason: 'the agenda did not re-emit after archiving',
    );
  });

  test('the agenda brings a habit back when it is unarchived', () async {
    final HabitRepository habits = container.read(habitRepositoryProvider);
    await habits.create(aHabit());
    await habits.setArchived('h1', archived: true);

    final List<DayAgenda> emitted = <DayAgenda>[];
    final ProviderSubscription<AsyncValue<DayAgenda>> subscription = container
        .listen<AsyncValue<DayAgenda>>(
          dayAgendaProvider,
          (AsyncValue<DayAgenda>? previous, AsyncValue<DayAgenda> next) {
            final DayAgenda? agenda = next.value;
            if (agenda != null) {
              emitted.add(agenda);
            }
          },
          fireImmediately: true,
        );
    addTearDown(subscription.close);

    await settle();
    expect(emitted.last.entries, isEmpty);

    await habits.setArchived('h1', archived: false);
    await settle();

    expect(emitted.last.entries, hasLength(1));
  });
}
