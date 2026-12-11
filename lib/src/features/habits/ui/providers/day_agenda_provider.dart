import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../providers/today_provider.dart';
import '../../data/repositories/habit_repository.dart';
import '../../data/providers/habit_repository_providers.dart';
import '../../domain/domain.dart';
import '../state/today_holder.dart';
import '../state/today_state.dart';

part 'day_agenda_provider.g.dart';

/// The active habits, as a stream.
///
/// Split out on purpose. The agenda needs the habit list *and* a log stream that
/// depends on it, and the naive way to chain two streams is `asyncExpand` — which
/// **queues** each outer event until the current inner stream completes. A drift
/// `watch()` stream never completes, so the second event is never read: archiving a
/// habit persisted but the home screen never heard about it, and only a restart
/// showed the truth.
///
/// Letting Riverpod do the switching instead — watch this, return a fresh stream
/// from the dependent query — cancels the old subscription properly.
@riverpod
Stream<List<Habit>> activeHabits(Ref ref) =>
    ref.watch(habitRepositoryProvider).watchActive();

/// The home screen's data, as one stream.
///
/// One subscription rather than one per habit: the list, every habit's history and
/// the selected day are read once, and any write re-emits. That is what removes the
/// usual "refresh after action" bug class — the screen follows the database instead
/// of chasing it.
@riverpod
Stream<DayAgenda> dayAgenda(Ref ref) {
  final TodayState holder = ref.watch(todayHolderProvider);
  final Day day = holder.selectedDay;
  final Day today = ref.watch(todayProvider);
  final DayLogRepository logs = ref.watch(dayLogRepositoryProvider);

  // Read through whichever is later. Only the *evaluation* is pinned to the
  // selected day; the data has to reach today or stepping back a few days makes
  // the later days look like nothing ever happened.
  final Day historyEnd = day.isAfter(today) ? day : today;

  final List<Habit>? active = ref.watch(activeHabitsProvider).value;
  if (active == null) {
    // Still loading the habit list. Yielding nothing keeps this provider in its
    // loading state instead of claiming the day is empty.
    return const Stream<DayAgenda>.empty();
  }
  if (active.isEmpty) {
    return Stream<DayAgenda>.value(DayAgenda.empty(day));
  }

  final Day from = active
      .map((Habit habit) => habit.startDay)
      .reduce((Day a, Day b) => a.isBefore(b) ? a : b);

  return logs
      .watchRangeForHabits(
        habitIds: active.map((Habit habit) => habit.id).toList(growable: false),
        from: from,
        to: historyEnd,
      )
      .map(
        (Map<String, Map<Day, DayLog>> byHabit) =>
            const DayAgendaBuilder().build(
              habits: active,
              logsByHabit: byHabit,
              day: day,
              historyEnd: historyEnd,
            ),
      );
}

/// The habits the list is currently showing.
///
/// Filtering lives here rather than in the widget so the "Due (3)" count and the
/// rows it describes can never disagree — both come from the same list.
@riverpod
List<HabitDayEntry> visibleEntries(Ref ref) {
  final HabitFilter filter = ref.watch(todayHolderProvider).filter;
  final DayAgenda? agenda = ref.watch(dayAgendaProvider).value;

  // Still loading, or failed: no rows. The screen renders its own loading and
  // error states from `dayAgendaProvider`; this provider only answers "which
  // entries", never "why is it empty".
  if (agenda == null) {
    return const <HabitDayEntry>[];
  }

  return switch (filter) {
    HabitFilter.all => agenda.entries,
    HabitFilter.due => agenda.pending,
  };
}

/// How many entries the "Due" filter would show, for its badge.
@riverpod
int dueCount(Ref ref) => ref.watch(dayAgendaProvider).value?.pendingCount ?? 0;
