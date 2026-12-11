import '../../../shared/models/day.dart';
import './habit.dart';
import './habit_score.dart';
import './schedule_rules.dart';
import './streak.dart';

/// One month's totals.
final class MonthTotal {
  const MonthTotal({
    required this.year,
    required this.month,
    required this.required,
    required this.completed,
  });

  final int year;
  final int month;

  /// Days the habit asked for something.
  final int required;

  /// Days it got it.
  final int completed;

  /// Null when the month asked for nothing, so the UI can omit it rather than
  /// drawing a 0% bar for a month the habit did not exist.
  double? get rate => required == 0 ? null : completed / required;
}

/// One unbroken run of counted, satisfied days.
///
/// Off-schedule days neither extend nor break a run — a Mon/Wed/Fri habit's
/// Tuesday is simply not part of the story, matching the streak rules.
final class StreakRange {
  const StreakRange({
    required this.start,
    required this.end,
    required this.days,
    required this.isCurrent,
  });

  final Day start;
  final Day end;

  /// Counted, satisfied days in the run (off-days excluded).
  final int days;

  /// True for the run the current streak is still living in.
  final bool isCurrent;
}

/// A habit's record, computed from its own history.
final class HabitStatistics {
  const HabitStatistics({
    required this.requiredDays,
    required this.completedDays,
    required this.bestWeekday,
    required this.bestWeekdayRate,
    required this.months,
    required this.currentStreak,
    required this.bestStreak,
    required this.slipDays,
    required this.weekdayRates,
    required this.scoreTrend,
  });

  /// Days the habit asked for something, since it started.
  final int requiredDays;

  /// Of those, the days it got it.
  final int completedDays;

  /// ISO weekday (1 = Monday) with the highest completion, or null when the habit
  /// has not run long enough for the answer to mean anything.
  final int? bestWeekday;

  final double? bestWeekdayRate;

  /// Oldest month first, for a left-to-right reading of progress.
  final List<MonthTotal> months;

  final int currentStreak;

  /// Best streak inside the built range — all-time when no range was given.
  final int bestStreak;

  /// Slips, for a quit habit. Zero for everything else.
  final int slipDays;

  /// Completion rate per ISO weekday, index 0 = Monday. Null where that weekday has too
  /// few samples to say anything.
  ///
  /// This is the answer to "when am I actually good at this", which a single overall
  /// percentage cannot give.
  final List<double?> weekdayRates;

  /// The score on each of the last [StatisticsRules.trendDays] days, oldest first.
  ///
  /// Only the days that can be scored, so a quota habit or a habit younger than a day
  /// produces an empty list rather than a flat line at zero.
  final List<({Day day, int score})> scoreTrend;

  double? get completionRate =>
      requiredDays == 0 ? null : completedDays / requiredDays;

  bool get isEmpty => requiredDays == 0;
}

/// Builds a habit's statistics.
///
/// One pass over the history, because every figure here is a different aggregate of
/// the same walk — and because recomputing per card on a statistics screen would be
/// six traversals of the same data.
abstract final class StatisticsRules {
  /// A weekday needs this many counted days before it can be called the best one.
  ///
  /// Without it, a habit that started on a Tuesday reports Tuesday as 100% and
  /// describes nothing.
  static const int minimumSamplesPerWeekday = 3;

  /// How many days of score history the trend shows.
  static const int trendDays = 14;

  /// Builds the record for `[from]..today` — or the habit's whole life when
  /// [from] is omitted. The current streak and score trend always describe
  /// the habit as of [today]; everything else (totals, weekday rates, month
  /// buckets, best streak) is bounded by the range.
  static HabitStatistics build({
    required Habit habit,
    required Map<Day, DayLog> history,
    required Day today,
    Day? from,
    int monthsBack = 6,
  }) {
    final List<int> requiredPerWeekday = List<int>.filled(8, 0);
    final List<int> completedPerWeekday = List<int>.filled(8, 0);
    final Map<String, ({int year, int month, int required, int completed})>
    buckets = <String, ({int year, int month, int required, int completed})>{};

    int requiredDays = 0;
    int completedDays = 0;
    int slipDays = 0;

    // The range never reaches back before the habit existed: a period that
    // starts earlier (the 1st of the month for a habit begun on the 9th)
    // would otherwise count phantom required days and drag every rate,
    // weekday average and completion total down with them.
    final Day rangeStart = from != null && from.isAfter(habit.startDay)
        ? from
        : habit.startDay;
    Day cursor = rangeStart;
    while (!cursor.isAfter(today)) {
      if (ScheduleRules.countsForHistory(habit, cursor)) {
        final DayLog? log = history[cursor];
        final bool satisfied = habit.isSatisfiedBy(log);
        requiredDays++;
        if (satisfied) {
          completedDays++;
        }
        if (habit.isQuit && (log?.isSlip ?? false)) {
          slipDays++;
        }

        requiredPerWeekday[cursor.weekday]++;
        if (satisfied) {
          completedPerWeekday[cursor.weekday]++;
        }

        final String key =
            '${cursor.year.toString().padLeft(4, '0')}-'
            '${cursor.month.toString().padLeft(2, '0')}';
        final ({int year, int month, int required, int completed}) bucket =
            buckets[key] ??
            (year: cursor.year, month: cursor.month, required: 0, completed: 0);
        buckets[key] = (
          year: bucket.year,
          month: bucket.month,
          required: bucket.required + 1,
          completed: bucket.completed + (satisfied ? 1 : 0),
        );
      }
      cursor = cursor.next;
    }

    int? bestWeekday;
    double? bestRate;
    for (int weekday = 1; weekday <= 7; weekday++) {
      final int required = requiredPerWeekday[weekday];
      if (required < minimumSamplesPerWeekday) {
        continue;
      }
      final double rate = completedPerWeekday[weekday] / required;
      if (bestRate == null || rate > bestRate) {
        bestRate = rate;
        bestWeekday = weekday;
      }
    }

    final List<MonthTotal> months =
        buckets.values
            .map(
              (({int year, int month, int required, int completed}) bucket) =>
                  MonthTotal(
                    year: bucket.year,
                    month: bucket.month,
                    required: bucket.required,
                    completed: bucket.completed,
                  ),
            )
            .toList()
          ..sort((MonthTotal a, MonthTotal b) {
            if (a.year != b.year) {
              return a.year.compareTo(b.year);
            }
            return a.month.compareTo(b.month);
          });

    // Per-weekday rates for every day with enough samples, so the screen can show all
    // seven rather than only the winner.
    final List<double?> weekdayRates = <double?>[
      for (int weekday = 1; weekday <= 7; weekday++)
        requiredPerWeekday[weekday] >= minimumSamplesPerWeekday
            ? completedPerWeekday[weekday] / requiredPerWeekday[weekday]
            : null,
    ];

    // Score on each of the recent days: the shape of the last two weeks, which no single
    // number can show.
    final List<({Day day, int score})> trend = <({Day day, int score})>[];
    for (int back = trendDays - 1; back >= 0; back--) {
      final Day day = today.addDays(-back);
      final HabitScore? score = ScoreRules.compute(
        habit: habit,
        logs: history,
        today: day,
      );
      if (score != null) {
        trend.add((day: day, score: score.value));
      }
    }

    final StreakResult streak = StreakRules.compute(
      habit: habit,
      logs: history,
      today: today,
    );
    // Best streak inside the range: score the same history against a habit
    // that began at the range start, so a run reaching back before it
    // cannot inflate the period's best.
    final int scopedBest = StreakRules.compute(
      habit: _startingAt(habit, rangeStart),
      logs: history,
      today: today,
    ).best;

    return HabitStatistics(
      requiredDays: requiredDays,
      completedDays: completedDays,
      bestWeekday: bestWeekday,
      bestWeekdayRate: bestRate,
      months: months.length > monthsBack
          ? months.sublist(months.length - monthsBack)
          : months,
      currentStreak: streak.current,
      bestStreak: scopedBest,
      slipDays: slipDays,
      weekdayRates: weekdayRates,
      scoreTrend: trend,
    );
  }

  /// Every unbroken run of counted, satisfied days, newest first.
  ///
  /// The final open run is marked [StreakRange.isCurrent] when its length
  /// is the live streak — including the grace-day case, where today is
  /// counted but not yet done and the run officially survives until
  /// tomorrow.
  static List<StreakRange> streakRanges({
    required Habit habit,
    required Map<Day, DayLog> history,
    required Day today,
  }) {
    final Habit scoped = habit.startingFromEarliest(history);
    final List<StreakRange> ranges = <StreakRange>[];
    Day? runStart;
    Day? runEnd;
    int runDays = 0;

    void closeRun() {
      if (runStart == null) {
        return;
      }
      ranges.add(
        StreakRange(
          start: runStart!,
          end: runEnd!,
          days: runDays,
          isCurrent: false,
        ),
      );
      runStart = null;
      runEnd = null;
      runDays = 0;
    }

    Day cursor = scoped.startDay;
    while (!cursor.isAfter(today)) {
      if (ScheduleRules.countsForHistory(scoped, cursor)) {
        if (scoped.isSatisfiedBy(history[cursor])) {
          runStart ??= cursor;
          runEnd = cursor;
          runDays++;
        } else {
          closeRun();
        }
      }
      cursor = cursor.next;
    }
    closeRun();

    if (ranges.isNotEmpty) {
      final int current = StreakRules.compute(
        habit: scoped,
        logs: history,
        today: today,
      ).current;
      final StreakRange last = ranges.last;
      if (current > 0 && last.days == current) {
        ranges[ranges.length - 1] = StreakRange(
          start: last.start,
          end: last.end,
          days: last.days,
          isCurrent: true,
        );
      }
    }

    return ranges.reversed.toList(growable: false);
  }

  /// This habit, as if it had begun on [start].
  static Habit _startingAt(Habit habit, Day start) => Habit(
    id: habit.id,
    title: habit.title,
    description: habit.description,
    type: habit.type,
    tracking: habit.tracking,
    schedule: habit.schedule,
    hue: habit.hue,
    iconIndex: habit.iconIndex,
    categoryId: habit.categoryId,
    reminderMinuteOfDay: habit.reminderMinuteOfDay,
    startDay: start,
    countGoal: habit.countGoal,
    countUnit: habit.countUnit,
    countStep: habit.countStep,
    checklistItemIds: habit.checklistItemIds,
    isArchived: habit.isArchived,
    showStreaksOnTimeline: habit.showStreaksOnTimeline,
  );
}
