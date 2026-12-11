import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../providers/today_provider.dart';
import '../../../../shared/content/app_dates.dart';
import '../../../../shared/content/app_strings.dart';
import '../../../../shared/design/design.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/domain.dart';
import '../state/completion_controller.dart';
import '../../data/providers/habit_repository_providers.dart';
import '../providers/day_agenda_provider.dart';
import '../providers/habit_history_provider.dart';
import './settings_screen.dart';
import './share_card_screen.dart';
import './habit_detail_screen.dart';
import '../state/habit_editor_holder.dart';
import './habit_editor_screen.dart';
import '../state/today_holder.dart';
import '../state/today_state.dart';
import '../widgets/habit_card.dart';
import '../widgets/habit_card_skeleton.dart';
import '../widgets/week_strip.dart';

/// The home screen: the day, the week, and every habit's answer for it.
class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppPalette palette = context.palette;
    final Day today = ref.watch(todayProvider);
    final TodayState holder = ref.watch(todayHolderProvider);
    // The history load is the only thing that can be loading or fail. The agenda itself is
    // synchronous, derived from it — which is why switching days no longer flashes a skeleton.
    final AsyncValue<HabitHistory> history = ref.watch(habitHistoryProvider);
    final DayAgenda? agenda = ref.watch(dayAgendaProvider);
    final List<HabitDayEntry> visible = ref.watch(visibleEntriesProvider);
    final int dueCount = ref.watch(dueCountProvider);
    // The strip shows the selected day's hue; before any habit exists there is
    // no hue to borrow, so it falls back to the first offered hue.
    final double hue = visible.isNotEmpty
        ? visible.first.habit.hue
        : AppHabitHues.all.first;

    final Map<Day, double?> completion = weekProgress(
      entries: agenda?.entries ?? const <HabitDayEntry>[],
      weekStart: holder.selectedDay.startOfWeek(kDefaultWeekStartDay),
    );

    return Scaffold(
      backgroundColor: palette.background,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: FloatingActionButton(
          onPressed: () => _newHabit(context, ref),
          backgroundColor: palette.accent,
          foregroundColor: palette.onAccent,
          elevation: 0,
          highlightElevation: 0,
          shape: const CircleBorder(),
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
                onSettings: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const SettingsScreen(),
                  ),
                ),
                onShare: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ShareCardScreen(),
                  ),
                ),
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
                totalCount: agenda?.entries.length ?? 0,
                dueCount: dueCount,
                score: agenda?.overallScore,
                onFilter: (HabitFilter filter) =>
                    ref.read(todayHolderProvider.notifier).setFilter(filter),
              ),
              const SizedBox(height: AppSpacing.md),
              Expanded(
                // Only the history load has states to show. The agenda is synchronous, so a
                // day change never returns here.
                child: switch (history) {
                  AsyncError<HabitHistory>() => TodayError(
                    message: AppStrings.loadFailedBody,
                    onRetry: () => ref.invalidate(habitHistoryProvider),
                  ),
                  AsyncData<HabitHistory>() when agenda != null =>
                    agenda.isEmpty
                        ? TodayEmptyHabits(onAdd: () => _newHabit(context, ref))
                        : visible.isEmpty
                        ? const TodayAllDone()
                        : HabitList(
                            layout: holder.layout,
                            entries: visible,
                            onPrimary: (HabitDayEntry entry) =>
                                _primaryAction(context, ref, entry),
                            onOpen: (HabitDayEntry entry) =>
                                _openDetail(context, entry),
                            onReorder: (int from, int to) =>
                                _reorder(ref, visible, from, to),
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
  void _primaryAction(
    BuildContext context,
    WidgetRef ref,
    HabitDayEntry entry,
  ) {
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
  void _reorder(WidgetRef ref, List<HabitDayEntry> entries, int from, int to) {
    final List<String> ids = entries
        .map((HabitDayEntry entry) => entry.habit.id)
        .toList();
    // `onReorderItem` already gives the index after the removal, so no off-by-one
    // compensation is needed here. (The old `onReorder` required it.)
    final String moved = ids.removeAt(from);
    ids.insert(to.clamp(0, ids.length), moved);
    ref.read(habitRepositoryProvider).reorder(ids);
  }

  /// Opens the editor for a new habit.
  ///
  /// The form is prepared here, in a callback, because mutating the holder from the
  /// editor's initState is forbidden — that runs inside the build phase.
  void _newHabit(BuildContext context, WidgetRef ref) {
    ref.read(habitEditorHolderProvider.notifier).reset();
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const HabitEditorScreen()));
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

/// The wordmark, over the date.
///
/// A small amber disc and the app name: the brand gets one quiet line at the
/// top of the home screen, and the date headline below it stays the loudest
/// text on the page.
class TodayWordmark extends StatelessWidget {
  const TodayWordmark({super.key});

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: palette.warning,
            shape: BoxShape.circle,
          ),
          child: Icon(AppIcons.check, size: 13, color: palette.onWarning),
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(
          AppStrings.appName,
          style: text.bodyMedium?.copyWith(
            color: palette.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

/// Wordmark and actions on the first line, the date headline under them.
///
/// Settings used to be a sliders icon at the end of the *filter* row, wedged between the All/Due
/// control and the edge of the screen — a destructive-looking control in a row of filters. It
/// lives top-right now, with share, where every app puts them and where the reference puts them.
///
/// The score moved down beside the filter, so the headline belongs to the date alone.
class TodayHeader extends StatelessWidget {
  const TodayHeader({
    super.key,
    required this.title,
    required this.onSettings,
    this.onShare,
  });

  final String title;
  final VoidCallback onSettings;
  final VoidCallback? onShare;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            const TodayWordmark(),
            const Spacer(),
            if (onShare != null) ...<Widget>[
              AppCircleAction(
                icon: AppIcons.share,
                label: AppStrings.shareCard,
                onPressed: onShare,
              ),
              const SizedBox(width: AppSpacing.sm),
            ],
            AppCircleAction(
              icon: AppIcons.settings,
              label: AppStrings.settings,
              onPressed: onSettings,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          title,
          style: text.titleLarge?.copyWith(
            fontSize: AppTypeScale.titleXl,
            fontWeight: FontWeight.w800,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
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
    required this.score,
    required this.onFilter,
  });

  final HabitFilter filter;
  final int totalCount;
  final int dueCount;

  /// Shown on the right, under its own label.
  final int? score;

  final ValueChanged<HabitFilter> onFilter;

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
        // The score shares the filter line without a divider, and carries its
        // own name inside the pill — no separate label above it.
        ScorePill(
          score: score,
          onTap: () => showAppInfoDialog(
            context: context,
            title: AppStrings.scoreTitle,
            paragraphs: AppStrings.scoreParagraphs,
            footnote: AppStrings.scoreFootnote,
          ),
        ),
      ],
    );
  }
}

/// The score, in a pill with a gauge — one figure, framed.
class ScorePill extends StatelessWidget {
  const ScorePill({super.key, required this.score, required this.onTap});

  final int? score;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      label: AppStrings.scoreTitle,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: palette.warning.withValues(alpha: 0.28),
            borderRadius: AppRadii.mdAll,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                AppIcons.gauge,
                size: AppSizes.iconMd,
                color: palette.onSurface,
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                score == null
                    ? AppStrings.noValue
                    : '${AppDates.percent(score!)} ${AppStrings.scoreWord}',
                style: text.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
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
          AppTextAction(label: AppStrings.retry, onPressed: onRetry),
        ],
      ),
    );
  }
}

/// The habit list, in whichever shape the user picked.
class HabitList extends StatelessWidget {
  const HabitList({
    super.key,
    required this.layout,
    required this.entries,
    required this.onPrimary,
    required this.onOpen,
    required this.onReorder,
  });

  final HomeLayout layout;
  final List<HabitDayEntry> entries;
  final ValueChanged<HabitDayEntry> onPrimary;
  final ValueChanged<HabitDayEntry> onOpen;
  final void Function(int from, int to) onReorder;

  @override
  Widget build(BuildContext context) {
    switch (layout) {
      case HomeLayout.grid:
        return GridView.builder(
          padding: const EdgeInsets.only(bottom: AppSpacing.huge),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: AppSpacing.listGap,
            crossAxisSpacing: AppSpacing.listGap,
            mainAxisExtent: 108,
          ),
          itemCount: entries.length,
          itemBuilder: (BuildContext context, int index) => HabitCard(
            key: ValueKey<String>(entries[index].habit.id),
            entry: entries[index],
            compact: true,
            onToggle: () => onPrimary(entries[index]),
            onOpen: () => onOpen(entries[index]),
          ),
        );

      case HomeLayout.agenda:
        // Agenda answers "what is left", so it shows only what still wants something.
        final List<HabitDayEntry> pending = entries
            .where((HabitDayEntry entry) => entry.needsAttention)
            .toList(growable: false);
        if (pending.isEmpty) {
          return const TodayAllDone();
        }
        return ListView.separated(
          padding: const EdgeInsets.only(bottom: AppSpacing.huge),
          itemCount: pending.length,
          separatorBuilder: (_, _) =>
              const SizedBox(height: AppSpacing.listGap),
          itemBuilder: (BuildContext context, int index) => HabitCard(
            key: ValueKey<String>(pending[index].habit.id),
            entry: pending[index],
            compact: true,
            onToggle: () => onPrimary(pending[index]),
            onOpen: () => onOpen(pending[index]),
          ),
        );

      case HomeLayout.list:
        return ReorderableListView.builder(
          padding: const EdgeInsets.only(bottom: AppSpacing.huge),
          itemCount: entries.length,
          buildDefaultDragHandles: false,
          onReorderItem: onReorder,
          proxyDecorator:
              (Widget child, int index, Animation<double> animation) =>
                  AnimatedBuilder(
                    animation: animation,
                    builder: (BuildContext context, Widget? _) =>
                        Transform.scale(
                          scale: 1.02,
                          child: Material(
                            color: const Color(0x00000000),
                            elevation: 8 * animation.value,
                            borderRadius: AppRadii.lgAll,
                            child: child,
                          ),
                        ),
                  ),
          itemBuilder: (BuildContext context, int index) => Padding(
            key: ValueKey<String>(entries[index].habit.id),
            padding: const EdgeInsets.only(bottom: AppSpacing.listGap),
            child: ReorderableDelayedDragStartListener(
              index: index,
              child: HabitCard(
                entry: entries[index],
                onToggle: () => onPrimary(entries[index]),
                onOpen: () => onOpen(entries[index]),
              ),
            ),
          ),
        );
    }
  }
}
