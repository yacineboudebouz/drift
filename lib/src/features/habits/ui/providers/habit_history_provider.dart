import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../providers/today_provider.dart';
import '../../data/providers/habit_repository_providers.dart';
import '../../domain/domain.dart';

part 'habit_history_provider.g.dart';

/// Everything the home screen needs to draw any day: the habits, and their logs.
///
/// Deliberately **not** keyed on the selected day. This is the whole reason switching days used
/// to flash a skeleton: the agenda was one stream that watched the selected day, so every tap
/// tore the query down and rebuilt it.
///
/// The range is chosen once and never changes: a year before today through today. A year is far
/// more than a habit tracker can fill, so it bounds the read, and starting a year back is what
/// lets you back-fill a day that precedes the habit — which used to write fine and then be
/// invisible, because the query never looked that far back.
final class HabitHistory {
  const HabitHistory({
    required this.habits,
    required this.logsByHabit,
    required this.historyEnd,
  });

  final List<Habit> habits;
  final Map<String, Map<Day, DayLog>> logsByHabit;

  /// The last day loaded — today.
  final Day historyEnd;

  static const HabitHistory none = HabitHistory(
    habits: <Habit>[],
    logsByHabit: <String, Map<Day, DayLog>>{},
    historyEnd: Day(1970, 1, 1),
  );

  Map<Day, DayLog> logsFor(String habitId) =>
      logsByHabit[habitId] ?? const <Day, DayLog>{};
}

/// How far back the history is loaded.
///
/// A year covers any back-fill a person will actually do, and keeps the read bounded.
const int _backfillDays = 365;

/// The active habits, as a stream.
///
/// Its own provider, and **not** chained into [habitHistoryProvider] with `asyncExpand`: that
/// operator queues each outer event until the inner stream completes, and a Drift `watch()` never
/// completes — so archiving a habit would silently never reach the UI. Watching it from
/// [habitHistoryProvider] lets Riverpod cancel and replace the log subscription properly.
@riverpod
Stream<List<Habit>> activeHabits(Ref ref) =>
    ref.watch(habitRepositoryProvider).watchActive();

@riverpod
Stream<HabitHistory> habitHistory(Ref ref) {
  final Day today = ref.watch(todayProvider);
  final dayLogRepository = ref.watch(dayLogRepositoryProvider);
  final List<Habit>? active = ref.watch(activeHabitsProvider).value;

  // Still loading the habit list: emit nothing rather than claiming it is empty.
  if (active == null) {
    return const Stream<HabitHistory>.empty();
  }
  if (active.isEmpty) {
    return Stream<HabitHistory>.value(
      HabitHistory(
        habits: const <Habit>[],
        logsByHabit: const <String, Map<Day, DayLog>>{},
        historyEnd: today,
      ),
    );
  }

  // The earliest of the year window and the oldest habit start: a habit that began before the
  // window still needs its history, because streaks walk back to its first day.
  Day from = today.addDays(-_backfillDays);
  for (final Habit habit in active) {
    if (habit.startDay.isBefore(from)) {
      from = habit.startDay;
    }
  }

  return dayLogRepository
      .watchRangeForHabits(
        habitIds: active.map((Habit habit) => habit.id).toList(growable: false),
        from: from,
        to: today,
      )
      .map(
        (Map<String, Map<Day, DayLog>> logs) => HabitHistory(
          habits: active,
          logsByHabit: logs,
          historyEnd: today,
        ),
      );
}
