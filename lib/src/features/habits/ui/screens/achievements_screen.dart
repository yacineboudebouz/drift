import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/content/app_dates.dart';
import '../../../../shared/content/app_strings.dart';
import '../../../../shared/design/design.dart';
import '../../../../shared/widgets/app_circle_action.dart';
import '../../../../shared/widgets/app_numeral.dart';
import '../../../../shared/widgets/app_surface.dart';
import '../../domain/domain.dart';
import '../providers/habit_detail_provider.dart';
import '../widgets/habit_chip.dart';

/// Everything a habit has earned, and what it is still chasing.
///
/// The earned side is the milestone feed's badge-shaped entries — starting,
/// and each streak threshold reached — shown as pastel cards. Up next is
/// the streak ladder itself, each rung with the live streak measured
/// against it. Two views of the same history, neither invented.
class AchievementsScreen extends ConsumerWidget {
  const AchievementsScreen({
    super.key,
    required this.habitId,
    required this.habitTitle,
    required this.hue,
    required this.iconIndex,
  });

  final String habitId;
  final String habitTitle;
  final double hue;
  final int iconIndex;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppPalette palette = context.palette;
    final AsyncValue<HabitDayEntry?> detail = ref.watch(
      habitDetailProvider(habitId),
    );

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            AchievementsHeader(
              onClose: () => Navigator.of(context).pop(),
              habitTitle: habitTitle,
              hue: hue,
              iconIndex: iconIndex,
            ),
            Expanded(
              child: switch (detail) {
                AsyncData<HabitDayEntry?>(value: final HabitDayEntry? entry) =>
                  entry == null
                      ? const AchievementsEmpty()
                      : AchievementsBody(entry: entry),
                AsyncError<HabitDayEntry?>() => const AchievementsEmpty(),
                _ => const Center(child: CircularProgressIndicator()),
              },
            ),
          ],
        ),
      ),
    );
  }
}

class AchievementsHeader extends StatelessWidget {
  const AchievementsHeader({
    super.key,
    required this.onClose,
    required this.habitTitle,
    required this.hue,
    required this.iconIndex,
  });

  final VoidCallback onClose;
  final String habitTitle;
  final double hue;
  final int iconIndex;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        0,
      ),
      child: Row(
        children: <Widget>[
          AppCircleAction(
            icon: AppIcons.back,
            label: AppStrings.back,
            onPressed: onClose,
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            AppStrings.achievements,
            style: text.titleLarge?.copyWith(
              color: palette.onSurface,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Spacer(),
          HabitChip(title: habitTitle, hue: hue, iconIndex: iconIndex),
        ],
      ),
    );
  }
}

/// Badge card tints, cycled by earned order — mint, blue, lavender, peach.
const List<double> _badgeHues = <double>[142, 200, 258, 38];

class AchievementsBody extends StatelessWidget {
  const AchievementsBody({super.key, required this.entry});

  final HabitDayEntry entry;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final Habit habit = entry.habit;

    // Badge-shaped milestones, oldest first: the day tracking began and
    // every streak threshold crossed since.
    final List<Milestone> badges =
        MilestoneRules.build(
              habit: habit,
              history: entry.history,
              today: entry.day,
            )
            .where(
              (Milestone milestone) =>
                  milestone.kind == MilestoneKind.started ||
                  milestone.kind == MilestoneKind.streakThreshold,
            )
            .toList()
          ..sort((Milestone a, Milestone b) {
            final int byDay = a.day.serial.compareTo(b.day.serial);
            if (byDay != 0) {
              return byDay;
            }
            // Same day: the start reads before the badge it already earned.
            final int aRank = a.kind == MilestoneKind.started ? 0 : 1;
            final int bRank = b.kind == MilestoneKind.started ? 0 : 1;
            return aRank.compareTo(bRank);
          });

    final int best = entry.streak.best;
    final List<Achievement> remaining = AchievementRules.all
        .where((Achievement achievement) => achievement.threshold > best)
        .toList(growable: false);
    final Achievement? next = AchievementRules.nextAfter(best);
    // "Started tracking" is a badge too, so the ladder plus the start make
    // the total the hero counts against.
    final int earned = badges.length;
    final int total = AchievementRules.all.length + 1;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.huge,
      ),
      children: <Widget>[
        AppSurface(
          fillColor: palette.warning.withValues(alpha: 0.28),
          borderColor: const Color(0x00000000),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Text(
                    AppStrings.badgesTitle(habit.title),
                    style: text.bodyMedium?.copyWith(color: palette.onSurface),
                  ),
                  const Spacer(),
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: palette.surface,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      AppIcons.achievements,
                      size: 24,
                      color: palette.warning,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              AppNumeral(value: '$earned of $total', scale: AppNumeralScale.lg),
              const SizedBox(height: AppSpacing.sm),
              ClipRRect(
                borderRadius: AppRadii.pillAll,
                child: SizedBox(
                  height: 8,
                  child: ColoredBox(
                    color: palette.warning.withValues(alpha: 0.30),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: total == 0 ? 0 : earned / total,
                      child: ColoredBox(color: palette.onSurface),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                next == null
                    ? AppStrings.allBadgesEarned
                    : AppStrings.nextBadgeLine(
                        AppStrings.badgeName(next.threshold),
                        next.threshold,
                        AchievementRules.daysToNext(best) ?? 0,
                      ),
                style: text.bodySmall?.copyWith(color: palette.onSurface),
              ),
            ],
          ),
        ),
        if (badges.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: <Widget>[
              Text(
                AppStrings.unlockedTitle,
                style: text.labelLarge?.copyWith(
                  color: palette.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Text(
                AppStrings.earnedCount(badges.length),
                style: text.bodySmall?.copyWith(color: palette.onSurfaceMuted),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: AppSpacing.sm,
              mainAxisSpacing: AppSpacing.sm,
              childAspectRatio: 1.22,
            ),
            itemCount: badges.length,
            itemBuilder: (BuildContext context, int index) => BadgeCard(
              milestone: badges[index],
              hue: _badgeHues[index % _badgeHues.length],
            ),
          ),
        ],
        if (remaining.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: <Widget>[
              Text(
                AppStrings.upNextTitle,
                style: text.labelLarge?.copyWith(
                  color: palette.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Text(
                AppStrings.remainingCount(remaining.length),
                style: text.bodySmall?.copyWith(color: palette.onSurfaceMuted),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          for (final Achievement achievement in remaining)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: LockedBadgeRow(
                achievement: achievement,
                bestStreak: best,
                accent: context.habitRampFor(habit.hue).accent,
              ),
            ),
        ],
        if (badges.isEmpty && remaining.isEmpty)
          Text(
            AppStrings.milestonesEmpty,
            style: text.bodySmall?.copyWith(color: palette.onSurfaceMuted),
          ),
      ],
    );
  }
}

/// One earned badge: a pastel card, its glyph in a paper disc, and the day
/// it was earned under its name.
class BadgeCard extends StatelessWidget {
  const BadgeCard({super.key, required this.milestone, required this.hue});

  final Milestone milestone;
  final double hue;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final HabitColorRamp ramp = context.habitRampFor(hue);
    final bool isStart = milestone.kind == MilestoneKind.started;
    final String date =
        '${AppDates.ordinal(milestone.day.day)} ${AppDates.monthShort(milestone.day)}';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: ramp.weakest,
        borderRadius: AppRadii.lgAll,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: palette.surface,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isStart ? AppIcons.started : AppIcons.milestone,
              size: 19,
              color: ramp.accent,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            isStart
                ? AppStrings.badgeFirstStep
                : AppStrings.badgeName(milestone.threshold ?? milestone.value),
            style: text.bodyLarge?.copyWith(
              color: palette.onSurface,
              fontWeight: FontWeight.w700,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            isStart
                ? '${AppStrings.milestoneStarted} · $date'
                : '${milestone.threshold ?? milestone.value} '
                      '${AppStrings.days(milestone.threshold ?? milestone.value)} '
                      'streak · $date',
            style: text.bodySmall?.copyWith(color: palette.onSurfaceMuted),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

/// One badge still to earn: locked, named, and measured against the live
/// best streak.
class LockedBadgeRow extends StatelessWidget {
  const LockedBadgeRow({
    super.key,
    required this.achievement,
    required this.bestStreak,
    required this.accent,
  });

  final Achievement achievement;
  final int bestStreak;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final int threshold = achievement.threshold;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: AppRadii.lgAll,
        border: Border.all(color: palette.border, width: AppSizes.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: palette.surfaceSunken,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  AppIcons.lock,
                  size: 16,
                  color: palette.onSurfaceMuted,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  AppStrings.badgeName(threshold),
                  style: text.bodyLarge?.copyWith(
                    color: palette.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                '$bestStreak / $threshold ${AppStrings.days(threshold)}',
                style: text.bodySmall?.copyWith(color: palette.onSurfaceMuted),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: AppRadii.pillAll,
            child: SizedBox(
              height: 6,
              child: ColoredBox(
                color: palette.surfaceSunken,
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: threshold == 0
                      ? 0
                      : (bestStreak / threshold).clamp(0.0, 1.0),
                  child: ColoredBox(color: accent),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AchievementsEmpty extends StatelessWidget {
  const AchievementsEmpty({super.key});

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Text(
          AppStrings.milestonesEmpty,
          style: text.bodyMedium?.copyWith(color: palette.onSurfaceMuted),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
