/// A calendar day, with no time and no timezone.
///
/// The single most consequential type in this app. A habit is "done on a day",
/// not "done at an instant", and every bug of the form *"the streak reset when
/// the user travelled"* comes from representing that day as a `DateTime` and
/// doing arithmetic on it.
///
/// [Day] therefore:
/// * carries only `year`, `month`, `day`;
/// * rolls over through `DateTime`'s calendar normalisation, so
///   `Day(2026, 12, 32)` is January 1st rather than an exception;
/// * measures distance in **calendar days** using a UTC serial, so a DST
///   transition can never turn 24 hours into a lost or repeated day.
final class Day implements Comparable<Day> {
  const Day(this.year, this.month, this.day);

  /// The day that contains [instant], read in the instant's own zone.
  factory Day.of(DateTime instant) =>
      Day(instant.year, instant.month, instant.day);

  /// Builds a day from a y/m/d triple, normalising overflow.
  ///
  /// `DateTime` resolves `(2026, 2, 30)` to March 2nd and `(2026, 12, 32)` to
  /// January 1st 2027, which is exactly the arithmetic a calendar needs.
  factory Day.normalized(int year, int month, int day) {
    final DateTime resolved = DateTime(year, month, day);
    return Day(resolved.year, resolved.month, resolved.day);
  }

  /// Parses `yyyy-MM-dd`, the storage format.
  factory Day.parse(String value) {
    final List<String> parts = value.split('-');
    if (parts.length != 3) {
      throw FormatException('Expected yyyy-MM-dd', value);
    }
    return Day(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  final int year;
  final int month;
  final int day;

  /// ISO weekday: 1 = Monday … 7 = Sunday, matching `DateTime.weekday`.
  int get weekday => DateTime.utc(year, month, day).weekday;

  /// Days since an arbitrary fixed epoch. Used for all distance arithmetic.
  int get serial => DateTime.utc(year, month, day).millisecondsSinceEpoch ~/
      Duration.millisecondsPerDay;

  Day get next => addDays(1);

  Day get previous => addDays(-1);

  Day addDays(int days) => Day.normalized(year, month, day + days);

  /// Calendar days from [other] to this day. Positive when this is later.
  int daysSince(Day other) => serial - other.serial;

  bool isBefore(Day other) => serial < other.serial;

  bool isAfter(Day other) => serial > other.serial;

  bool isSameDayAs(Day other) => serial == other.serial;

  /// The start of the week containing this day.
  ///
  /// [weekStartDay] follows ISO weekday numbering so it can be stored as a
  /// single int: 1 = Monday, 7 = Sunday.
  Day startOfWeek(int weekStartDay) {
    final int delta = (weekday - weekStartDay + 7) % 7;
    return addDays(-delta);
  }

  Day get startOfMonth => Day(year, month, 1);

  /// The last day of this month, resolved through normalisation so leap years
  /// need no special case.
  Day get endOfMonth => Day.normalized(year, month + 1, 0);

  /// `yyyy-MM-dd`, the storage and sort format.
  String toIso8601() => '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}';

  @override
  int compareTo(Day other) => serial.compareTo(other.serial);

  @override
  bool operator ==(covariant Day other) =>
      other.year == year && other.month == month && other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => toIso8601();
}
