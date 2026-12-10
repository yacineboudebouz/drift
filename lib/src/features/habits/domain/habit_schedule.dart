/// The unit a flexible quota is measured over.
enum PeriodUnit { week, month }

/// When a habit is expected.
///
/// Sealed on purpose: every consumer does an exhaustive `switch`, so adding a
/// fifth schedule type becomes a compile error everywhere it matters instead of
/// a silently unhandled case at runtime.
sealed class HabitSchedule {
  const HabitSchedule();
}

/// Every day. The default.
final class EverydaySchedule extends HabitSchedule {
  const EverydaySchedule();
}

/// Named weekdays. Values follow ISO numbering: 1 = Monday … 7 = Sunday.
///
/// Empty is not a meaningful state and is treated as "never scheduled" rather
/// than "always" — a habit with no chosen days should never nag.
final class WeekdaySchedule extends HabitSchedule {
  const WeekdaySchedule(this.weekdays);

  final Set<int> weekdays;
}

/// Named days of the month, capped at 28.
///
/// The cap is why this schedule needs no clamping: a habit set to the 31st
/// would silently skip February, so the product refuses the 29th–31st instead
/// of inventing behaviour for them.
final class MonthDaySchedule extends HabitSchedule {
  const MonthDaySchedule(this.monthDays);

  final Set<int> monthDays;
}

/// A flexible quota — "3 times a week", "10 times a month".
///
/// No individual day is obligatory, so this schedule answers `false` to
/// "are you scheduled today?". Which day satisfies the quota is the user's
/// choice, and the app's job is only to say whether the period is still short.
final class QuotaSchedule extends HabitSchedule {
  const QuotaSchedule({required this.target, required this.unit});

  final int target;
  final PeriodUnit unit;
}
