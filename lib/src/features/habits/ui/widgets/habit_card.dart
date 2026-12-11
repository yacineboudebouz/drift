import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/content/app_strings.dart';
import '../../../../shared/design/design.dart';
import '../../../../shared/widgets/app_surface.dart';
import '../../domain/domain.dart';
import '../completion_controller.dart';
import 'heat_grid.dart';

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
/// The card is only as wide as the phone, so a year of weeks does not fit. Rather than trim it
/// to what fits — which hides most of the history — the grid is the full year and the strip
/// scrolls horizontally. It opens scrolled to the right, because today is what you came to see.
class HabitHeatStrip extends StatefulWidget {
  const HabitHeatStrip({super.key, required this.entry});

  final HabitDayEntry entry;

  @override
  State<HabitHeatStrip> createState() => _HabitHeatStripState();
}

class _HabitHeatStripState extends State<HabitHeatStrip> {
  static const double _cell = 19;
  static const double _gap = 4;

  /// Seven rows of cells.
  static const double _rowHeight = _cell * 7 + _gap * 6;

  late final ScrollController _scroll = ScrollController(
    // A generous start offset; `_snapToEnd` corrects it once the extent is real.
    initialScrollOffset: 4000,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _snapToEnd());
  }

  @override
  void didUpdateWidget(HabitHeatStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A new day (or a new habit) can change the extent.
    WidgetsBinding.instance.addPostFrameCallback((_) => _snapToEnd());
  }

  void _snapToEnd() {
    if (!mounted || !_scroll.hasClients) {
      return;
    }
    final double target = _scroll.position.maxScrollExtent;
    if ((_scroll.offset - target).abs() > 1) {
      _scroll.jumpTo(target);
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Weeks needed to cover [from] through [to], aligned to whole weeks.
  static int weeksBetween(Day from, Day to) {
    final Day firstWeekStart = from.startOfWeek(kDefaultWeekStartDay);
    return (to.daysSince(firstWeekStart) ~/ 7) + 1;
  }

  @override
  Widget build(BuildContext context) {
    final Color accent = context.habitRampFor(widget.entry.habit.hue).accent;

    final Day end = widget.entry.historyEnd;
    final Day yearStart = Day(end.year, 1, 1);
    // A habit younger than this year still gets the full-year axis: an empty January is
    // information, a grid that begins wherever the habit began is not.
    final Day from = widget.entry.habit.startDay.isBefore(yearStart)
        ? widget.entry.habit.startDay
        : yearStart;

    final HeatGrid? grid = HeatGrid.build(
      habit: widget.entry.habit,
      history: widget.entry.history,
      end: end,
      weeks: weeksBetween(from, end),
    );
    if (grid == null) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      height: _rowHeight,
      child: SingleChildScrollView(
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        child: HeatGridWidget(
          grid: grid,
          hue: widget.entry.habit.hue,
          cellSize: _cell,
          gap: _gap,
          // The reference's trick: an empty day is a faint version of the habit's own colour.
          // Untinted, every empty card is the same grey rectangle.
          emptyColor: accent.withValues(alpha: 0.14),
        ),
      ),
    );
  }
}
