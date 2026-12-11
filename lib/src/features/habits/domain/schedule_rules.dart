import '../../../shared/models/day.dart';
import './habit.dart';
import './habit_schedule.dart';

/// The default week start: Monday, matching ISO weekday numbering.
const int kDefaultWeekStartDay = DateTime.monday;

/// How far through a flexible quota a day is.
///
/// Carries the period bounds as well as the count, because "2 of 3 this week"
/// and "2 of 3 all month" are different pressures and the UI has to say which.
final class QuotaProgress {
  const QuotaProgress({
    required this.completed,
    required this.target,
    required this.periodStart,
    required this.periodEnd,
    required this.day,
  });

  final int completed;
  final int target;
  final Day periodStart;
  final Day periodEnd;
  final Day day;

  bool get isMet => completed >= target;

  /// Still-needed completions, never negative.
  int get remaining => completed >= target ? 0 : target - completed;

  /// Days left in the period after today, inclusive of today.
  int get daysRemainingInPeriod => periodEnd.daysSince(day) + 1;

  /// True when the remaining quota can no longer fit in the remaining days.
  /// The UI uses this to turn the row into a warning without a second query.
  bool get isAtRisk =>
      !isMet && remaining > daysRemainingInPeriod;
}

/// Every question the rest of the app asks about *when* a habit happens.
///
/// Pure functions over a day, a habit and its logs. No clock, no database, no
/// widget tree — which is what lets the same code answer for the heatmap, the
/// notification scheduler and a headless widget callback.
abstract final class ScheduleRules {
  /// Whether [day] is an obligatory day for [schedule].
  ///
  /// A [QuotaSchedule] answers `false`: no single day is obligatory, any day
  /// can serve. Ask [needsAttentionOn] instead for "is anything still owed".
  static bool isScheduledOn(HabitSchedule schedule, Day day) =>
      switch (schedule) {
        EverydaySchedule() => true,
        WeekdaySchedule(:final Set<int> weekdays) =>
          weekdays.contains(day.weekday),
        MonthDaySchedule(:final Set<int> monthDays) =>
          monthDays.contains(day.day),
        QuotaSchedule() => false,
      };

  /// How far back a day can be checked in retrospect.
  ///
  /// A year, matching the home screen's history window: far more than anyone
  /// back-fills, and it bounds every read that keys off it.
  static const int backfillWindowDays = 365;

  /// The earliest day that can be checked for [habit], as of [today].
  ///
  /// The earlier of the habit's start day and the back-fill window — so a
  /// habit created today can be checked on days before it existed (checking
  /// one re-bases the habit to that day), while a years-old habit cannot be
  /// checked before it began. Both the detail screen's day picker and its
  /// history query take their bound from here, so a pickable day is always a
  /// loaded day.
  static Day earliestCheckableDay({required Habit habit, required Day today}) {
    final Day windowStart = today.addDays(-backfillWindowDays);
    return habit.startDay.isBefore(windowStart)
        ? habit.startDay
        : windowStart;
  }

  /// Whether [day] participates when walking a habit's history.
  ///
  /// True for an obligatory day, and true for every day of a quit habit (a
  /// slip on any day counts) or a flexible quota (any day may serve it).
  static bool countsForHistory(Habit habit, Day day) {
    if (habit.isQuit || habit.schedule is QuotaSchedule) {
      return true;
    }
    return isScheduledOn(habit.schedule, day);
  }

  /// Whether [habit] still wants something from the user on [day].
  ///
  /// A quit habit never does: its days are clean by default and the user only
  /// ever reports a slip. Returning `false` here is what lets the home screen
  /// stop nagging about something the user is already succeeding at.
  static bool needsAttentionOn({
    required Habit habit,
    required Day day,
    required Map<Day, DayLog> logs,
    int weekStartDay = kDefaultWeekStartDay,
  }) {
    if (habit.isQuit || day.isBefore(habit.startDay)) {
      return false;
    }
    final HabitSchedule schedule = habit.schedule;
    if (schedule is QuotaSchedule) {
      return !quotaProgress(
        habit: habit,
        schedule: schedule,
        day: day,
        logs: logs,
        weekStartDay: weekStartDay,
      ).isMet;
    }
    return isScheduledOn(schedule, day) && !habit.isSatisfiedBy(logs[day]);
  }

  /// Progress towards a flexible quota for the period containing [day].
  static QuotaProgress quotaProgress({
    required Habit habit,
    required QuotaSchedule schedule,
    required Day day,
    required Map<Day, DayLog> logs,
    int weekStartDay = kDefaultWeekStartDay,
  }) {
    final (Day start, Day end) = periodFor(
      schedule,
      day,
      weekStartDay: weekStartDay,
    );
    int completed = 0;
    Day cursor = start;
    while (!cursor.isAfter(end)) {
      if (habit.isSatisfiedBy(logs[cursor])) {
        completed++;
      }
      cursor = cursor.next;
    }
    return QuotaProgress(
      completed: completed,
      target: schedule.target,
      periodStart: start,
      periodEnd: end,
      day: day,
    );
  }

  /// The first and last day of the period containing [day] for [schedule].
  ///
  /// Non-quota schedules have no period of their own; the enclosing week or
  /// month is returned so callers always get a valid range.
  static (Day, Day) periodFor(
    HabitSchedule schedule,
    Day day, {
    int weekStartDay = kDefaultWeekStartDay,
  }) {
    final bool useMonth = switch (schedule) {
      QuotaSchedule(:final PeriodUnit unit) => unit == PeriodUnit.month,
      _ => false,
    };
    if (useMonth) {
      return (day.startOfMonth, day.endOfMonth);
    }
    final Day start = day.startOfWeek(weekStartDay);
    return (start, start.addDays(6));
  }
}
