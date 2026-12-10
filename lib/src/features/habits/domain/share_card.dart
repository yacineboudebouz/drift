import '../../../shared/models/day.dart';
import 'habit.dart';
import 'schedule_rules.dart';

/// One habit's month, as a row of cells.
final class ShareCardRow {
  const ShareCardRow({
    required this.title,
    required this.hue,
    required this.intensities,
    required this.isQuit,
  });

  final String title;
  final double hue;

  /// One entry per day of the month, index 0 = the 1st. Zero means nothing recorded.
  final List<double> intensities;

  final bool isQuit;
}

/// What span a card covers.
enum ShareCardPeriod { month, year }

/// A month or a year, as a picture worth sharing.
///
/// Built from the same logs the app draws everywhere else, so a shared card can never
/// claim something the app does not believe. Deliberately no streak bragging, no
/// invented totals: the grid is the message.
final class ShareCardData {
  const ShareCardData({
    required this.year,
    required this.month,
    required this.daysInMonth,
    required this.rows,
  });

  final int year;
  final int month;
  final int daysInMonth;
  final List<ShareCardRow> rows;

  bool get isEmpty => rows.isEmpty;

  /// Whether any cell in the month has something in it — the difference between a
  /// card worth sharing and a blank grid.
  bool get hasActivity =>
      rows.any((ShareCardRow row) => row.intensities.any((double i) => i > 0));
}

/// Builds share cards.
abstract final class ShareCardRules {
  /// How many habits a card will show. Beyond this the grid stops being readable at
  /// the size a card is viewed.
  static const int maximumRows = 8;

  static ShareCardData build({
    required List<Habit> habits,
    required Map<String, Map<Day, DayLog>> logsByHabit,
    required Day month,
    ShareCardPeriod period = ShareCardPeriod.month,
    int weekStartDay = kDefaultWeekStartDay,
  }) {
    final Day first = Day(month.year, month.month, 1);
    final int daysInMonth = first.endOfMonth.day;

    if (period == ShareCardPeriod.year) {
      return _buildYear(habits: habits, logsByHabit: logsByHabit, year: month.year);
    }

    final List<ShareCardRow> rows = <ShareCardRow>[];
    for (final Habit habit in habits.take(maximumRows)) {
      final Map<Day, DayLog> history = logsByHabit[habit.id] ?? const <Day, DayLog>{};
      rows.add(
        ShareCardRow(
          title: habit.title,
          hue: habit.hue,
          isQuit: habit.isQuit,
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
    );
  }

  /// A year, as twelve cells per habit.
  ///
  /// Each cell is that month's completion rate rather than a single day's: a year of days
  /// would be 365 cells per habit, which is a spreadsheet, not a card.
  static ShareCardData _buildYear({
    required List<Habit> habits,
    required Map<String, Map<Day, DayLog>> logsByHabit,
    required int year,
  }) {
    final List<ShareCardRow> rows = <ShareCardRow>[];
    for (final Habit habit in habits.take(maximumRows)) {
      final Map<Day, DayLog> history =
          logsByHabit[habit.id] ?? const <Day, DayLog>{};
      final List<double> months = <double>[];
      for (int month = 1; month <= 12; month++) {
        int required = 0;
        int satisfied = 0;
        Day cursor = Day(year, month, 1);
        final Day end = cursor.endOfMonth;
        while (!cursor.isAfter(end)) {
          if (cursor.isBefore(habit.startDay)) {
            cursor = cursor.next;
            continue;
          }
          required++;
          if (habit.isSatisfiedBy(history[cursor])) {
            satisfied++;
          }
          cursor = cursor.next;
        }
        months.add(required == 0 ? 0 : satisfied / required);
      }
      rows.add(
        ShareCardRow(
          title: habit.title,
          hue: habit.hue,
          isQuit: habit.isQuit,
          intensities: months,
        ),
      );
    }
    return ShareCardData(
      year: year,
      month: 1,
      daysInMonth: 12,
      rows: rows,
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
        habit.checklistItemIds
            .where(log.doneChecklistItemIds.contains)
            .length,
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

  /// A weekday header aligned to the 1st of the month.
  static List<int> weekdayHeader(Day month, {int weekStartDay = kDefaultWeekStartDay}) =>
      List<int>.generate(
        7,
        (int index) => ((weekStartDay - 1 + index) % 7) + 1,
        growable: false,
      );
}
