import '../../../shared/models/day.dart';
import './achievement.dart';
import './day_agenda.dart';
import './habit.dart';
import './habit_schedule.dart';
import './habit_score.dart';
import './schedule_rules.dart';
import './streak.dart';

/// Assembles one day for a list of habits.
///
/// The single place the per-habit rules are run. Everything it needs arrives as
/// arguments — no clock, no repository, no widget tree — so the whole home
/// screen's behaviour is reproducible in a test from three literals.
final class DayAgendaBuilder {
  const DayAgendaBuilder({this.weekStartDay = kDefaultWeekStartDay});

  /// Which weekday a week starts on, for quota periods.
  final int weekStartDay;

  /// Builds the agenda for [day].
  ///
  /// [logsByHabit] must cover at least each habit's entire history **up to
  /// [historyEnd]** — streaks walk backwards to the habit's start day, so a
  /// shortened window would silently report a shorter streak than the user
  /// earned, and anything after [day] would vanish the moment the user browsed
  /// backwards.
  ///
  /// [day] is the day being *evaluated*; [historyEnd] is how far the data
  /// reaches. They are usually different: you can look at last Tuesday while the
  /// history runs to today.
  DayAgenda build({
    required List<Habit> habits,
    required Map<String, Map<Day, DayLog>> logsByHabit,
    required Day day,
    Day? historyEnd,
  }) {
    final Day through = historyEnd ?? day;
    final List<HabitDayEntry> entries = <HabitDayEntry>[];
    for (final Habit habit in habits) {
      entries.add(
        _entryFor(
          habit,
          logsByHabit[habit.id] ?? const <Day, DayLog>{},
          day,
          through,
        ),
      );
    }
    return DayAgenda(day: day, entries: entries);
  }

  HabitDayEntry _entryFor(
    Habit habit,
    Map<Day, DayLog> logs,
    Day day,
    Day historyEnd,
  ) {
    // Re-based first: a record before the start day proves the habit was alive then, and every
    // rule below (streaks, score, the week ring) takes its window from the start day.
    habit = habit.startingFromEarliest(logs);
    final DayLog? log = logs[day];
    final StreakResult streak = StreakRules.compute(
      habit: habit,
      logs: logs,
      today: day,
    );
    final HabitSchedule schedule = habit.schedule;

    return HabitDayEntry(
      habit: habit,
      day: day,
      log: log,
      history: logs,
      historyEnd: historyEnd,
      isScheduled: !habit.isQuit && ScheduleRules.isScheduledOn(schedule, day),
      needsAttention: ScheduleRules.needsAttentionOn(
        habit: habit,
        day: day,
        logs: logs,
        weekStartDay: weekStartDay,
      ),
      isSatisfied: habit.isSatisfiedBy(log),
      streak: streak,
      score: ScoreRules.compute(habit: habit, logs: logs, today: day),
      quotaProgress: schedule is QuotaSchedule
          ? ScheduleRules.quotaProgress(
              habit: habit,
              schedule: schedule,
              day: day,
              logs: logs,
              weekStartDay: weekStartDay,
            )
          : null,
      nextAchievement: AchievementRules.nextAfter(streak.best),
      daysToNextAchievement: AchievementRules.daysToNext(streak.best),
    );
  }
}
