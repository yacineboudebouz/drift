import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/content/app_dates.dart';
import '../../../../shared/content/app_strings.dart';
import '../../../../shared/design/design.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_confirm_dialog.dart';
import '../../../../shared/widgets/app_icon_action.dart';
import '../../../../shared/widgets/app_numeral.dart';
import '../../../../shared/widgets/app_pill.dart';
import '../../../../shared/widgets/app_surface.dart';
import '../../../../shared/widgets/app_text_action.dart';
import '../../data/repositories/habit_repository.dart';
import '../../data/providers/habit_repository_providers.dart';
import '../../data/providers/note_providers.dart';
import '../../domain/domain.dart';
import '../state/completion_controller.dart';
import '../providers/habit_detail_provider.dart';
import '../state/habit_editor_holder.dart';
import './habit_editor_screen.dart';
import './achievements_screen.dart';
import './statistics_screen.dart';
import '../widgets/milestone_timeline.dart';
import '../widgets/notes_section.dart';
import '../widgets/stat_fact.dart';

/// One habit, in full.
///
/// A collapsing hero, the numbers, today's action, and the story. Built from
/// slivers so the habit's colour can own the top of the screen and then get out of
/// the way — the header is decoration, and decoration should not cost you reading
/// room.
class HabitDetailScreen extends ConsumerWidget {
  const HabitDetailScreen({super.key, required this.habitId});

  final String habitId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<HabitDayEntry?> detail = ref.watch(
      habitDetailProvider(habitId),
    );

    return Scaffold(
      backgroundColor: context.palette.background,
      body: switch (detail) {
        AsyncData<HabitDayEntry?>(value: final HabitDayEntry? entry) =>
          entry == null
              ? const DetailMissing()
              : DetailSlivers(entry: entry),
        AsyncError<HabitDayEntry?>() => const DetailMissing(),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

/// The scrolling surface of the detail screen.
class DetailSlivers extends ConsumerWidget {
  const DetailSlivers({super.key, required this.entry});

  final HabitDayEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final Habit habit = entry.habit;

    final bool isBusy = ref
        .watch(completionControllerProvider(habit.id))
        .isLoading;
    final CompletionController controller = ref.read(
      completionControllerProvider(habit.id).notifier,
    );

    final List<Note> notes =
        ref.watch(recentNotesProvider(habit.id)).value ?? const <Note>[];
    final List<Milestone> milestones = MilestoneRules.build(
      habit: habit,
      history: entry.history,
      today: entry.day,
      notes: notes,
    );
    final List<TimelineRow> rows = groupMilestones(milestones);

    return CustomScrollView(
      slivers: <Widget>[
        SliverAppBar(
          pinned: true,
          expandedHeight: 196,
          backgroundColor: palette.background,
          surfaceTintColor: const Color(0x00000000),
          leadingWidth: 56,
          leading: Center(
            child: Semantics(
              button: true,
              label: 'Back',
              excludeSemantics: true,
              child: GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                behavior: HitTestBehavior.opaque,
                child: SizedBox(
                  width: AppSizes.tapTarget,
                  height: AppSizes.tapTarget,
                  child: Icon(AppIcons.back, color: palette.onSurface),
                ),
              ),
            ),
          ),
          actions: <Widget>[
            AppIconAction(
              icon: AppIcons.achievements,
              label: AppStrings.achievements,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => AchievementsScreen(
                    habitId: habit.id,
                    habitTitle: habit.title,
                    hue: habit.hue,
                  ),
                ),
              ),
            ),
            AppIconAction(
              icon: AppIcons.chart,
              label: AppStrings.statistics,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => StatisticsScreen(
                    habitId: habit.id,
                    habitTitle: habit.title,
                    hue: habit.hue,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.sm),
              child: Center(
                child: AppTextAction(
                  label: AppStrings.edit,
                  onPressed: () {
                    // Prepared here, in a callback, not in the editor's initState.
                    ref.read(habitEditorHolderProvider.notifier).load(habit);
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => HabitEditorScreen(habit: habit),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
          flexibleSpace: FlexibleSpaceBar(
            collapseMode: CollapseMode.parallax,
            titlePadding: const EdgeInsetsDirectional.only(
              start: 56,
              end: 16,
              bottom: 14,
            ),
            title: Text(
              habit.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.titleLarge,
            ),
            background: DetailHero(hue: habit.hue, iconIndex: habit.iconIndex),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            0,
          ),
          sliver: SliverToBoxAdapter(
            child: DetailStats(entry: entry),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            0,
          ),
          sliver: SliverToBoxAdapter(
            child: DetailAction(
              entry: entry,
              isBusy: isBusy,
              controller: controller,
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.xl,
            AppSpacing.lg,
            0,
          ),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  AppStrings.notes,
                  style: text.labelSmall?.copyWith(
                    color: palette.onSurfaceMuted,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                NotesSection(
                  habitId: habit.id,
                  habitTitle: habit.title,
                  day: entry.day,
                  hue: habit.hue,
                ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            0,
          ),
          sliver: SliverToBoxAdapter(
            child: Text(
              AppStrings.milestones,
              style: text.labelSmall?.copyWith(color: palette.onSurfaceMuted),
            ),
          ),
        ),
        if (rows.isEmpty)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              0,
            ),
            sliver: SliverToBoxAdapter(
              child: Text(
                AppStrings.milestonesEmpty,
                style: text.bodySmall?.copyWith(
                  color: palette.onSurfaceMuted,
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            sliver: SliverList.builder(
              itemCount: rows.length,
              itemBuilder: (BuildContext context, int index) =>
                  switch (rows[index]) {
                    TimelineMonthRow(:final String label) => MonthHeaderTile(
                      label: label,
                    ),
                    TimelineMilestoneRow(:final Milestone milestone) =>
                      MilestoneTile(milestone: milestone, hue: habit.hue),
                  },
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.xl,
            AppSpacing.lg,
            AppSpacing.huge,
          ),
          sliver: SliverToBoxAdapter(
            child: DangerZone(habitId: habit.id),
          ),
        ),
      ],
    );
  }
}

/// The habit's colour, owning the top of the screen.
///
/// One gradient and one soft bloom, both from the habit's own hue. No imagery —
/// the colour *is* the identity, and a second decoration would fight the title
/// that sits on top of it.
class DetailHero extends StatelessWidget {
  const DetailHero({super.key, required this.hue, required this.iconIndex});

  final double hue;
  final int iconIndex;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final Color accent = context.habitRampFor(hue).accent;

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[
                accent.withValues(alpha: 0.24),
                accent.withValues(alpha: 0.06),
                palette.background,
              ],
              stops: const <double>[0, 0.55, 1],
            ),
          ),
        ),
        Positioned(
          right: -40,
          top: -30,
          child: Container(
            width: 180,
            height: 180,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accent.withValues(alpha: 0.10),
            ),
          ),
        ),
        // The habit's glyph, large and quiet behind the title.
        Positioned(
          right: AppSpacing.lg,
          top: 64,
          child: Icon(
            AppHabitIcons.at(iconIndex),
            size: 44,
            color: accent.withValues(alpha: 0.55),
          ),
        ),
      ],
    );
  }
}

/// How the habit is doing, and how today reads.
///
/// The current streak is the headline; best and score are footnotes. Three equal
/// boxes would have said all three matter equally, which is not true and is the
/// shape every generated screen reaches for.
class DetailStats extends StatelessWidget {
  const DetailStats({super.key, required this.entry});

  final HabitDayEntry entry;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final Habit habit = entry.habit;
    final Color accent = context.habitRampFor(habit.hue).accent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  AppNumeral(
                    value: '${entry.streak.current}',
                    unit: AppStrings.days(entry.streak.current),
                    scale: AppNumeralScale.xl,
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    AppStrings.detailStreak,
                    style: text.labelSmall?.copyWith(
                      color: palette.onSurfaceMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                StatFact(
                  label: AppStrings.detailBest,
                  value: '${entry.streak.best}',
                ),
                const SizedBox(height: AppSpacing.xs),
                StatFact(
                  label: AppStrings.detailScore,
                  value: entry.score == null
                      ? AppStrings.noValue
                      : AppDates.percent(entry.score!.value),
                  valueColour: accent,
                ),
              ],
            ),
          ],
        ),
        if (habit.description.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.lg),
          Text(habit.description, style: text.bodyMedium),
        ],
        const SizedBox(height: AppSpacing.md),
        Row(
          children: <Widget>[
            if (entry.isSatisfied || (habit.isQuit && !entry.isSatisfied))
              AppPill(
                label: habit.isQuit
                    ? (entry.isSatisfied
                          ? AppStrings.statusClean
                          : AppStrings.statusSlipped)
                    : AppStrings.statusDone,
                tone: habit.isQuit && !entry.isSatisfied
                    ? AppPillTone.danger
                    : AppPillTone.accent,
                hue: habit.hue,
              ),
          ],
        ),
      ],
    );
  }
}

/// Whatever this habit actually wants from you today.
class DetailAction extends StatelessWidget {
  const DetailAction({
    super.key,
    required this.entry,
    required this.isBusy,
    required this.controller,
  });

  final HabitDayEntry entry;
  final bool isBusy;
  final CompletionController controller;

  @override
  Widget build(BuildContext context) {
    final Habit habit = entry.habit;

    if (habit.isQuit) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          AppButton(
            label: entry.isSatisfied
                ? AppStrings.markSlip
                : AppStrings.undoSlip,
            icon: entry.isSatisfied ? AppIcons.slip : AppIcons.busy,
            isBusy: isBusy,
            onPressed: () => entry.isSatisfied
                ? controller.markSlip(entry)
                : controller.undoSlip(entry),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            AppStrings.detailQuitHint,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: context.palette.onSurfaceMuted,
            ),
          ),
        ],
      );
    }

    return switch (habit.tracking) {
      TrackingType.tick => AppButton(
        label: entry.isSatisfied ? AppStrings.statusDone : AppStrings.permitted,
        icon: AppIcons.check,
        isBusy: isBusy,
        onPressed: () => controller.toggleTick(entry),
      ),
      TrackingType.count => CountControl(entry: entry, controller: controller),
      TrackingType.checklist => ChecklistControl(
        entry: entry,
        controller: controller,
      ),
    };
  }
}

/// Every item, tickable in place.
class ChecklistControl extends StatelessWidget {
  const ChecklistControl({
    super.key,
    required this.entry,
    required this.controller,
  });

  final HabitDayEntry entry;
  final CompletionController controller;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final Set<String> done =
        entry.log?.doneChecklistItemIds ?? const <String>{};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (final String item in entry.habit.checklistItemIds)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Semantics(
              button: true,
              checked: done.contains(item),
              label: item,
              child: GestureDetector(
                onTap: () => controller.toggleChecklistItem(entry, item),
                behavior: HitTestBehavior.opaque,
                child: AppSurface(
                  tone: done.contains(item)
                      ? AppSurfaceTone.base
                      : AppSurfaceTone.sunken,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.md,
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        done.contains(item)
                            ? Icons.check_box_rounded
                            : Icons.check_box_outline_blank_rounded,
                        size: AppSizes.iconMd,
                        color: done.contains(item)
                            ? context.habitRampFor(entry.habit.hue).accent
                            : palette.onSurfaceMuted,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          item,
                          style: text.bodyMedium,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          AppStrings.detailChecklistHint,
          style: text.bodySmall?.copyWith(color: palette.onSurfaceMuted),
        ),
      ],
    );
  }
}

/// A running total against an optional goal.
class CountControl extends StatelessWidget {
  const CountControl({
    super.key,
    required this.entry,
    required this.controller,
  });

  final HabitDayEntry entry;
  final CompletionController controller;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final int count = entry.log?.count ?? 0;
    final int? goal = entry.habit.countGoalFor(entry.log);
    final String unit = entry.habit.countUnit;

    return AppSurface(
      tone: AppSurfaceTone.sunken,
      child: Row(
        children: <Widget>[
          StepButton(
            icon: AppIcons.minus,
            isEnabled: count > 0,
            onPressed: () => controller.removeStep(entry),
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  '$count',
                  style: text.displayMedium,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  goal == null
                      ? (unit.isEmpty ? AppStrings.detailCountHint : unit)
                      : '/ $goal${unit.isEmpty ? '' : ' $unit'}',
                  style: text.bodySmall?.copyWith(
                    color: palette.onSurfaceMuted,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          StepButton(
            icon: AppIcons.add,
            isEnabled: true,
            onPressed: () => controller.addStep(entry),
          ),
        ],
      ),
    );
  }
}

class StepButton extends StatelessWidget {
  const StepButton({
    super.key,
    required this.icon,
    required this.isEnabled,
    required this.onPressed,
  });

  final IconData icon;
  final bool isEnabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: isEnabled,
      child: GestureDetector(
        onTap: isEnabled ? onPressed : null,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: AppSizes.tapTarget,
          height: AppSizes.tapTarget,
          child: Icon(
            icon,
            size: AppSizes.iconLg,
            color: isEnabled
                ? context.palette.onSurface
                : context.palette.onSurfaceDisabled,
          ),
        ),
      ),
    );
  }
}

/// Archive and delete, kept apart from the daily controls on purpose.
class DangerZone extends ConsumerWidget {
  const DangerZone({super.key, required this.habitId});

  final String habitId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final HabitRepository repository = ref.read(habitRepositoryProvider);

    return Row(
      children: <Widget>[
        Expanded(
          child: AppButton(
            label: AppStrings.detailArchive,
            onPressed: () async {
              await repository.setArchived(habitId, archived: true);
              if (context.mounted) {
                Navigator.of(context).pop();
              }
            },
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: AppButton(
            label: AppStrings.detailDelete,
            onPressed: () async {
              final bool confirmed = await showAppConfirmDialog(
                context: context,
                title: AppStrings.deleteTitle,
                body: AppStrings.deleteBody,
                confirmLabel: AppStrings.detailDelete,
                isDestructive: true,
              );
              if (!confirmed) {
                return;
              }
              await repository.delete(habitId);
              if (context.mounted) {
                Navigator.of(context).pop();
              }
            },
          ),
        ),
      ],
    );
  }
}

/// The habit is gone — deleted elsewhere, or never existed.
class DetailMissing extends StatelessWidget {
  const DetailMissing({super.key});

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(AppIcons.failure, color: palette.onSurfaceMuted),
            const SizedBox(height: AppSpacing.sm),
            Text(AppStrings.detailNotFound, style: text.titleLarge),
            const SizedBox(height: AppSpacing.xs),
            Text(
              AppStrings.detailNotFoundBody,
              style: text.bodyMedium?.copyWith(color: palette.onSurfaceMuted),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
