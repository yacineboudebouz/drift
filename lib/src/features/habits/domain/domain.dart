/// The habits feature's domain layer: pure rules, no I/O.
///
/// Nothing in here imports Flutter, a database, or a clock. Every function is a
/// deterministic transformation of its arguments, which is what makes the
/// product's trickiest behaviour — streaks, quotas, quit inversions — testable
/// without a widget tree or a device.
library;

export '../../../shared/models/day.dart';
export './achievement.dart';
export './build_day_agenda.dart';
export './category.dart';
export './day_agenda.dart';
export './habit.dart';
export './habit_schedule.dart';
export './habit_score.dart';
export './milestone.dart';
export './note.dart';
export './reminder.dart';
export './schedule_rules.dart';
export './share_card.dart';
export './statistics.dart';
export './streak.dart';
export './toggle_completion.dart';
