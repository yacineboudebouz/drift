import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/content/app_dates.dart';
import '../../../../shared/content/app_strings.dart';
import '../../../../shared/design/design.dart';
import '../../../../shared/widgets/app_surface.dart';
import '../../domain/domain.dart';
import '../state/completion_controller.dart';
import './heat_grid.dart';

/// One habit on the home screen.
///
/// Three questions answered without being read: is it mine (the card's own
/// tint), where am I (the streak), how has it been going (the grid). The
/// action sits in the same place on every row.
///
/// The identity is a **full-bleed tint** — the habit colour's palest ramp
/// step fills the card, so a list of thirty habits files itself by colour
/// before a single name is read. The icon sits in a white disc on the tint,
/// which is the one place the habit's deep colour appears at full strength
/// besides its action.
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
      child: AppSurface(
        fillColor: ramp.weakest,
        borderColor: const Color(0x00000000),
        onTap: onOpen,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                // The icon is why the habit is recognisable in a list of
                // thirty: colour files it, the glyph identifies it. It
                // sits in a paper disc on the tint.
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: palette.surface,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    AppHabitIcons.at(entry.habit.iconIndex),
                    size: 20,
                    color: ramp.accent,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        entry.habit.title,
                        // The title stays full-strength on the tint even
                        // when done — the filled action and the muted
                        // subtitle already carry the done state.
                        style: text.bodyLarge?.copyWith(
                          color: palette.onSurface,
                          fontWeight: FontWeight.w700,
                        ),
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
            if (!compact) ...<Widget>[
              const SizedBox(height: AppSpacing.md),
              HabitHeatStrip(entry: entry),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: <Widget>[
                  Text(
                    AppStrings.lastWeeks(HabitHeatStrip.weeks),
                    style: text.bodySmall?.copyWith(
                      color: palette.onSurfaceMuted,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    _captionRight(),
                    style: text.bodySmall?.copyWith(
                      color: palette.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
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
    );
  }

  /// The caption at the grid's right edge: today's verdict when today is the
  /// day being viewed and it is done, otherwise the habit's overall score —
  /// the same general number the home pill shows, so the two never disagree.
  String _captionRight() {
    if (entry.day.isSameDayAs(entry.historyEnd) && entry.isSatisfied) {
      return AppStrings.todayDone;
    }
    final HabitScore? score = entry.score;
    if (score != null) {
      return AppDates.percent(score.value);
    }
    return AppStrings.streakDays(entry.streak.current);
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
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: fill,
                shape: isQuit ? BoxShape.rectangle : BoxShape.circle,
                borderRadius: isQuit ? AppRadii.pillAll : null,
                border: Border.all(color: stroke, width: AppSizes.borderStrong),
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

/// The habit's last [weeks] weeks, fitted to the card — no scrolling.
///
/// A trailing window ending today, sized to the card's own width so the
/// grid is a fixed part of the card's shape rather than a viewport into a
/// longer one. Days before the habit existed are drawn as empty squares,
/// not skipped: skipping them left most of the strip as literal nothing.
/// The full year lives on the detail and statistics screens; the card
/// answers "how has it been going lately" at a glance.
class HabitHeatStrip extends StatelessWidget {
  const HabitHeatStrip({super.key, required this.entry});

  final HabitDayEntry entry;

  /// How many weeks the card shows. Named once, here, because the caption
  /// under the grid repeats the number to the user.
  static const int weeks = 18;

  static const double _gap = 3;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;

    final HeatGrid? grid = HeatGrid.build(
      habit: entry.habit,
      history: entry.history,
      end: entry.historyEnd,
      weeks: weeks,
    );
    if (grid == null) {
      return const SizedBox.shrink();
    }

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double cell = (constraints.maxWidth - _gap * (weeks - 1)) / weeks;
        return HeatGridWidget(
          grid: grid,
          hue: entry.habit.hue,
          cellSize: cell,
          gap: _gap,
          // Paper cells on the tinted card: empty days read as blank paper
          // squares, done days carry the habit's colour over them.
          emptyColor: palette.surface.withValues(alpha: 0.55),
          drawBeforeStart: true,
        );
      },
    );
  }
}
