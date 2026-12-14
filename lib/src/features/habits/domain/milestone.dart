import '../../../shared/models/day.dart';
import './achievement.dart';
import './habit.dart';
import './note.dart';
import './schedule_rules.dart';

/// Something worth remembering.
enum MilestoneKind {
  /// The day tracking began.
  started,

  /// A streak reaching one of the badge thresholds.
  streakThreshold,

  /// The first success after a run of misses.
  comeback,

  /// A slip on a quit habit.
  slip,

  /// A month in which every required day was satisfied.
  perfectMonth,

  /// Something written about the habit.
  noteText,

  /// A photo attached.
  notePhoto,

  /// A voice note recorded.
  noteVoice,
}

/// One entry in a habit's story.
final class Milestone {
  const Milestone({
    required this.day,
    required this.kind,
    required this.value,
    this.threshold,
  });

  final Day day;
  final MilestoneKind kind;

  /// The number that makes the milestone concrete: streak length, gap length.
  final int value;

  /// Set for [MilestoneKind.streakThreshold] — which badge was earned.
  final int? threshold;
}

/// Builds the milestone list from completion data.
///
/// Deliberately derived rather than stored. A separate event table can drift from
/// the rows it describes; a derivation cannot — the story is recomputed from the
/// same data the grid draws, so the two can never disagree. The `TimelineEvents`
/// table exists for things that genuinely cannot be reconstructed (a badge *shown*
/// on a date, a note added), and is not needed for any of this.
///
/// A day-by-day list is a log. This is the story: only days where something
/// changed.
abstract final class MilestoneRules {
  /// Every milestone for [habit], newest first, capped at [limit].
  static List<Milestone> build({
    required Habit habit,
    required Map<Day, DayLog> history,
    required Day today,
    int limit = 40,
    List<Note> notes = const <Note>[],
  }) {
    if (today.isBefore(habit.startDay)) {
      return const <Milestone>[];
    }

    final List<Milestone> found = <Milestone>[
      Milestone(day: habit.startDay, kind: MilestoneKind.started, value: 1),
      // Writing about a habit is part of the habit. These come from the notes themselves
      // rather than a second event log, for the same reason everything else here is
      // derived: a store cannot disagree with the data it describes.
      for (final Note note in notes)
        Milestone(
          day: note.day,
          kind: switch (note.kind) {
            NoteKind.text => MilestoneKind.noteText,
            NoteKind.photo => MilestoneKind.notePhoto,
            NoteKind.audio => MilestoneKind.noteVoice,
          },
          value: 1,
        ),
    ];

    int run = 0;
    int gap = 0;
    bool hasSucceeded = false;

    // Each badge is earned at most once per habit, matching the
    // (habitId, slug) primary key of the unlocks table.
    int nextBadge = 0;

    // Keyed 'yyyy-MM', so a month can be judged once it is over.
    final Map<String, ({int required, int satisfied})> months =
        <String, ({int required, int satisfied})>{};

    Day cursor = habit.startDay;
    while (!cursor.isAfter(today)) {
      if (!ScheduleRules.countsForHistory(habit, cursor)) {
        cursor = cursor.next;
        continue;
      }

      final DayLog? log = history[cursor];
      final bool satisfied = habit.isSatisfiedBy(log);
      final String monthKey = _monthKey(cursor);
      final ({int required, int satisfied}) month =
          months[monthKey] ?? (required: 0, satisfied: 0);
      months[monthKey] = (
        required: month.required + 1,
        satisfied: month.satisfied + (satisfied ? 1 : 0),
      );

      if (habit.isQuit && (log?.isSlip ?? false)) {
        found.add(
          Milestone(day: cursor, kind: MilestoneKind.slip, value: 1),
        );
      }

      if (!satisfied) {
        run = 0;
        gap++;
        cursor = cursor.next;
        continue;
      }

      // A comeback is only a comeback if there was something to come back from.
      if (hasSucceeded && gap >= 3) {
        found.add(
          Milestone(day: cursor, kind: MilestoneKind.comeback, value: gap),
        );
      }
      hasSucceeded = true;
      gap = 0;
      run++;

      while (nextBadge < AchievementRules.all.length &&
          run >= AchievementRules.all[nextBadge].threshold) {
        final Achievement badge = AchievementRules.all[nextBadge];
        found.add(
          Milestone(
            day: cursor,
            kind: MilestoneKind.streakThreshold,
            value: run,
            threshold: badge.threshold,
          ),
        );
        nextBadge++;
      }

      cursor = cursor.next;
    }

    // Only months that are over can be called perfect. Judging the current one
    // would announce a win on the 2nd.
    final String currentMonth = _monthKey(today);
    for (final MapEntry<String, ({int required, int satisfied})> entry
        in months.entries) {
      final ({int required, int satisfied}) month = entry.value;
      if (entry.key == currentMonth || month.required == 0) {
        continue;
      }
      if (month.satisfied == month.required) {
        found.add(
          Milestone(
            day: Day.parse('${entry.key}-01').endOfMonth,
            kind: MilestoneKind.perfectMonth,
            value: month.required,
          ),
        );
      }
    }

    // Newest first; on the same day the start itself reads last, after the
    // badges that day already earned.
    found.sort((Milestone a, Milestone b) {
      final int byDay = b.day.compareTo(a.day);
      if (byDay != 0) {
        return byDay;
      }
      final int aRank = a.kind == MilestoneKind.started ? 1 : 0;
      final int bRank = b.kind == MilestoneKind.started ? 1 : 0;
      return aRank.compareTo(bRank);
    });
    if (found.length > limit) {
      return found.sublist(0, limit);
    }
    return found;
  }

  static String _monthKey(Day day) =>
      '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}';
}
