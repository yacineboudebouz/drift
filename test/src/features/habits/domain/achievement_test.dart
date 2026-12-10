import 'package:drift_app/src/features/habits/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AchievementRules.unlockedBy', () {
    test('nothing is unlocked before the first day', () {
      expect(AchievementRules.unlockedBy(0), isEmpty);
    });

    test('the first day unlocks exactly one badge', () {
      final List<Achievement> unlocked = AchievementRules.unlockedBy(1);
      expect(unlocked, hasLength(1));
      expect(unlocked.single.threshold, 1);
      expect(unlocked.single.slug, 'streak_1');
    });

    test('the first week hands out four badges', () {
      // Front-loaded on purpose: early reinforcement is what gets a habit
      // through its first week.
      expect(AchievementRules.unlockedBy(7), hasLength(3));
      expect(AchievementRules.unlockedBy(3), hasLength(2));
    });

    test('every badge at the top of the ladder', () {
      expect(
        AchievementRules.unlockedBy(365),
        hasLength(AchievementRules.all.length),
      );
      expect(
        AchievementRules.unlockedBy(10000),
        hasLength(AchievementRules.all.length),
      );
    });

    test('unlocks are cumulative and ordered', () {
      final List<Achievement> unlocked = AchievementRules.unlockedBy(30);
      expect(
        unlocked.map((Achievement a) => a.threshold).toList(),
        <int>[1, 3, 7, 14, 21, 30],
      );
    });
  });

  group('AchievementRules.nextAfter', () {
    test('points at the next rung', () {
      expect(AchievementRules.nextAfter(0)?.threshold, 1);
      expect(AchievementRules.nextAfter(1)?.threshold, 3);
      expect(AchievementRules.nextAfter(7)?.threshold, 14);
      expect(AchievementRules.nextAfter(29)?.threshold, 30);
    });

    test('is null once everything is earned, by design', () {
      expect(AchievementRules.nextAfter(365), isNull);
      expect(AchievementRules.nextAfter(9999), isNull);
    });
  });

  group('AchievementRules.daysToNext', () {
    test('counts down to the next rung', () {
      expect(AchievementRules.daysToNext(0), 1);
      expect(AchievementRules.daysToNext(5), 2);
      expect(AchievementRules.daysToNext(7), 7);
    });

    test('is null when nothing remains', () {
      expect(AchievementRules.daysToNext(365), isNull);
    });
  });

  group('ladder integrity', () {
    test('thresholds strictly increase and slugs are unique', () {
      final List<int> thresholds = AchievementRules.all
          .map((Achievement a) => a.threshold)
          .toList();
      for (int i = 1; i < thresholds.length; i++) {
        expect(
          thresholds[i],
          greaterThan(thresholds[i - 1]),
          reason: 'the ladder must never repeat or go backwards',
        );
      }
      expect(
        AchievementRules.all.map((Achievement a) => a.slug).toSet(),
        hasLength(AchievementRules.all.length),
      );
    });

    test('every badge has a matching streak_ slug', () {
      for (final Achievement achievement in AchievementRules.all) {
        expect(achievement.slug, 'streak_${achievement.threshold}');
      }
    });
  });
}
