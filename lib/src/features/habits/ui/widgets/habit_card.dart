import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/content/app_strings.dart';
import '../../../../shared/design/design.dart';
import '../../../../shared/widgets/app_surface.dart';
import '../../domain/domain.dart';
import '../state/completion_controller.dart';
import './heat_grid.dart';

/// One habit on the home screen.
///
/// Three questions answered without being read: is it mine (the spine), where am I
/// (the streak), how has it been going (the grid). The action sits in the same
/// place on every row.
///
/// The identity is a **spine on the left edge**, not a badge beside the title. A
/// coloured disc before every name is the most common shape in generated UI — it
/// decorates the row without telling you anything the colour was not already
/// saying. A spine files the row, the way a ledger tab does, and it costs no
/// horizontal space.
class HabitCard extends ConsumerWidget {
  const HabitCard({
    super.key,
    required this.entry,
    required this.onToggle,
    this.onOpen,
    this.compact = false,
  });

  final HabitDayEntry entry;
  final VoidCallback onToggle;
  final VoidCallback? onOpen;

  /// Grid and agenda draw the same row without its heat grid: at two columns the grid is
  /// decoration, and an agenda is about what is left, not how the month went.
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final HabitColorRamp ramp = context.habitRampFor(entry.habit.hue);

    // Watched here, not in the screen above: this card rebuilds when *its own*
    // write starts and ends, and no other row notices.
    final bool isBusy = ref
        .watch(completionControllerProvider(entry.habit.id))
        .isLoading;

    return ClipRRect(
      borderRadius: AppRadii.lgAll,
      child: Stack(
        children: <Widget>[
          // The spine. Full height, square to the edge, clipped by the card.
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: 3,
            child: ColoredBox(color: ramp.accent),
          ),
          AppSurface(
            onTap: onOpen,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    // The icon is why the habit is recognisable in a list of
                    // thirty: colour files it, the glyph identifies it.
                    SizedBox(
                      width: 26,
                      child: Icon(
                        AppHabitIcons.at(entry.habit.iconIndex),
                        size: AppSizes.iconMd,
                        color: ramp.accent,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            entry.habit.title,
                            // A done row recedes: the title drops to muted, the action
                            // takes the habit's colour. Before this, done and undone
                            // looked identical apart from one 18px glyph.
                            style: entry.isSatisfied
                                ? text.bodyLarge?.copyWith(
                                    color: palette.onSurfaceMuted,
                                  )
                                : text.bodyLarge,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: AppSpacing.xxs),
                          Text(
                            _subtitle(),
                            style: text.bodySmall?.copyWith(
                              color: palette.onSurfaceMuted,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    HabitAction(
                      isComplete: entry.isSatisfied,
                      isQuit: entry.isQuit,
                      accent: ramp.accent,
                      isBusy: isBusy,
                      onToggle: onToggle,
                    ),
                  ],
                ),
                if (entry.isSatisfied && !compact) ...<Widget>[
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: <Widget>[
                      Icon(
                        AppIcons.check,
                        size: 14,
                        color: ramp.accent,
                      ),
                      const SizedBox(width: AppSpacing.xxs),
                      Text(
                        AppStrings.statusDone,
                        style: text.bodySmall?.copyWith(color: ramp.accent),
                      ),
                    ],
                  ),
                ],
                if (!compact) ...<Widget>[
                  const SizedBox(height: AppSpacing.md),
                  HabitHeatStrip(entry: entry),
                ],
                if (entry.quotaProgress != null) ...<Widget>[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    AppStrings.quotaProgress(
                      entry.quotaProgress!.completed,
                      entry.quotaProgress!.target,
                      entry.quotaProgress!.isMet ? 'done' : 'needed',
                    ),
                    style: text.bodySmall?.copyWith(
                      color: entry.quotaProgress!.isAtRisk
                          ? palette.danger
                          : palette.onSurfaceMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// The one line under the title: whatever this habit's progress actually is.
  String _subtitle() {
    if (entry.isQuit) {
      return entry.isSatisfied
          ? AppStrings.streakDays(entry.streak.current)
          : AppStrings.slipped;
    }
    final ({int done, int total})? checklist = entry.checklistProgress;
    if (checklist != null) {
      return AppStrings.checklistProgress(checklist.done, checklist.total);
    }
    final int? goal = entry.habit.countGoalFor(entry.log);
    if (goal != null) {
      return AppStrings.countProgress(entry.log?.count ?? 0, goal);
    }
    return AppStrings.streakDays(entry.streak.current);
  }
}

/// The tap target for a habit's action.
///
/// Two shapes for two models. A build habit gets a circle that fills with its own
/// colour when done. A quit habit gets a rounded rectangle that is quiet while the
/// day is clean and turns to `danger` once a slip is recorded — and it never shows
/// a tick, because a clean day is the default state and not an achievement.
class HabitAction extends StatelessWidget {
  const HabitAction({
    super.key,
    required this.isComplete,
    required this.isQuit,
    required this.accent,
    required this.isBusy,
    required this.onToggle,
    this.isEnabled = true,
  });

  final bool isComplete;
  final bool isQuit;
  final bool isEnabled;
  final Color accent;
  final bool isBusy;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    const Color clear = Color(0x00000000);

    final Color fill = isQuit
        ? (isComplete ? palette.surfaceSunken : palette.danger)
        : (isComplete ? accent : clear);
    final Color stroke = !isEnabled
        ? palette.border
        : isQuit
        ? clear
        : (isComplete ? clear : palette.borderStrong);
    final Color glyph = !isEnabled
        ? palette.onSurfaceDisabled
        : isQuit
        ? (isComplete ? palette.onSurfaceMuted : palette.background)
        : (isComplete ? palette.background : palette.onSurfaceMuted);

    return Semantics(
      button: isEnabled,
      toggled: isComplete,
      enabled: isEnabled,
      label: isQuit ? AppStrings.markSlip : AppStrings.permitted,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: isBusy || !isEnabled ? null : onToggle,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: AppSizes.tapTarget,
          height: AppSizes.tapTarget,
          child: Center(
            child: AnimatedContainer(
              duration: AppMotion.effective(context, AppDurations.fast),
              curve: AppCurves.enter,
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: fill,
                shape: isQuit ? BoxShape.rectangle : BoxShape.circle,
                borderRadius: isQuit ? AppRadii.pillAll : null,
                border: Border.all(
                  color: stroke,
                  width: AppSizes.borderStrong,
                ),
              ),
              child: isBusy
                  ? Center(
                      child: SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 1.5,
                          color: glyph,
                        ),
                      ),
                    )
                  : Icon(
                      isQuit ? AppIcons.slip : AppIcons.check,
                      size: 18,
                      color: glyph,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}


/// The habit's whole year, scrollable.
///
/// Two things had to be true for this to work, and neither was:
///
/// * the grid is anchored on **1 January**, not on the last week, so it spans the year;
/// * days before the habit existed are drawn as **empty squares**, not skipped. Skipping them
///   left most of the year as literal nothing, which is what made the strip look broken.
///
/// `reverse: true` puts the viewport at the end on the first frame, so the card opens on today
/// with no scroll jump.
class HabitHeatStrip extends StatelessWidget {
  const HabitHeatStrip({super.key, required this.entry});

  final HabitDayEntry entry;

  static const double _cell = 11;
  static const double _gap = 3;

  /// Seven rows of cells.
  static const double _rowHeight = _cell * 7 + _gap * 6;

  @override
  Widget build(BuildContext context) {
    final Color accent = context.habitRampFor(entry.habit.hue).accent;

    // A trailing window ending today — the GitHub profile shape. Never a future cell: a quit
    // habit's every day is clean by default, so a calendar year painted the rest of December as
    // a success before it happened.
    final Day end = entry.historyEnd;
    final Day windowStart = end.addDays(-(ShareCardRules.yearWindowDays - 1));
    final int weeks = ((end.daysSince(windowStart.startOfWeek(kDefaultWeekStartDay)) ~/ 7) + 1);

    final HeatGrid? grid = HeatGrid.build(
      habit: entry.habit,
      history: entry.history,
      end: end,
      weeks: weeks,
    );
    if (grid == null) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      height: _rowHeight,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        // Zero offset is the *end* of the content, so the card opens on today.
        reverse: true,
        child: HeatGridWidget(
          grid: grid,
          hue: entry.habit.hue,
          cellSize: _cell,
          gap: _gap,
          // The reference's trick: an empty day is a faint version of the habit's own colour.
          emptyColor: accent.withValues(alpha: 0.22),
          // A year is mostly "before the habit existed"; those have to be visible.
          drawBeforeStart: true,
        ),
      ),
    );
  }
}
