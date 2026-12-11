import './achievement.dart';
import './habit.dart';
import './habit_score.dart';
import './schedule_rules.dart';
import './streak.dart';
import '../../../shared/models/day.dart';

/// Everything the app knows about one habit on one day.
///
/// A single value object rather than a bag of lookups, so a row can be rendered
/// without touching the database again — and so a widget cannot accidentally
/// show a streak from one day next to a score from another.
final class HabitDayEntry {
  const HabitDayEntry({
    required this.habit,
    required this.day,
    required this.log,
    required this.history,
    required this.historyEnd,
    required this.isScheduled,
    required this.needsAttention,
    required this.isSatisfied,
    required this.streak,
    required this.score,
    required this.quotaProgress,
    required this.nextAchievement,
    required this.daysToNextAchievement,
  });

  final Habit habit;
  final Day day;

  /// Null when nothing was recorded — the common case, not an error.
  final DayLog? log;

  /// This habit's whole history, from its start day through [historyEnd].
  ///
  /// Carried on the entry so a heat grid can be drawn without a second query:
  /// the entry already came from a read that covered exactly this range.
  ///
  /// Note this normally reaches **past** [day]. The entry is evaluated *as of*
  /// [day], but browsing backwards must not erase what happened afterwards — go
  /// back to the 7th and the 10th still has to show what you did on the 10th.
  final Map<Day, DayLog> history;

  /// The last day [history] covers. Usually today, even when [day] is earlier.
  ///
  /// The heat grid ends here rather than at [day], so looking at a past day shows
  /// the habit's real recent history instead of a grid that appears to stop.
  final Day historyEnd;

  /// Whether this day is obligatory for the habit's schedule.
  final bool isScheduled;

  /// Whether the habit still wants something from the user today.
  final bool needsAttention;

  /// Whether the day's target was met.
  final bool isSatisfied;

  final StreakResult streak;

  /// The habit's overall score, anchored at [historyEnd] — the same value
  /// whichever day is being viewed. Deliberately unlike [streak] and
  /// [isSatisfied], which describe [day] itself.
  ///
  /// Null for a flexible quota, which is scored per period rather than per day.
  final HabitScore? score;

  /// Set only for a flexible quota.
  final QuotaProgress? quotaProgress;

  final Achievement? nextAchievement;
  final int? daysToNextAchievement;

  bool get isQuit => habit.isQuit;

  /// Whether this entry counts towards the day's completion rate.
  ///
  /// A quit habit does not: its days are satisfied by default, so including it
  /// would report a day with no effort as complete.
  bool get countsTowardsDay => !isQuit && (isScheduled || quotaProgress != null);

  /// Progress towards a count goal, for the ring or bar on a row.
  double? get countProgress {
    if (habit.tracking != TrackingType.count) {
      return null;
    }
    final int? goal = habit.countGoalFor(log);
    if (goal == null || goal <= 0) {
      return null;
    }
    return ((log?.count ?? 0) / goal).clamp(0.0, 1.0);
  }

  /// How many checklist items are ticked, and how many there are.
  ({int done, int total})? get checklistProgress {
    if (habit.tracking != TrackingType.checklist) {
      return null;
    }
    final Set<String> done =
        log?.doneChecklistItemIds ?? const <String>{};
    return (
      done: habit.checklistItemIds.where(done.contains).length,
      total: habit.checklistItemIds.length,
    );
  }
}

/// One day, for every active habit.
///
/// The unit the home screen renders. Built once per change rather than the
/// screen asking five questions per row.
final class DayAgenda {
  const DayAgenda({required this.day, required this.entries});

  /// A day with no habits yet — a designed empty state, not an error.
  factory DayAgenda.empty(Day day) =>
      DayAgenda(day: day, entries: const <HabitDayEntry>[]);

  final Day day;
  final List<HabitDayEntry> entries;

  bool get isEmpty => entries.isEmpty;

  /// Habits still wanting something today, in display order.
  List<HabitDayEntry> get pending => entries
      .where((HabitDayEntry entry) => entry.needsAttention)
      .toList(growable: false);

  /// How many habits still need action.
  int get pendingCount => pending.length;

  /// Entries that count towards today's rate.
  int get countedToday =>
      entries.where((HabitDayEntry entry) => entry.countsTowardsDay).length;

  /// Entries that count and are satisfied.
  int get completedToday => entries
      .where((HabitDayEntry e) => e.countsTowardsDay && e.isSatisfied)
      .length;

  /// Share of today's counted habits that are done, 0–1.
  ///
  /// Null when nothing is scheduled today, so the UI can show `—` rather than a
  /// misleading 0% on a rest day.
  double? get completionRate {
    final int counted = countedToday;
    if (counted == 0) {
      return null;
    }
    return completedToday / counted;
  }

  /// The headline number: the mean of the habits that have a score.
  ///
  /// Each habit's score is anchored at its history end (see
  /// [HabitDayEntry.score]), so this overall number is general too: it does
  /// not change as the user browses between days. Quota habits are excluded
  /// because they carry no day-level score. Null when no habit can be scored
  /// yet, which is a real state on the first day.
  int? get overallScore {
    final List<int> values = entries
        .map((HabitDayEntry entry) => entry.score?.value)
        .whereType<int>()
        .toList(growable: false);
    if (values.isEmpty) {
      return null;
    }
    final int total = values.fold(0, (int sum, int value) => sum + value);
    return (total / values.length).round();
  }
}
