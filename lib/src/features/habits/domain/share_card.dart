import '../../../shared/models/day.dart';
import 'habit.dart';
import 'habit_schedule.dart';
import 'schedule_rules.dart';

/// What span a card covers.
enum ShareCardPeriod { month, year }

/// One habit's month, as a row of squares.
final class ShareCardRow {
  const ShareCardRow({
    required this.title,
    required this.hue,
    required this.intensities,
    required this.isQuit,
    required this.startWeekdayOffset,
  });

  final String title;
  final double hue;

  /// One entry per day of the month, index 0 = the 1st. Zero means nothing recorded.
  final List<double> intensities;

  final bool isQuit;

  /// ISO weekday of the 1st, so the squares can sit under the right weekday letter.
  final int startWeekdayOffset;
}

/// A month or a year, as a picture worth sharing.
///
/// Built from the same logs the app draws everywhere else, so a shared card can never
/// claim something the app does not believe. Deliberately no streak bragging and no
/// invented totals: the grid is the message.
final class ShareCardData {
  const ShareCardData({
    required this.year,
    required this.month,
    required this.daysInMonth,
    required this.rows,
    required this.yearIntensities,
    required this.yearStart,
    required this.habitCount,
  });

  final int year;

  /// 1–12. For a year card this is 1.
  final int month;

  final int daysInMonth;

  /// Month mode: one row per habit.
  final List<ShareCardRow> rows;

  /// Year mode: one intensity per day of the year, index 0 = the 1st of January.
  ///
  /// Aggregated across the chosen habits, because a year card is one grid — that is what
  /// makes it read like a contribution graph instead of eight stacked ones.
  final List<double> yearIntensities;

  /// The 1st of January of [year], for placing year cells.
  final Day yearStart;

  final int habitCount;

  bool get isYear => yearIntensities.isNotEmpty;

  bool get isEmpty => habitCount == 0;

  /// Whether anything in the period has something in it — the difference between a card
  /// worth sharing and a blank grid.
  bool get hasActivity =>
      rows.any((ShareCardRow row) => row.intensities.any((double i) => i > 0)) ||
      yearIntensities.any((double intensity) => intensity > 0);
}

/// Builds share cards.
abstract final class ShareCardRules {
  /// How many habits a month card will show. Beyond this the rows stop being readable at
  /// the size a card is viewed.
  static const int maximumRows = 8;

  static ShareCardData build({
    required List<Habit> habits,
    required Map<String, Map<Day, DayLog>> logsByHabit,
    required Day month,
    ShareCardPeriod period = ShareCardPeriod.month,
    int weekStartDay = kDefaultWeekStartDay,
  }) {
    if (period == ShareCardPeriod.year) {
      return _buildYear(
        habits: habits,
        logsByHabit: logsByHabit,
        year: month.year,
      );
    }

    final Day first = Day(month.year, month.month, 1);
    final int daysInMonth = first.endOfMonth.day;

    final List<ShareCardRow> rows = <ShareCardRow>[];
    for (final Habit habit in habits.take(maximumRows)) {
      final Map<Day, DayLog> history =
          logsByHabit[habit.id] ?? const <Day, DayLog>{};
      rows.add(
        ShareCardRow(
          title: habit.title,
          hue: habit.hue,
          isQuit: habit.isQuit,
          startWeekdayOffset: first.weekday,
          intensities: List<double>.generate(daysInMonth, (int index) {
            final Day day = Day(month.year, month.month, index + 1);
            return _intensity(habit, history[day]);
          }, growable: false),
        ),
      );
    }

    return ShareCardData(
      year: month.year,
      month: month.month,
      daysInMonth: daysInMonth,
      rows: rows,
      yearIntensities: const <double>[],
      yearStart: first,
      habitCount: rows.length,
    );
  }

  /// A whole year as one grid: each cell is how much of *that day's* habits were done.
  ///
  /// The GitHub shape, because it is the one calendar layout people already read without
  /// being taught it.
  static ShareCardData _buildYear({
    required List<Habit> habits,
    required Map<String, Map<Day, DayLog>> logsByHabit,
    required int year,
  }) {
    final Day start = Day(year, 1, 1);
    final Day end = Day(year, 12, 31);
    final int daysInYear = end.daysSince(start) + 1;

    final List<double> intensities = List<double>.filled(daysInYear, 0);
    for (int index = 0; index < daysInYear; index++) {
      final Day day = start.addDays(index);
      int required = 0;
      int satisfied = 0;
      for (final Habit habit in habits) {
        if (habit.isQuit || day.isBefore(habit.startDay)) {
          continue;
        }
        final bool isRequired =
            ScheduleRules.isScheduledOn(habit.schedule, day) ||
            habit.schedule is QuotaSchedule;
        if (!isRequired) {
          continue;
        }
        required++;
        if (habit.isSatisfiedBy(logsByHabit[habit.id]?[day])) {
          satisfied++;
        }
      }
      intensities[index] = required == 0 ? 0 : satisfied / required;
    }

    return ShareCardData(
      year: year,
      month: 1,
      daysInMonth: daysInYear,
      rows: const <ShareCardRow>[],
      yearIntensities: intensities,
      yearStart: start,
      habitCount: habits.length,
    );
  }

  static double _intensity(Habit habit, DayLog? log) {
    if (habit.isQuit) {
      return (log?.isSlip ?? false) ? 0 : 1;
    }
    if (log == null) {
      return 0;
    }
    return switch (habit.tracking) {
      TrackingType.tick => log.isCompleted ? 1 : 0,
      TrackingType.count => _ratio(log.count, habit.countGoalFor(log) ?? 0),
      TrackingType.checklist => _ratio(
        habit.checklistItemIds.where(log.doneChecklistItemIds.contains).length,
        habit.checklistItemIds.length,
      ),
    };
  }

  static double _ratio(int current, int total) {
    if (total <= 0) {
      return current > 0 ? 1 : 0;
    }
    return (current / total).clamp(0.0, 1.0);
  }

  /// The seven weekday letters, starting at the configured week start.
  static List<int> weekdayHeader(
    Day month, {
    int weekStartDay = kDefaultWeekStartDay,
  }) => List<int>.generate(
    7,
    (int index) => ((weekStartDay - 1 + index) % 7) + 1,
    growable: false,
  );

  /// Week columns needed for a year grid, for sizing it before it is drawn.
  static int yearWeekColumns(Day yearStart, {int weekStartDay = kDefaultWeekStartDay}) {
    final Day firstColumn = yearStart.startOfWeek(weekStartDay);
    final Day lastDay = Day(yearStart.year, 12, 31);
    final int span = lastDay.daysSince(firstColumn);
    return (span ~/ 7) + 1;
  }
}
