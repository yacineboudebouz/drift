import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/content/app_strings.dart';
import '../../../../shared/design/design.dart';
import '../../../../shared/widgets/app_surface.dart';
import '../../data/providers/note_providers.dart';
import '../../domain/domain.dart';
import '../providers/habit_detail_provider.dart';
import '../widgets/milestone_timeline.dart';

/// Everything a habit has earned, as a chronology.
///
/// The same milestones the detail screen summarises, shown in full: the point of a
/// separate screen is that the badge ladder and the story deserve more room than one
/// section of a long page.
class AchievementsScreen extends ConsumerWidget {
  const AchievementsScreen({
    super.key,
    required this.habitId,
    required this.habitTitle,
    required this.hue,
  });

  final String habitId;
  final String habitTitle;
  final double hue;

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
              title: habitTitle,
              onClose: () => Navigator.of(context).pop(),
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

class AchievementsBody extends ConsumerWidget {
  const AchievementsBody({super.key, required this.entry});

  final HabitDayEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final Color accent = context.habitRampFor(entry.habit.hue).accent;

    final List<Note> notes =
        ref.watch(recentNotesProvider(entry.habit.id)).value ??
        const <Note>[];
    final List<Milestone> milestones = MilestoneRules.build(
      habit: entry.habit,
      history: entry.history,
      today: entry.day,
      notes: notes,
    );
    final List<TimelineRow> rows = groupMilestones(milestones);
    final int earned = AchievementRules.unlockedBy(entry.streak.best).length;
    final int total = AchievementRules.all.length;
    final Achievement? next = AchievementRules.nextAfter(entry.streak.best);

    return CustomScrollView(
      slivers: <Widget>[
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            0,
          ),
          sliver: SliverToBoxAdapter(
            child: AppSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Text(
                    '$earned',
                    style: text.displayMedium?.copyWith(color: accent),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      AppStrings.ofBadges(total),
                      style: text.bodySmall?.copyWith(
                        color: palette.onSurfaceMuted,
                      ),
                    ),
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
                      widthFactor: total == 0 ? 0 : earned / total,
                      child: ColoredBox(color: accent),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                next == null
                    ? AppStrings.allBadgesEarned
                    : AppStrings.daysToBadge(
                        AchievementRules.daysToNext(entry.streak.best) ?? 0,
                      ),
                style: text.bodySmall?.copyWith(
                  color: palette.onSurfaceMuted,
                ),
              ),
            ],
          ),
        ),
            ),
          ),
        if (rows.isEmpty)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.huge,
            ),
            sliver: SliverToBoxAdapter(
              child: Text(
                AppStrings.milestonesEmpty,
                style: text.bodySmall?.copyWith(color: palette.onSurfaceMuted),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.huge,
            ),
            sliver: SliverList.builder(
              itemCount: rows.length,
              itemBuilder: (BuildContext context, int index) {
                final TimelineRow row = rows[index];
                return switch (row) {
                  TimelineMonthRow(:final String label) => MonthHeaderTile(
                    label: label,
                  ),
                  TimelineMilestoneRow(:final Milestone milestone) =>
                    MilestoneTile(
                      milestone: milestone,
                      hue: entry.habit.hue,
                    ),
                };
              },
            ),
          ),
      ],
    );
  }
}

class AchievementsHeader extends StatelessWidget {
  const AchievementsHeader({super.key, required this.title, required this.onClose});

  final String title;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.sm,
        AppSpacing.lg,
        0,
      ),
      child: Row(
        children: <Widget>[
          Semantics(
            button: true,
            label: 'Back',
            excludeSemantics: true,
            child: GestureDetector(
              onTap: onClose,
              behavior: HitTestBehavior.opaque,
              child: SizedBox(
                width: AppSizes.tapTarget,
                height: AppSizes.tapTarget,
                child: Icon(AppIcons.back, color: palette.onSurface),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  AppStrings.achievements,
                  style: text.labelSmall?.copyWith(
                    color: palette.onSurfaceMuted,
                  ),
                ),
                Text(
                  title,
                  style: text.titleLarge,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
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
