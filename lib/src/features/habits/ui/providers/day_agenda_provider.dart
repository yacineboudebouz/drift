import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../domain/domain.dart';
import '../state/today_holder.dart';
import '../state/today_state.dart';
import 'habit_history_provider.dart';

part 'day_agenda_provider.g.dart';

/// The selected day, evaluated from history that is already loaded.
///
/// **Synchronous, and that is the point.** Switching days used to rebuild an async query, so
/// every tap showed a skeleton before the new day appeared. Here the history is loaded once by
/// [habitHistoryProvider] and re-evaluating a single day is pure arithmetic over data already in
/// memory — instant, with no loading state of its own.
///
/// Null means the history has not loaded yet; the screen shows its skeleton from
/// `habitHistoryProvider` rather than from here.
@riverpod
DayAgenda? dayAgenda(Ref ref) {
  final HabitHistory? history = ref.watch(habitHistoryProvider).value;
  if (history == null) {
    return null;
  }

  final TodayState holder = ref.watch(todayHolderProvider);
  return const DayAgendaBuilder().build(
    habits: history.habits,
    logsByHabit: history.logsByHabit,
    day: holder.selectedDay,
    historyEnd: history.historyEnd,
  );
}

/// The habits the list is currently showing.
///
/// Filtering lives here rather than in the widget so the "Due (3)" count and the rows it
/// describes can never disagree — both come from the same list.
@riverpod
List<HabitDayEntry> visibleEntries(Ref ref) {
  final HabitFilter filter = ref.watch(todayHolderProvider).filter;
  final DayAgenda? agenda = ref.watch(dayAgendaProvider);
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
int dueCount(Ref ref) => ref.watch(dayAgendaProvider)?.pendingCount ?? 0;

/// The overall score for the selected day, for the header pill.
@riverpod
int? dayScore(Ref ref) => ref.watch(dayAgendaProvider)?.overallScore;

/// Whether anything is loaded at all — the one thing that should show a skeleton.
@riverpod
bool isFirstLoad(Ref ref) =>
    ref.watch(habitHistoryProvider).isLoading &&
    !ref.watch(habitHistoryProvider).hasValue;

/// The last day that can be selected: today.
///
/// A habit tracker asking whether you did something tomorrow is not a question; a future day was
/// selectable and would accept a tick, which then looked like lost data.
@riverpod
Day lastSelectableDay(Ref ref) => ref.watch(dayAgendaProvider)?.day ?? _today(ref);

Day _today(Ref ref) =>
    ref.read(habitHistoryProvider).value?.historyEnd ?? Day.of(DateTime.now());
