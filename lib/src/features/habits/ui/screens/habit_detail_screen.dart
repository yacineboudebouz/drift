import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/content/app_dates.dart';
import '../../../../shared/content/app_strings.dart';
import '../../../../shared/design/design.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_confirm_dialog.dart';
import '../../../../shared/widgets/app_circle_action.dart';
import '../../../../shared/widgets/app_numeral.dart';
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
import '../widgets/check_days_sheet.dart';
import '../widgets/milestone_timeline.dart';
import '../widgets/notes_section.dart';

/// One habit, in full.
///
/// A fixed tinted header, the numbers, today's action, and the story in a
/// plain scrolling list underneath. The header never collapses: the
/// habit's identity stays on screen while its history scrolls.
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
      // No SafeArea here: the tinted header bleeds to the top edge of the
      // screen and insets its own content below the status bar.
      body: switch (detail) {
        AsyncData<HabitDayEntry?>(value: final HabitDayEntry? entry) =>
          entry == null ? const DetailMissing() : DetailSlivers(entry: entry),
        AsyncError<HabitDayEntry?>() => const DetailMissing(),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

/// The scrolling surface of the detail screen.
///
/// Holds the day the action applies to. It defaults to today ([entry]) and
/// can be moved to an earlier day with [DayFocusControl]; everything except
/// the action — stats, milestones, notes — stays anchored to today, so
/// browsing a past day never rewrites what the habit reports about itself.
class DetailSlivers extends ConsumerStatefulWidget {
  const DetailSlivers({super.key, required this.entry});

  final HabitDayEntry entry;

  @override
  ConsumerState<DetailSlivers> createState() => _DetailSliversState();
}

class _DetailSliversState extends ConsumerState<DetailSlivers> {
  /// The day being checked. Null means today — the entry as provided.
  Day? _focusedDay;

  /// The check-days calendar, and what its confirmed days do.
  ///
  /// A tick habit marks them all done in one write and stays on today; any
  /// other tracking type cannot be marked done by fiat, so the single picked
  /// day becomes the focused day and the action below applies to it.
  Future<void> _openCheckDays() async {
    final HabitDayEntry entry = widget.entry;
    final Day focusedDay = _focusedDay ?? entry.day;
    final Set<Day>? picked = await showCheckDaysSheet(
      context,
      entry: entry,
      focusedDay: focusedDay,
    );
    if (!mounted || picked == null || picked.isEmpty) {
      return;
    }
    final Habit habit = entry.habit;
    if (habit.tracking == TrackingType.tick && !habit.isQuit) {
      final CompletionController controller = ref.read(
        completionControllerProvider(habit.id).notifier,
      );
      await controller.markTickedOnDays(entry, picked);
    } else {
      setState(() => _focusedDay = picked.first);
    }
  }

  @override
  Widget build(BuildContext context) {
    final HabitDayEntry entry = widget.entry;
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final Habit habit = entry.habit;

    final Day focusedDay = _focusedDay ?? entry.day;
    final HabitDayEntry focusedEntry = focusedDay.isSameDayAs(entry.day)
        ? entry
        : const DayAgendaBuilder()
              .build(
                habits: <Habit>[entry.habit],
                logsByHabit: <String, Map<Day, DayLog>>{
                  entry.habit.id: entry.history,
                },
                day: focusedDay,
                historyEnd: entry.historyEnd,
              )
              .entries
              .first;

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
    final Day captionDay = milestones.isEmpty
        ? entry.day
        : milestones.first.day;

    // A fixed header over a scrolling list — no collapsing sliver. The
    // habit's identity stays put while its story scrolls underneath.
    return Column(
      children: <Widget>[
        DetailHeader(
          entry: entry,
          onBack: () => Navigator.of(context).pop(),
          onAchievements: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => AchievementsScreen(
                habitId: habit.id,
                habitTitle: habit.title,
                hue: habit.hue,
                iconIndex: habit.iconIndex,
              ),
            ),
          ),
          onStatistics: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => StatisticsScreen(
                habitId: habit.id,
                habitTitle: habit.title,
                hue: habit.hue,
                iconIndex: habit.iconIndex,
              ),
            ),
          ),
          onEdit: () {
            // Prepared here, in a callback, not in the editor's initState.
            ref.read(habitEditorHolderProvider.notifier).load(habit);
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => HabitEditorScreen(habit: habit),
              ),
            );
          },
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.huge,
            ),
            children: <Widget>[
              DetailStats(entry: entry),
              const SizedBox(height: AppSpacing.xl),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  DayFocusControl(
                    entry: entry,
                    focusedDay: focusedDay,
                    onSelectDay: (Day day) => setState(() => _focusedDay = day),
                    onOpenCheckDays: _openCheckDays,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  DetailAction(
                    entry: focusedEntry,
                    isBusy: isBusy,
                    controller: controller,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              // The section carries its own heading row (Notes + New note) so
              // the pill can sit opposite the label it belongs to.
              NotesSection(
                habitId: habit.id,
                habitTitle: habit.title,
                day: entry.day,
                hue: habit.hue,
              ),
              const SizedBox(height: AppSpacing.xl),
              Row(
                children: <Widget>[
                  Text(
                    AppStrings.milestones,
                    style: text.labelLarge?.copyWith(
                      color: palette.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${AppDates.monthLong(captionDay)} ${captionDay.year}',
                    style: text.bodySmall?.copyWith(
                      color: palette.onSurfaceMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              if (milestones.isEmpty)
                Text(
                  AppStrings.milestonesEmpty,
                  style: text.bodySmall?.copyWith(
                    color: palette.onSurfaceMuted,
                  ),
                )
              else
                for (int index = 0; index < milestones.length; index++)
                  MilestoneTile(
                    milestone: milestones[index],
                    hue: habit.hue,
                    isFirst: index == 0,
                  ),
              const SizedBox(height: AppSpacing.xl),
              DangerZone(habitId: habit.id),
            ],
          ),
        ),
      ],
    );
  }
}

/// The habit's colour, owning the top of the screen — fixed, not collapsing.
///
/// One flat tint — the habit's palest ramp step — with rounded bottom
/// corners, so the header reads as a card over the page. Back and the two
/// circle actions sit on its first row; the status pill, title and glyph
/// disc follow under them. Nothing here scrolls away: the list below
/// moves, the habit's identity stays put.
class DetailHeader extends StatelessWidget {
  const DetailHeader({
    super.key,
    required this.entry,
    required this.onBack,
    required this.onAchievements,
    required this.onStatistics,
    required this.onEdit,
  });

  final HabitDayEntry entry;
  final VoidCallback onBack;
  final VoidCallback onAchievements;
  final VoidCallback onStatistics;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final Habit habit = entry.habit;
    final HabitColorRamp ramp = context.habitRampFor(habit.hue);
    final double topInset = MediaQuery.paddingOf(context).top;

    return ClipRRect(
      borderRadius: const BorderRadius.only(
        bottomLeft: Radius.circular(24),
        bottomRight: Radius.circular(24),
      ),
      child: ColoredBox(
        color: ramp.weakest,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            // Below the status bar: the tint itself bleeds to the top edge
            // of the screen, its content starts here.
            topInset + AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  AppCircleAction(
                    icon: AppIcons.back,
                    label: AppStrings.back,
                    onPressed: onBack,
                  ),
                  const Spacer(),
                  AppCircleAction(
                    icon: AppIcons.achievements,
                    label: AppStrings.achievements,
                    onPressed: onAchievements,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  AppCircleAction(
                    icon: AppIcons.chart,
                    label: AppStrings.statistics,
                    onPressed: onStatistics,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Semantics(
                    button: true,
                    label: AppStrings.edit,
                    excludeSemantics: true,
                    child: GestureDetector(
                      onTap: onEdit,
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        height: 44,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                        ),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: palette.surface,
                          borderRadius: AppRadii.pillAll,
                          border: Border.all(
                            color: palette.border,
                            width: AppSizes.hairline,
                          ),
                        ),
                        child: Text(
                          AppStrings.edit,
                          style: text.bodyLarge?.copyWith(
                            color: palette.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        if (habit.isQuit || entry.isSatisfied) ...<Widget>[
                          DetailStatusPill(entry: entry),
                          const SizedBox(height: AppSpacing.xs),
                        ],
                        Text(
                          habit.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.titleLarge?.copyWith(
                            color: palette.onSurface,
                            fontSize: AppTypeScale.titleXl,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: palette.surface,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      AppHabitIcons.at(habit.iconIndex),
                      size: 26,
                      color: ramp.accent,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Today's verdict on this habit, as a pill above its title.
///
/// A build habit earns it by being done; a quit habit always wears one —
/// clean in its own colour, slipped in danger — because for quit habits
/// both states are news.
class DetailStatusPill extends StatelessWidget {
  const DetailStatusPill({super.key, required this.entry});

  final HabitDayEntry entry;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final Habit habit = entry.habit;
    final bool slipped = habit.isQuit && !entry.isSatisfied;

    final Color background = slipped
        ? palette.danger
        : habit.isQuit
        ? context.habitRampFor(habit.hue).accent
        : palette.accent;
    final Color foreground = slipped
        ? palette.onDanger
        : habit.isQuit
        ? palette.background
        : palette.onAccent;
    final String label = slipped
        ? AppStrings.statusSlipped
        : habit.isQuit
        ? AppStrings.statusClean
        : AppStrings.doneToday;

    return Container(
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadii.pillAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            slipped ? AppIcons.slip : AppIcons.check,
            size: 14,
            color: foreground,
          ),
          const SizedBox(width: AppSpacing.xs),
          Text(
            label,
            style: text.labelLarge?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// The habit's numbers, as two cards: streak on paper, score on amber.
///
/// The score card is the pale amber of the home pill it feeds — same number,
/// same colour, so the two screens read as one system.
class DetailStats extends StatelessWidget {
  const DetailStats({super.key, required this.entry});

  final HabitDayEntry entry;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final Habit habit = entry.habit;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        IntrinsicHeight(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 96),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  child: AppSurface(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          AppStrings.detailStreak,
                          style: text.bodySmall?.copyWith(
                            color: palette.onSurfaceMuted,
                          ),
                        ),
                        const Spacer(),
                        AppNumeral(
                          value: '${entry.streak.current}',
                          unit: AppStrings.days(entry.streak.current),
                          scale: AppNumeralScale.lg,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: AppSurface(
                    fillColor: palette.warning.withValues(alpha: 0.28),
                    borderColor: const Color(0x00000000),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Text(
                              AppStrings.detailScore,
                              style: text.bodySmall?.copyWith(
                                color: palette.onSurface,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              AppStrings.bestLine(entry.streak.best),
                              style: text.bodySmall?.copyWith(
                                color: palette.onSurfaceMuted,
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        AppNumeral(
                          value: entry.score == null
                              ? AppStrings.noValue
                              : AppDates.percent(entry.score!.value),
                          scale: AppNumeralScale.lg,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (habit.description.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.md),
          Text(habit.description, style: text.bodyMedium),
        ],
      ],
    );
  }
}

/// Which day the action below applies to, and the way to other days.
///
/// The chip shows the focused day; tapping it opens the check-days calendar
/// (see [showCheckDaysSheet]), where past days — including days before the
/// habit's start day, which re-base the habit when checked — can be picked.
/// When the focused day is before the habit began, that is said out loud
/// rather than left for the user to wonder whether the tap did anything.
class DayFocusControl extends StatelessWidget {
  const DayFocusControl({
    super.key,
    required this.entry,
    required this.focusedDay,
    required this.onSelectDay,
    required this.onOpenCheckDays,
  });

  /// Today's entry: the anchor for the habit and for today itself.
  final HabitDayEntry entry;

  final Day focusedDay;
  final ValueChanged<Day> onSelectDay;
  final VoidCallback onOpenCheckDays;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final Day today = entry.historyEnd;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          AppStrings.detailCheckOtherDates,
          style: text.labelLarge?.copyWith(
            color: palette.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: <Widget>[
            Expanded(
              child: AppSurface(
                tone: AppSurfaceTone.sunken,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                onTap: onOpenCheckDays,
                child: Row(
                  children: <Widget>[
                    Icon(
                      AppIcons.calendar,
                      size: AppSizes.iconMd,
                      color: palette.onSurface,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        AppDates.dayHeader(focusedDay, today),
                        style: text.bodyLarge,
                      ),
                    ),
                    Icon(
                      AppIcons.chevron,
                      size: AppSizes.iconSm,
                      color: palette.onSurfaceMuted,
                    ),
                  ],
                ),
              ),
            ),
            if (!focusedDay.isSameDayAs(today)) ...<Widget>[
              const SizedBox(width: AppSpacing.sm),
              AppTextAction(
                label: AppStrings.detailBackToToday,
                onPressed: () => onSelectDay(today),
              ),
            ],
          ],
        ),
        if (focusedDay.isBefore(entry.habit.startDay)) ...<Widget>[
          const SizedBox(height: AppSpacing.xs),
          Text(
            AppStrings.detailBeforeStartHint,
            style: text.bodySmall?.copyWith(color: palette.onSurfaceMuted),
          ),
        ],
      ],
    );
  }
}

/// Whatever this habit actually wants from you on the focused day — today,
/// or the earlier day picked in [DayFocusControl] above it.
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
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: context.palette.onSurfaceMuted),
          ),
        ],
      );
    }

    return switch (habit.tracking) {
      TrackingType.tick => AppButton(
        label: entry.isSatisfied ? AppStrings.statusDone : AppStrings.permitted,
        tone: AppButtonTone.success,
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
                Text('$count', style: text.displayMedium),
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
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;

    Widget pill({
      required IconData icon,
      required String label,
      required Color background,
      required Color foreground,
      required VoidCallback onTap,
    }) => Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: background,
            borderRadius: AppRadii.pillAll,
            border: Border.all(color: palette.border, width: AppSizes.hairline),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 18, color: foreground),
              const SizedBox(width: AppSpacing.xs),
              Text(
                label,
                style: text.bodyLarge?.copyWith(
                  color: foreground,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return Row(
      children: <Widget>[
        Expanded(
          child: pill(
            icon: AppIcons.archive,
            label: AppStrings.detailArchive,
            background: palette.surface,
            foreground: palette.onSurface,
            onTap: () async {
              await repository.setArchived(habitId, archived: true);
              if (context.mounted) {
                Navigator.of(context).pop();
              }
            },
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: pill(
            icon: AppIcons.delete,
            label: AppStrings.detailDelete,
            background: palette.danger.withValues(alpha: 0.14),
            foreground: palette.danger,
            onTap: () async {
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
