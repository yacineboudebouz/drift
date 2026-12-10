import '../../../shared/models/day.dart';

/// When a reminder will next fire.
///
/// Pure, because time arithmetic is the part that breaks quietly: a reminder set for
/// 08:00 and built at 08:00:00.001 has to land tomorrow, not instantly, and a
/// reminder set for 09:00 and built at 08:00 has to land today.
abstract final class ReminderRules {
  /// The next moment [minuteOfDay] occurs after [now].
  ///
  /// Minutes are counted from local midnight, which is what the picker produces and
  /// what a database column can hold without a timezone argument.
  static DateTime nextOccurrence({
    required int minuteOfDay,
    required DateTime now,
  }) {
    final int clamped = minuteOfDay.clamp(0, 24 * 60 - 1);
    final DateTime today = DateTime(
      now.year,
      now.month,
      now.day,
      clamped ~/ 60,
      clamped % 60,
    );
    // Strictly after: a reminder due at the current minute has already passed.
    if (today.isAfter(now)) {
      return today;
    }
    return DateTime(now.year, now.month, now.day + 1, clamped ~/ 60, clamped % 60);
  }

  /// `08:00` / `20:30`, for display. 24-hour, because it is a time, not a
  /// preference, and a habit tracker should not impose a clock convention.
  static String format(int minuteOfDay) {
    final int clamped = minuteOfDay.clamp(0, 24 * 60 - 1);
    final String hour = (clamped ~/ 60).toString().padLeft(2, '0');
    final String minute = (clamped % 60).toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  /// The minute of day a [TimeOfDay] represents.
  static int minuteOfDayOf({required int hour, required int minute}) =>
      (hour * 60 + minute).clamp(0, 24 * 60 - 1);

  /// Whether [habit] wants a reminder, and whether the day it is set for has
  /// already begun. Null means reminders are off.
  static bool isEnabled(int? minuteOfDay) => minuteOfDay != null;

  /// The day a reminder belongs to, for the "since when" line in the editor.
  static Day startDayFor(Day habitStart) => habitStart;
}
