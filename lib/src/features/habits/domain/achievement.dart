/// A streak badge.
///
/// The slug is a stable identifier used for the bundled artwork and for
/// analytics; the threshold is the rule. Keeping both means renaming the
/// illustration can never silently change when it unlocks.
final class Achievement {
  const Achievement({required this.slug, required this.threshold});

  final String slug;
  final int threshold;
}

/// Which badges a streak has earned.
abstract final class AchievementRules {
  /// Nine tiers, geometrically spaced.
  ///
  /// Density is front-loaded on purpose: the first week hands out four badges,
  /// because early reinforcement is what makes a habit survive its first week.
  /// After that the gaps widen so each badge still means something.
  static const List<Achievement> all = <Achievement>[
    Achievement(slug: 'streak_1', threshold: 1),
    Achievement(slug: 'streak_3', threshold: 3),
    Achievement(slug: 'streak_7', threshold: 7),
    Achievement(slug: 'streak_14', threshold: 14),
    Achievement(slug: 'streak_21', threshold: 21),
    Achievement(slug: 'streak_30', threshold: 30),
    Achievement(slug: 'streak_60', threshold: 60),
    Achievement(slug: 'streak_100', threshold: 100),
    Achievement(slug: 'streak_365', threshold: 365),
  ];

  /// Every badge earned by a best streak of [bestStreak], weakest first.
  static List<Achievement> unlockedBy(int bestStreak) => all
      .where((Achievement achievement) => bestStreak >= achievement.threshold)
      .toList(growable: false);

  /// The next badge to chase, or null once everything is earned.
  ///
  /// Null here is a designed outcome, not a missing case: the achievements
  /// screen shows a "maxed out" state rather than an empty progress bar.
  static Achievement? nextAfter(int bestStreak) {
    for (final Achievement achievement in all) {
      if (achievement.threshold > bestStreak) {
        return achievement;
      }
    }
    return null;
  }

  /// How many counted days remain before the next badge unlocks, or null when
  /// there is nothing left to unlock.
  static int? daysToNext(int bestStreak) {
    final Achievement? next = nextAfter(bestStreak);
    if (next == null) {
      return null;
    }
    return next.threshold - bestStreak;
  }
}
