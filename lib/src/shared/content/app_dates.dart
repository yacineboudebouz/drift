import '../models/day.dart';

/// Dates and numbers, formatted in one place.
///
/// A widget never calls `DateFormat` directly: formatting is a content concern,
/// and a locale change has to be able to move the whole app without hunting
/// through `build` methods.
///
/// Month and weekday names come from small const tables rather than `intl`.
///
/// That is deliberate: `DateFormat` throws `LocaleDataException` when the device
/// locale has no initialised date symbols, and only `en_US` is available without
/// an async `initializeDateFormatting()` call — which cannot happen before the
/// first frame. A const table cannot fail at runtime. When a second locale ships,
/// this file initialises intl properly and the call sites do not change.
abstract final class AppDates {
  /// `Today, 10th Dec` or `Wed, 4th Dec`.
  static String dayHeader(Day day, Day today) {
    final String prefix =
        day.isSameDayAs(today) ? 'Today' : _weekdayShort(day.weekday);
    return '$prefix, ${ordinal(day.day)} ${monthShort(day)}';
  }

  /// Single letter for the week strip: `M T W T F S S`.
  static String weekdayLetter(int weekday) => switch (weekday) {
    DateTime.monday => 'M',
    DateTime.tuesday => 'T',
    DateTime.wednesday => 'W',
    DateTime.thursday => 'T',
    DateTime.friday => 'F',
    DateTime.saturday => 'S',
    _ => 'S',
  };

  /// Full weekday name, for accessibility labels.
  static String weekdayLong(int weekday) => switch (weekday) {
    DateTime.monday => 'Monday',
    DateTime.tuesday => 'Tuesday',
    DateTime.wednesday => 'Wednesday',
    DateTime.thursday => 'Thursday',
    DateTime.friday => 'Friday',
    DateTime.saturday => 'Saturday',
    _ => 'Sunday',
  };

  static String monthShort(Day day) {
    final int index = day.month - 1;
    if (index < 0 || index >= _monthsShort.length) {
      return '${day.month}';
    }
    return _monthsShort[index];
  }

  /// `December` — for month headings.
  static String monthLong(Day day) {
    final int index = day.month - 1;
    if (index < 0 || index >= _monthsLong.length) {
      return '${day.month}';
    }
    return _monthsLong[index];
  }

  static String _weekdayShort(int weekday) {
    final int index = weekday - 1;
    if (index < 0 || index >= _weekdaysShort.length) {
      return '';
    }
    return _weekdaysShort[index];
  }

  static const List<String> _monthsShort = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static const List<String> _monthsLong = <String>[
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const List<String> _weekdaysShort = <String>[
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  /// `1st`, `2nd`, `3rd`, `4th`, `11th`, `21st`.
  static String ordinal(int value) {
    final int lastTwo = value % 100;
    final String suffix;
    if (lastTwo >= 11 && lastTwo <= 13) {
      suffix = 'th';
    } else {
      suffix = switch (value % 10) {
        1 => 'st',
        2 => 'nd',
        3 => 'rd',
        _ => 'th',
      };
    }
    return '$value$suffix';
  }

  /// `37%` — always whole numbers, because a habit score with a decimal reads
  /// as precision the metric does not have.
  static String percent(int value) => '$value%';

  /// The word after a quota count: `week` or `month`.
  static String periodNoun(String periodUnit) => periodUnit;
}
