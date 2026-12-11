import '../../../shared/models/day.dart';
import './habit.dart';
import './schedule_rules.dart';

/// A habit's streaks, as of one day.
final class StreakResult {
  const StreakResult({required this.current, required this.best});

  /// The run that is still alive. Zero when the most recent counted day was
  /// missed.
  final int current;

  /// The longest run this habit has ever had.
  final int best;

  /// True when there is a live run to celebrate.
  bool get isActive => current > 0;

  static const StreakResult none = StreakResult(current: 0, best: 0);
}

/// Streak arithmetic.
///
/// One algorithm for all three habit shapes, because the differences are
/// entirely in two predicates — which days *count*, and which days are
/// *satisfied*:
///
/// | Habit            | counts        | satisfied                  |
/// |------------------|---------------|----------------------------|
/// | build, fixed     | scheduled day | log meets the tracking goal |
/// | build, quota     | every day     | log meets the tracking goal |
/// | quit             | every day     | no slip recorded            |
///
/// Two rules make the number behave the way users expect:
///
/// 1. **Days that do not count are skipped**, not treated as misses. A
///    Mon/Wed/Fri habit does not lose a 40-day streak on a Tuesday.
/// 2. **Today is a grace day for build habits.** If today counts and is not
///    finished yet, the streak is measured from yesterday — opening the app in
///    the morning must not read as a broken streak.
///
/// Grace applies only where the state is *ambiguous*. A quit habit reporting a
/// slip today is not unfinished, it is a decision, so that ends the run
/// immediately.
abstract final class StreakRules {
  /// Computes both streaks for [habit] as of [today].
  ///
  /// [logs] is the sparse day map; a missing entry means "nothing recorded".
  static StreakResult compute({
    required Habit habit,
    required Map<Day, DayLog> logs,
    required Day today,
  }) {
    if (today.isBefore(habit.startDay)) {
      return StreakResult.none;
    }

    final int best = _bestStreak(habit: habit, logs: logs, today: today);
    final int current = _currentStreak(
      habit: habit,
      logs: logs,
      today: today,
    );

    return StreakResult(current: current, best: best < current ? current : best);
  }

  /// Whether [day] participates in the streak walk.
  static bool countsForStreak(Habit habit, Day day) =>
      ScheduleRules.countsForHistory(habit, day);

  static int _currentStreak({
    required Habit habit,
    required Map<Day, DayLog> logs,
    required Day today,
  }) {
    Day cursor = today;

    // The grace day: an unfinished today does not end a run, it just does not
    // extend it. Only for build habits — a quit habit's slip is explicit.
    if (!habit.isQuit &&
        countsForStreak(habit, today) &&
        !habit.isSatisfiedBy(logs[today])) {
      cursor = today.previous;
    }
    int run = 0;
    while (!cursor.isBefore(habit.startDay)) {
      if (!countsForStreak(habit, cursor)) {
        cursor = cursor.previous;
        continue;
      }
      if (!habit.isSatisfiedBy(logs[cursor])) {
        break;
      }
      run++;
      cursor = cursor.previous;
    }
    return run;
  }

  static int _bestStreak({
    required Habit habit,
    required Map<Day, DayLog> logs,
    required Day today,
  }) {
    int best = 0;
    int run = 0;
    Day cursor = habit.startDay;
    while (!cursor.isAfter(today)) {
      if (countsForStreak(habit, cursor)) {
        if (habit.isSatisfiedBy(logs[cursor])) {
          run++;
          if (run > best) {
            best = run;
          }
        } else {
          run = 0;
        }
      }
      cursor = cursor.next;
    }
    return best;
  }
}
