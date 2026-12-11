import '../../../shared/models/day.dart';
import './habit_schedule.dart';

/// Whether the user is trying to *start* something or *stop* something.
///
/// This is not a label. A quit habit inverts the day model — every day is
/// clean until the user marks a slip — and inverts the streak rule. It is the
/// single most important distinction in the domain.
enum HabitType { build, quit }

/// How a single day is recorded.
enum TrackingType {
  /// Tap once. The day is done or it is not.
  tick,

  /// A running total against an optional daily goal.
  count,

  /// Every item on the habit's checklist must be ticked.
  checklist,
}

/// A habit, as the domain understands it.
///
/// Deliberately free of persistence concerns: no `id` type from a database, no
/// timestamps the rules do not need. The data layer maps its row onto this.
final class Habit {
  const Habit({
    required this.id,
    required this.title,
    required this.type,
    required this.tracking,
    required this.schedule,
    required this.hue,
    required this.startDay,
    this.description = '',
    this.iconIndex = 0,
    this.categoryId,
    this.reminderMinuteOfDay,
    this.countGoal,
    this.countUnit = '',
    this.countStep = 1,
    this.checklistItemIds = const <String>[],
    this.isArchived = false,
    this.showStreaksOnTimeline = true,
  });

  /// Stable identity. A string so the domain does not inherit the database's
  /// choice of key.
  final String id;

  final String title;
  final String description;
  final HabitType type;
  final TrackingType tracking;
  final HabitSchedule schedule;

  /// Hue in degrees. The four-step colour ramp is *derived* from this — storing
  /// a colour would duplicate the design system inside the database.
  final double hue;

  /// Index into the bundled habit icon font.
  final int iconIndex;

  final String? categoryId;

  /// Daily reminder time, in minutes from local midnight. Null means off.
  ///
  /// A minute count rather than a `TimeOfDay` or a `DateTime`: it survives a
  /// timezone change, needs no date to be meaningful, and is one integer to store.
  final int? reminderMinuteOfDay;

  /// The first day this habit counts from. Days before it never break a streak
  /// and never count as due.
  final Day startDay;

  /// Daily goal for [TrackingType.count]. Null or non-positive means "any
  /// amount above zero completes the day".
  final int? countGoal;

  /// Free-text unit for a count habit — "pages", "km", "minutes".
  final String countUnit;

  /// How much one tap adds for [TrackingType.count].
  final int countStep;

  /// The checklist for [TrackingType.checklist], in display order.
  final List<String> checklistItemIds;

  final bool isArchived;
  final bool showStreaksOnTimeline;

  bool get isQuit => type == HabitType.quit;

  /// This habit, re-based to start no later than its earliest record.
  ///
  /// The start day says when the habit began, and every rule keys off it — but a log is proof it
  /// existed. Without this, back-filling a day that precedes the start day wrote a record that
  /// streaks, scores and the week ring all ignored: the row said done and everything else said
  /// the habit was not alive yet.
  Habit startingFromEarliest(Map<Day, DayLog> logs) {
    Day earliest = startDay;
    for (final Day day in logs.keys) {
      if (day.isBefore(earliest)) {
        earliest = day;
      }
    }
    if (earliest == startDay) {
      return this;
    }
    return Habit(
      id: id,
      title: title,
      description: description,
      type: type,
      tracking: tracking,
      schedule: schedule,
      hue: hue,
      iconIndex: iconIndex,
      categoryId: categoryId,
      reminderMinuteOfDay: reminderMinuteOfDay,
      startDay: earliest,
      countGoal: countGoal,
      countUnit: countUnit,
      countStep: countStep,
      checklistItemIds: checklistItemIds,
      isArchived: isArchived,
      showStreaksOnTimeline: showStreaksOnTimeline,
    );
  }

  /// Whether [log] means this habit was satisfied on that day.
  ///
  /// A quit habit is satisfied by *absence* of evidence: a missing log is a
  /// clean day, and only an explicit slip breaks it. Every other tracking type
  /// is satisfied by evidence of completion.
  bool isSatisfiedBy(DayLog? log) {
    if (isQuit) {
      return log == null || !log.isSlip;
    }
    if (log == null) {
      return false;
    }
    return switch (tracking) {
      TrackingType.tick => log.isCompleted,
      TrackingType.count => _goalMet(log.count),
      TrackingType.checklist => _checklistComplete(log),
    };
  }

  /// Progress towards the daily goal, for the count UI. Null when the habit is
  /// not counted.
  int? countGoalFor(DayLog? log) {
    if (tracking != TrackingType.count) {
      return null;
    }
    final int? goal = countGoal;
    if (goal == null || goal <= 0) {
      return null;
    }
    return goal;
  }

  bool _goalMet(int count) {
    final int? goal = countGoal;
    if (goal == null || goal <= 0) {
      return count > 0;
    }
    return count >= goal;
  }

  bool _checklistComplete(DayLog log) {
    if (checklistItemIds.isEmpty) {
      return false;
    }
    return checklistItemIds.every(log.doneChecklistItemIds.contains);
  }
}

/// One day's record for one habit.
///
/// Sparse: a day with no activity has no log at all. That is what keeps a
/// year of history cheap, and why the heatmap can render without a query per
/// cell.
final class DayLog {
  const DayLog({
    this.isCompleted = false,
    this.count = 0,
    this.doneChecklistItemIds = const <String>{},
    this.isSlip = false,
  });

  /// Set by [TrackingType.tick].
  final bool isCompleted;

  /// Running total for [TrackingType.count].
  final int count;

  /// Ticked checklist items for [TrackingType.checklist].
  final Set<String> doneChecklistItemIds;

  /// Set by a quit habit when the user marks a slip. Undoable, which is why it
  /// is a flag rather than a deletion.
  final bool isSlip;

  bool get isEmpty =>
      !isCompleted && count == 0 && doneChecklistItemIds.isEmpty && !isSlip;
}
