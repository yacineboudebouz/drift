import '../../../shared/models/day.dart';

/// What the list is filtered to.
///
/// Two options, not a filter language: "everything" and "only what still needs
/// me" are the two questions people actually have about a habit list.
enum HabitFilter { all, due }

/// The home screen's own state.
///
/// Deliberately tiny. The selected day and the filter are the only things the
/// user controls here; everything else on screen is derived from the database
/// and must not be duplicated into a state shape, where it could go stale.
final class TodayState {
  const TodayState({required this.selectedDay, this.filter = HabitFilter.all});

  /// The day being viewed. Not necessarily today — the ring selector lets the
  /// user go back and back-fill.
  final Day selectedDay;

  final HabitFilter filter;

  TodayState copyWith({Day? selectedDay, HabitFilter? filter}) => TodayState(
    selectedDay: selectedDay ?? this.selectedDay,
    filter: filter ?? this.filter,
  );
}
