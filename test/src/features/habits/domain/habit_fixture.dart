import 'package:drift_app/src/features/habits/domain/domain.dart';

/// Builders shared by the habits domain tests.
///
/// A habit has fourteen fields and no two tests care about the same six, so the
/// fixture takes only what a test is actually asserting and defaults the rest to
/// a plain everyday tick habit starting on a fixed day.
Habit aHabit({
  String id = 'h1',
  String title = 'Test habit',
  HabitType type = HabitType.build,
  TrackingType tracking = TrackingType.tick,
  HabitSchedule schedule = const EverydaySchedule(),
  Day? startDay,
  int? countGoal,
  List<String> checklistItemIds = const <String>[],
  bool isArchived = false,
}) {
  return Habit(
    id: id,
    title: title,
    type: type,
    tracking: tracking,
    schedule: schedule,
    hue: 142,
    startDay: startDay ?? const Day(2026, 1, 1),
    countGoal: countGoal,
    checklistItemIds: checklistItemIds,
    isArchived: isArchived,
  );
}

/// A ticked day.
const DayLog ticked = DayLog(isCompleted: true);

/// A day with a recorded slip.
const DayLog slipped = DayLog(isSlip: true);

/// Builds a sparse log map from day/log pairs.
Map<Day, DayLog> logsOf(Map<Day, DayLog> entries) =>
    Map<Day, DayLog>.unmodifiable(entries);

/// Every day from [from] to [to] inclusive, marked with [log].
Map<Day, DayLog> everyDay(Day from, Day to, DayLog log) {
  final Map<Day, DayLog> result = <Day, DayLog>{};
  Day cursor = from;
  while (!cursor.isAfter(to)) {
    result[cursor] = log;
    cursor = cursor.next;
  }
  return result;
}
