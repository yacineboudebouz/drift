import '../../../shared/models/day.dart';
import './habit.dart';
import './habit_schedule.dart';
import './schedule_rules.dart';

/// A habit's strength, 0–100, as of one day.
final class HabitScore {
  const HabitScore({
    required this.value,
    required this.consideredDays,
    required this.satisfiedDays,
  });

  /// The score itself.
  final int value;

  /// How many days the score was computed from.
  final int consideredDays;

  /// How many of those days were satisfied.
  final int satisfiedDays;

  static const HabitScore zero = HabitScore(
    value: 0,
    consideredDays: 0,
    satisfiedDays: 0,
  );
}

/// The score — deliberately not a streak.
///
/// A streak answers "how long since I last broke it", which is a brittle,
/// all-or-nothing number: one bad Tuesday erases four months. The score answers
/// "how strong is this right now", and it is built so that it behaves the way
/// the product promises:
///
/// * **It grows fast at first.** The denominator counts only days the habit has
///   actually existed for (capped at 30), so a new habit's number moves a lot.
/// * **It needs steady effort to keep rising.** Once thirty days of history
///   exist the denominator saturates, and each further day is worth less — so
///   the score becomes hard to move, which is the point.
/// * **Missing days lower it, and it recovers quickly.** Recent days carry more
///   weight than distant ones ([decay] = 0.90 per counted day), so getting back
///   on track pulls the number up within days instead of weeks.
/// * **Days that do not count are excluded from both sides.** A Mon/Wed/Fri
///   habit is not punished for Tuesday and rewarded for nothing.
///
/// `value = round(100 * Σ hit·w / Σ w)`, where `w = decay^i` over the most
/// recent counted day (`i = 0`) backwards.
abstract final class ScoreRules {
  /// How many counted days the window holds once the habit is old enough.
  static const int windowDays = 30;

  /// Weight multiplier per counted day going backwards.
  ///
  /// 0.90 rather than 0.95 on purpose: at 0.95 a single missed day after a long
  /// run costs ~10 points and takes two weeks to earn back, which reads as
  /// punishment. At 0.90 the same miss costs less and recovers in days.
  static const double decay = 0.90;

  /// Computes the score, or `null` when day-level scoring does not apply.
  ///
  /// A flexible quota — "3 times a week" — has no obligatory days, so a
  /// day-based denominator would report a perfectly-kept habit as ~43%. Rather
  /// than publish a number that is wrong by construction, this returns `null`
  /// and the UI shows `—`. Quota habits are scored per period, which ships with
  /// period streaks.
  static HabitScore? compute({
    required Habit habit,
    required Map<Day, DayLog> logs,
    required Day today,
  }) {
    if (!habit.isQuit && habit.schedule is QuotaSchedule) {
      return null;
    }

    double weight = 1;
    double weightedHits = 0;
    double weightedTotal = 0;
    int considered = 0;
    int satisfied = 0;

    Day cursor = today;
    while (considered < windowDays && !cursor.isBefore(habit.startDay)) {
      if (ScheduleRules.countsForHistory(habit, cursor)) {
        considered++;
        weightedTotal += weight;
        if (habit.isSatisfiedBy(logs[cursor])) {
          weightedHits += weight;
          satisfied++;
        }
        weight *= decay;
      }
      cursor = cursor.previous;
    }

    if (weightedTotal == 0) {
      return null;
    }

    return HabitScore(
      value: (weightedHits / weightedTotal * 100).round().clamp(0, 100).toInt(),
      consideredDays: considered,
      satisfiedDays: satisfied,
    );
  }
}
