import '../../../shared/models/day.dart';
import './habit.dart';
import './schedule_rules.dart';
import './streak.dart';

/// What span a card covers.
enum ShareCardPeriod { month, year }

/// One habit's month, as a row of squares.
final class ShareCardRow {
  const ShareCardRow({
    required this.title,
    required this.hue,
    required this.iconIndex,
    required this.streak,
    required this.intensities,
    required this.isQuit,
    required this.startWeekdayOffset,
  });

  final String title;
  final double hue;

  /// Index into the bundled icon list — the year card prints the glyph beside the name.
  final int iconIndex;

  /// Current streak, shown as `✓ 10` on the year card.
  final int streak;

  /// One entry per day. Month mode: the days of that month, index 0 = the 1st. Year mode:
  /// every day of the year, index 0 = 1 January.
  ///
  /// `0` means the day happened and nothing was recorded; [notStarted] means the habit did
  /// not exist yet, and the cell is left blank rather than drawn as a miss. A quit habit is
  /// the reason this matters: its every day is clean by default, so without this a habit
  /// started last week would paint the whole year as a success.
  final List<double> intensities;

  /// A day before the habit started. Not a score — an absence.
  static const double notStarted = -1;

  final bool isQuit;

  /// ISO weekday of the 1st, so the squares can sit under the right weekday letter.
  final int startWeekdayOffset;

  /// How many days in the period were actually done — the count printed
  /// beside the habit's name on the month card.
  int get doneDays =>
      intensities.where((double intensity) => intensity > 0).length;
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
    required this.period,
    required this.habitCount,
    required this.windowStart,
    required this.windowEnd,
  });

  final int year;

  /// 1–12. For a year card this is 1.
  final int month;

  final int daysInMonth;

  /// Month mode: one row per habit.
  final List<ShareCardRow> rows;

  final ShareCardPeriod period;

  final int habitCount;

  /// First day the card covers. A month card starts on the 1st; a year card starts 364 days
  /// before [windowEnd].
  final Day windowStart;

  /// Last day the card covers. **Today**, always — there is no such thing as a cell for a day
  /// that has not happened. Without this a quit habit, whose every day is clean by default,
  /// painted the rest of the month as a success.
  final Day windowEnd;

  bool get isYear => period == ShareCardPeriod.year;

  Day get periodStart => windowStart;

  /// Days covered, inclusive.
  int get windowDays => windowEnd.daysSince(windowStart) + 1;

  bool get isEmpty => habitCount == 0;

  /// Whether anything in the period has something in it — the difference between a card
  /// worth sharing and a blank grid.
  bool get hasActivity =>
      rows.any((ShareCardRow row) => row.intensities.any((double i) => i > 0));
}

/// Builds share cards.
abstract final class ShareCardRules {
  /// How many habits a month card will show. Beyond this the rows stop being readable at
  /// the size a card is viewed.
  static const int maximumRows = 8;

  /// A year card covers this many days, ending today — the GitHub profile window.
  ///
  /// Exactly 365 (366 in a leap year straddle) ending **today**, so a future day can never be
  /// drawn. A calendar year would leave December looking finished on the 11th.
  static const int yearWindowDays = 365;

  static ShareCardData build({
    required List<Habit> habits,
    required Map<String, Map<Day, DayLog>> logsByHabit,
    required Day month,
    ShareCardPeriod period = ShareCardPeriod.month,
    int weekStartDay = kDefaultWeekStartDay,
    Day? today,
  }) {
    final Day asOf = today ?? month;

    if (period == ShareCardPeriod.year) {
      return _buildYear(
        habits: habits,
        logsByHabit: logsByHabit,
        year: month.year,
        today: asOf,
      );
    }

    final Day first = Day(month.year, month.month, 1);
    final int daysInMonth = first.endOfMonth.day;

    final List<ShareCardRow> rows = <ShareCardRow>[];
    for (final Habit raw in habits.take(maximumRows)) {
      final Map<Day, DayLog> history =
          logsByHabit[raw.id] ?? const <Day, DayLog>{};
      final Habit habit = raw.startingFromEarliest(history);
      rows.add(
        ShareCardRow(
          title: habit.title,
          hue: habit.hue,
          iconIndex: habit.iconIndex,
          streak: StreakRules.compute(
            habit: habit,
            logs: history,
            today: asOf,
          ).current,
          isQuit: habit.isQuit,
          startWeekdayOffset: first.weekday,
          intensities: List<double>.generate(daysInMonth, (int index) {
            final Day day = Day(month.year, month.month, index + 1);
            final DayLog? log = history[day];
            // A logged day happened, whatever the start day says.
            if (day.isBefore(habit.startDay) && log == null) {
              return ShareCardRow.notStarted;
            }
            return _intensity(habit, log);
          }, growable: false),
        ),
      );
    }

    return ShareCardData(
      year: month.year,
      month: month.month,
      daysInMonth: daysInMonth,
      rows: rows,
      period: ShareCardPeriod.month,
      habitCount: rows.length,
      windowStart: first,
      windowEnd: Day(month.year, month.month, daysInMonth),
    );
  }

  /// A whole year, **one grid per habit**.
  ///
  /// The reference draws a separate contribution graph for each habit, each with its own
  /// month axis and streak count. One aggregated grid would answer a question nobody asked —
  /// you cannot see which habit is slipping.
  static ShareCardData _buildYear({
    required List<Habit> habits,
    required Map<String, Map<Day, DayLog>> logsByHabit,
    required int year,
    required Day today,
  }) {
    // Trailing window: today is the last day, 364 days behind it. Never a future cell.
    final Day end = today;
    final Day start = end.addDays(-(yearWindowDays - 1));
    final int daysInYear = yearWindowDays;

    final List<ShareCardRow> rows = <ShareCardRow>[];
    for (final Habit raw in habits.take(maximumRows)) {
      final Map<Day, DayLog> history =
          logsByHabit[raw.id] ?? const <Day, DayLog>{};
      final Habit habit = raw.startingFromEarliest(history);
      rows.add(
        ShareCardRow(
          title: habit.title,
          hue: habit.hue,
          iconIndex: habit.iconIndex,
          streak: StreakRules.compute(
            habit: habit,
            logs: history,
            today: today,
          ).current,
          isQuit: habit.isQuit,
          startWeekdayOffset: start.weekday,
          intensities: List<double>.generate(daysInYear, (int index) {
            final Day day = start.addDays(index);
            final DayLog? log = history[day];
            // Days before the habit existed are blank, not successes — but a day with a
            // record happened, so it counts even if it precedes the start day.
            if (day.isBefore(habit.startDay) && log == null) {
              return ShareCardRow.notStarted;
            }
            return _intensity(habit, log);
          }, growable: false),
        ),
      );
    }

    return ShareCardData(
      year: end.year,
      month: end.month,
      daysInMonth: end.day,
      rows: rows,
      period: ShareCardPeriod.year,
      habitCount: rows.length,
      windowStart: start,
      windowEnd: end,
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
  static int yearWeekColumns(
    Day yearStart, {
    int weekStartDay = kDefaultWeekStartDay,
  }) {
    final Day firstColumn = yearStart.startOfWeek(weekStartDay);
    final Day lastDay = Day(yearStart.year, 12, 31);
    final int span = lastDay.daysSince(firstColumn);
    return (span ~/ 7) + 1;
  }
}
