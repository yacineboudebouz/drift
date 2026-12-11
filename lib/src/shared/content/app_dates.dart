import '../models/day.dart';
import './app_locale.dart';
import './app_strings.dart';

/// Dates and numbers, formatted in one place, in the current language.
///
/// A widget never calls `DateFormat` directly: formatting is a content
/// concern, and a locale change has to be able to move the whole app without
/// hunting through `build` methods. Month and weekday names come from small
/// const tables per locale rather than `intl` — the tables are the same
/// shape in every language, only the words change.
abstract final class AppDates {
  static AppLocale get _locale => AppLocaleScope.current;

  /// `Today, 10th Dec` or `Wed, 4th Dec` — in the current language.
  static String dayHeader(Day day, Day today) {
    final String prefix = day.isSameDayAs(today)
        ? AppStrings.headerToday
        : _weekdayShort(day.weekday);
    return '$prefix, ${ordinal(day.day)} ${monthShort(day)}';
  }

  /// Single letter for the week strip, per locale convention (Spanish
  /// Wednesday is X, Arabic days take their distinguishing first letter).
  static String weekdayLetter(int weekday) =>
      _weekdayLetters[_locale]![weekday - 1];

  /// Full weekday name, for accessibility labels.
  static String weekdayLong(int weekday) =>
      _weekdaysLong[_locale]![weekday - 1];

  static String monthShort(Day day) {
    final int index = day.month - 1;
    final List<String> names = _monthsShort[_locale]!;
    if (index < 0 || index >= names.length) {
      return '${day.month}';
    }
    return names[index];
  }

  /// `December` — for month headings.
  static String monthLong(Day day) {
    final int index = day.month - 1;
    final List<String> names = _monthsLong[_locale]!;
    if (index < 0 || index >= names.length) {
      return '${day.month}';
    }
    return names[index];
  }

  static String _weekdayShort(int weekday) =>
      _weekdaysShort[_locale]![weekday - 1];

  /// `1st`, `2nd`, `3rd`, `4th`, `11th`, `21st` in English; the bare number
  /// in Arabic and Spanish, where ordinals are not written that way.
  static String ordinal(int value) {
    if (_locale != AppLocale.en) {
      return '$value';
    }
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

  /// `37%` (Arabic percent sign in Arabic) — always whole numbers, because a
  /// habit score with a decimal reads as precision the metric does not have.
  static String percent(int value) =>
      _locale == AppLocale.ar ? '$value٪' : '$value%';

  /// The word after a quota count: `week` or `month`.
  static String periodNoun(String periodUnit) => periodUnit;

  static const Map<AppLocale, List<String>> _monthsShort =
      <AppLocale, List<String>>{
        AppLocale.en: <String>[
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
        ],
        AppLocale.ar: <String>[
          'يناير',
          'فبراير',
          'مارس',
          'أبريل',
          'مايو',
          'يونيو',
          'يوليو',
          'أغسطس',
          'سبتمبر',
          'أكتوبر',
          'نوفمبر',
          'ديسمبر',
        ],
        AppLocale.es: <String>[
          'ene',
          'feb',
          'mar',
          'abr',
          'may',
          'jun',
          'jul',
          'ago',
          'sept',
          'oct',
          'nov',
          'dic',
        ],
      };

  static const Map<AppLocale, List<String>> _monthsLong =
      <AppLocale, List<String>>{
        AppLocale.en: <String>[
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
        ],
        AppLocale.ar: <String>[
          'يناير',
          'فبراير',
          'مارس',
          'أبريل',
          'مايو',
          'يونيو',
          'يوليو',
          'أغسطس',
          'سبتمبر',
          'أكتوبر',
          'نوفمبر',
          'ديسمبر',
        ],
        AppLocale.es: <String>[
          'enero',
          'febrero',
          'marzo',
          'abril',
          'mayo',
          'junio',
          'julio',
          'agosto',
          'septiembre',
          'octubre',
          'noviembre',
          'diciembre',
        ],
      };

  static const Map<AppLocale, List<String>> _weekdaysShort =
      <AppLocale, List<String>>{
        AppLocale.en: <String>['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
        AppLocale.ar: <String>[
          'اثنين',
          'ثلاثاء',
          'أربعاء',
          'خميس',
          'جمعة',
          'سبت',
          'أحد',
        ],
        AppLocale.es: <String>['lun', 'mar', 'mié', 'jue', 'vie', 'sáb', 'dom'],
      };

  static const Map<AppLocale, List<String>> _weekdaysLong =
      <AppLocale, List<String>>{
        AppLocale.en: <String>[
          'Monday',
          'Tuesday',
          'Wednesday',
          'Thursday',
          'Friday',
          'Saturday',
          'Sunday',
        ],
        AppLocale.ar: <String>[
          'الاثنين',
          'الثلاثاء',
          'الأربعاء',
          'الخميس',
          'الجمعة',
          'السبت',
          'الأحد',
        ],
        AppLocale.es: <String>[
          'lunes',
          'martes',
          'miércoles',
          'jueves',
          'viernes',
          'sábado',
          'domingo',
        ],
      };

  static const Map<AppLocale, List<String>> _weekdayLetters =
      <AppLocale, List<String>>{
        AppLocale.en: <String>['M', 'T', 'W', 'T', 'F', 'S', 'S'],
        AppLocale.ar: <String>['ن', 'ث', 'ر', 'خ', 'ج', 'س', 'ح'],
        AppLocale.es: <String>['L', 'M', 'X', 'J', 'V', 'S', 'D'],
      };
}
