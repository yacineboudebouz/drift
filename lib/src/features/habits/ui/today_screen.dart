import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../providers/today_provider.dart';
import '../../../shared/content/app_dates.dart';
import '../../../shared/content/app_strings.dart';
import '../../../shared/design/design.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/widgets.dart';
import '../domain/domain.dart';
import 'completion_controller.dart';
import '../data/habit_repository_providers.dart';
import 'archive_provider.dart';
import 'categories_screen.dart';
import 'theme_controller.dart';
import 'archive_screen.dart';
import 'day_agenda_provider.dart';
import 'habit_detail_screen.dart';
import 'habit_editor_holder.dart';
import 'habit_editor_screen.dart';
import 'today_holder.dart';
import 'today_state.dart';
import 'widgets/habit_card.dart';
import 'widgets/habit_card_skeleton.dart';
import 'widgets/week_strip.dart';

/// The home screen: the day, the week, and every habit's answer for it.
class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppPalette palette = context.palette;
    final Day today = ref.watch(todayProvider);
    final TodayState holder = ref.watch(todayHolderProvider);
    final AsyncValue<DayAgenda> agenda = ref.watch(dayAgendaProvider);
    final List<HabitDayEntry> visible = ref.watch(visibleEntriesProvider);
    final int dueCount = ref.watch(dueCountProvider);
    final int archivedCount =
        ref.watch(archivedHabitsProvider).value?.length ?? 0;
    final ThemeMode themeMode =
        ref.watch(themeControllerProvider).value ??
        ThemeController.defaultMode;
    // The strip shows the selected day's hue; before any habit exists there is
    // no hue to borrow, so it falls back to the first offered hue.
    final double hue = visible.isNotEmpty
        ? visible.first.habit.hue
        : AppHabitHues.all.first;

    final Map<Day, double?> completion = weekProgress(
      entries: agenda.value?.entries ?? const <HabitDayEntry>[],
      weekStart: holder.selectedDay.startOfWeek(kDefaultWeekStartDay),
    );

    return Scaffold(
      backgroundColor: palette.background,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: FloatingActionButton(
          onPressed: () {
            ref.read(habitEditorHolderProvider.notifier).reset();
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const HabitEditorScreen(),
              ),
            );
          },
          backgroundColor: palette.onSurface,
          foregroundColor: palette.background,
          elevation: 0,
          highlightElevation: 0,
          shape: const RoundedRectangleBorder(borderRadius: AppRadii.lgAll),
          child: const Icon(AppIcons.add),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: AppSpacing.screenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const SizedBox(height: AppSpacing.sm),
              TodayHeader(
                title: AppDates.dayHeader(holder.selectedDay, today),
                score: agenda.value?.overallScore,
              ),
              const SizedBox(height: AppSpacing.lg),
              WeekStrip(
                selectedDay: holder.selectedDay,
                today: today,
                hue: hue,
                completion: completion,
                onSelect: (Day day) =>
                    ref.read(todayHolderProvider.notifier).selectDay(day),
              ),
              const SizedBox(height: AppSpacing.lg),
              TodayFilterRow(
                filter: holder.filter,
                totalCount: agenda.value?.entries.length ?? 0,
                dueCount: dueCount,
                archivedCount: archivedCount,
                appearanceLabel: switch (themeMode) {
                  ThemeMode.dark => AppStrings.appearanceDark,
                  ThemeMode.light => AppStrings.appearanceLight,
                  ThemeMode.system => AppStrings.appearanceSystem,
                },
                onCycleAppearance: () =>
                    ref.read(themeControllerProvider.notifier).cycle(),
                onCategories: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const CategoriesScreen(),
                  ),
                ),
                onFilter: (HabitFilter filter) =>
                    ref.read(todayHolderProvider.notifier).setFilter(filter),
                onArchive: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ArchiveScreen(),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Expanded(
                child: switch (agenda) {
                  AsyncData<DayAgenda>(value: final DayAgenda value) =>
                    value.isEmpty
                        ? TodayEmptyHabits(
                            onAdd: () {
                              ref
                                  .read(habitEditorHolderProvider.notifier)
                                  .reset();
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const HabitEditorScreen(),
                                ),
                              );
                            },
                          )
                        : visible.isEmpty
                        ? const TodayAllDone()
                        : ReorderableListView.builder(
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.huge,
                            ),
                            itemCount: visible.length,
                            // Long-press to drag: the card's tap still completes the
                            // habit, and reordering needs no mode and no new screen.
                            buildDefaultDragHandles: false,
                            // Reordering inside a filtered list would mean moving a
                            // row relative to rows you cannot see.
                            onReorderItem: holder.filter == HabitFilter.all
                                ? (int from, int to) =>
                                      _reorder(ref, visible, from, to)
                                : (_, _) {},
                            proxyDecorator: _liftedCard,
                            itemBuilder: (BuildContext context, int index) {
                              final HabitDayEntry entry = visible[index];
                              return Padding(
                                key: ValueKey<String>(entry.habit.id),
                                padding: const EdgeInsets.only(
                                  bottom: AppSpacing.listGap,
                                ),
                                child: ReorderableDelayedDragStartListener(
                                  index: index,
                                  child: HabitCard(
                                    entry: entry,
                                    onToggle: () =>
                                        _primaryAction(context, ref, entry),
                                    onOpen: () => _openDetail(context, entry),
                                  ),
                                ),
                              );
                            },
                          ),
                  AsyncError<DayAgenda>() => TodayError(
                    message: AppStrings.loadFailedBody,
                    onRetry: () => ref.invalidate(dayAgendaProvider),
                  ),
                  _ => const TodayLoading(),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// What a row's action button does.
  ///
  /// For a checklist there is no single done state — it is complete only when
  /// every item is ticked — so the action opens the habit instead of pretending
  /// a tap means anything.
  void _primaryAction(BuildContext context, WidgetRef ref, HabitDayEntry entry) {
    if (!entry.isQuit && entry.habit.tracking == TrackingType.checklist) {
      _openDetail(context, entry);
      return;
    }
    _toggle(ref, entry);
  }

  /// Persists a drag, then lets the stream re-render the new order.
  ///
  /// No local reordering here: the database is the source of truth, and the list
  /// follows it. Reordering the list in place as well would be a second truth that
  /// disagrees for one frame.
  void _reorder(
    WidgetRef ref,
    List<HabitDayEntry> entries,
    int from,
    int to,
  ) {
    final List<String> ids = entries
        .map((HabitDayEntry entry) => entry.habit.id)
        .toList();
    // `onReorderItem` already gives the index after the removal, so no off-by-one
    // compensation is needed here. (The old `onReorder` required it.)
    final String moved = ids.removeAt(from);
    ids.insert(to.clamp(0, ids.length), moved);
    ref.read(habitRepositoryProvider).reorder(ids);
  }

  /// A dragged card, lifted: it has to leave the list visually or the drag reads as
  /// a scroll.
  Widget _liftedCard(Widget child, int index, Animation<double> animation) {
    return AnimatedBuilder(
      animation: animation,
      builder: (BuildContext context, Widget? _) => Transform.scale(
        scale: 1.02,
        child: Material(
          color: const Color(0x00000000),
          elevation: 8 * animation.value,
          borderRadius: AppRadii.lgAll,
          child: child,
        ),
      ),
    );
  }

  void _openDetail(BuildContext context, HabitDayEntry entry) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => HabitDetailScreen(habitId: entry.habit.id),
      ),
    );
  }

  void _toggle(WidgetRef ref, HabitDayEntry entry) {
    final CompletionController controller = ref.read(
      completionControllerProvider(entry.habit.id).notifier,
    );
    if (entry.isQuit) {
      if (entry.isSatisfied) {
        controller.markSlip(entry);
      } else {
        controller.undoSlip(entry);
      }
      return;
    }
    switch (entry.habit.tracking) {
      case TrackingType.tick:
        controller.toggleTick(entry);
      case TrackingType.count:
        if (entry.isSatisfied) {
          controller.setCount(entry, 0);
        } else {
          controller.addStep(entry);
        }
      case TrackingType.checklist:
        // Unreachable: `_primaryAction` routes checklists to the detail screen.
        return;
    }
  }
}

/// Date and score. The two things that are true regardless of what is below.
class TodayHeader extends StatelessWidget {
  const TodayHeader({super.key, required this.title, required this.score});

  final String title;
  final int? score;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Text(
            title,
            style: text.titleLarge,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              AppStrings.habitScore,
              style: text.labelSmall?.copyWith(color: palette.onSurfaceMuted),
            ),
            const SizedBox(height: AppSpacing.xxs),
            AppNumeral(
              value: score == null
                  ? AppStrings.noValue
                  : AppDates.percent(score!),
              scale: AppNumeralScale.lg,
            ),
          ],
        ),
      ],
    );
  }
}

/// All / Due, and the counts they describe from the same source.
class TodayFilterRow extends StatelessWidget {
  const TodayFilterRow({
    super.key,
    required this.filter,
    required this.totalCount,
    required this.dueCount,
    required this.archivedCount,
    required this.appearanceLabel,
    required this.onFilter,
    required this.onArchive,
    required this.onCycleAppearance,
    required this.onCategories,
  });

  final HabitFilter filter;
  final int totalCount;
  final int dueCount;

  /// Zero hides the archive entry: a door to an empty room is clutter.
  final int archivedCount;

  final String appearanceLabel;
  final ValueChanged<HabitFilter> onFilter;
  final VoidCallback onArchive;
  final VoidCallback onCycleAppearance;
  final VoidCallback onCategories;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        AppPill(
          label: AppStrings.filterAll,
          trailingCount: totalCount,
          isSelected: filter == HabitFilter.all,
          onTap: () => onFilter(HabitFilter.all),
        ),
        const SizedBox(width: AppSpacing.sm),
        AppPill(
          label: AppStrings.filterDue,
          trailingCount: dueCount,
          isSelected: filter == HabitFilter.due,
          onTap: () => onFilter(HabitFilter.due),
        ),
        const Spacer(),
        AppIconAction(
          icon: AppIcons.categories,
          label: AppStrings.categories,
          onPressed: onCategories,
        ),
        AppIconAction(
          icon: AppIcons.appearance,
          label: appearanceLabel,
          onPressed: onCycleAppearance,
        ),
        if (archivedCount > 0) ...<Widget>[
          const SizedBox(width: AppSpacing.xs),
          AppPill(
            label: AppStrings.archive,
            trailingCount: archivedCount,
            onTap: onArchive,
          ),
        ],
      ],
    );
  }
}

/// Waiting on the first read.
///
/// Skeletons, not a spinner: the rows keep their final shape, so the list does not
/// jump when the data lands. Three is enough to suggest a list without pretending
/// to know how many habits there are.
class TodayLoading extends StatelessWidget {
  const TodayLoading({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      itemCount: 3,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.listGap),
      itemBuilder: (_, _) => const HabitCardSkeleton(),
    );
  }
}

/// No habits at all. Says what would be here, and offers the one action that
/// makes it appear.
class TodayEmptyHabits extends StatelessWidget {
  const TodayEmptyHabits({super.key, required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(AppStrings.emptyTitle, style: text.titleLarge),
          const SizedBox(height: AppSpacing.sm),
          Text(
            AppStrings.emptyBody,
            style: text.bodyMedium?.copyWith(color: palette.onSurfaceMuted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xl),
          AppButton(
            label: AppStrings.emptyAction,
            icon: AppIcons.add,
            expand: false,
            onPressed: onAdd,
          ),
        ],
      ),
    );
  }
}

/// The day is clear.
class TodayAllDone extends StatelessWidget {
  const TodayAllDone({super.key});

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(AppStrings.dayCompleteTitle, style: text.titleLarge),
          const SizedBox(height: AppSpacing.sm),
          Text(
            AppStrings.dayCompleteBody,
            style: text.bodyMedium?.copyWith(color: palette.onSurfaceMuted),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

/// The read failed. Names the thing and offers the retry.
class TodayError extends StatelessWidget {
  const TodayError({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(AppIcons.failure, color: palette.danger),
          const SizedBox(height: AppSpacing.sm),
          Text(AppStrings.loadFailedTitle, style: text.titleLarge),
          const SizedBox(height: AppSpacing.xs),
          Text(
            message,
            style: text.bodyMedium?.copyWith(color: palette.onSurfaceMuted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.lg),
          TextButton(onPressed: onRetry, child: const Text(AppStrings.retry)),
        ],
      ),
    );
  }
}
