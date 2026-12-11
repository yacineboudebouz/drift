import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../domain/domain.dart';
import './habit_detail_provider.dart';

part 'statistics_provider.g.dart';

/// A habit's statistics, derived from the entry the detail screen already holds.
///
/// Derived rather than fetched: the history it needs is the history already loaded,
/// so there is no second query and no chance of the numbers disagreeing with the
/// streaks shown next to them.
@riverpod
HabitStatistics? habitStatistics(Ref ref, String habitId) {
  final HabitDayEntry? entry = ref.watch(habitDetailProvider(habitId)).value;
  if (entry == null) {
    return null;
  }
  return StatisticsRules.build(
    habit: entry.habit,
    history: entry.history,
    today: entry.day,
  );
}
