import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../providers/today_provider.dart';
import '../../data/repositories/habit_repository.dart';
import '../../data/providers/habit_repository_providers.dart';
import '../../domain/domain.dart';

part 'habit_detail_provider.g.dart';

/// One habit, following later changes.
///
/// Its own provider for the same reason [activeHabits] exists: the detail stream
/// depends on the habit, and chaining them with `asyncExpand` would queue every
/// update behind a log stream that never completes — an edit would never appear.
@riverpod
Stream<Habit?> habitById(Ref ref, String habitId) =>
    ref.watch(habitRepositoryProvider).watchById(habitId);

/// One habit, evaluated as of today, with its whole history.
///
/// Separate from `dayAgendaProvider` on purpose: the agenda is pinned to whatever
/// day the home screen is showing, whereas a detail screen is always about the
/// habit right now — browsing last Tuesday on the list must not change what the
/// detail screen reports.
///
/// Emits null when the habit no longer exists, which is a real state: it can be
/// deleted from another screen while this one is open.
@riverpod
Stream<HabitDayEntry?> habitDetail(Ref ref, String habitId) {
  final AsyncValue<Habit?> habitAsync = ref.watch(
    habitByIdProvider(habitId),
  );
  final Day today = ref.watch(todayProvider);
  final DayLogRepository logs = ref.watch(dayLogRepositoryProvider);

  if (habitAsync.isLoading && !habitAsync.hasValue) {
    // Not "missing" yet — just not loaded. Yielding nothing keeps the screen in
    // its loading state rather than flashing the not-found panel.
    return const Stream<HabitDayEntry?>.empty();
  }

  final Habit? habit = habitAsync.value;
  if (habit == null) {
    return Stream<HabitDayEntry?>.value(null);
  }

  // From the earliest checkable day, not the start day: the detail screen can
  // check days before the habit started, and those days' logs must be in the
  // loaded history for the check to stick when the stream re-emits.
  final Day from = ScheduleRules.earliestCheckableDay(
    habit: habit,
    today: today,
  );

  return logs
      .watchRange(habitId: habitId, from: from, to: today)
      .map(
        (Map<Day, DayLog> history) => const DayAgendaBuilder().build(
          habits: <Habit>[habit],
          logsByHabit: <String, Map<Day, DayLog>>{habitId: history},
          day: today,
          historyEnd: today,
        ).entries.first,
      );
}
