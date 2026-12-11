import 'package:flutter/material.dart';

import '../../../../shared/design/design.dart';
import '../../domain/domain.dart';

/// One square in a heat grid.
final class HeatCell {
  const HeatCell({
    required this.intensity,
    required this.isSlip,
    required this.isFuture,
    required this.isBeforeStart,
    required this.isToday,
  });

  /// 0–1. Zero means nothing recorded.
  final double intensity;

  /// A slip on a quit habit. Drawn distinctly, because "no progress" and
  /// "went backwards" are not the same thing.
  final bool isSlip;

  final bool isFuture;

  /// Before the habit existed. Not drawn at all.
  final bool isBeforeStart;

  final bool isToday;
}

/// A habit's history as a grid: one column per week, one row per weekday.
///
/// Built by a pure function so the painter never does domain maths, and so the
/// grid can be asserted in a test without a widget tree.
final class HeatGrid {
  const HeatGrid({
    required this.weeks,
    required this.rows,
    required this.cells,
  });

  /// Columns.
  final int weeks;

  /// Rows — always seven, but derived rather than hardcoded so a month view can
  /// reuse the painter.
  final int rows;

  /// `weeks * rows` cells, index = `week * rows + row`.
  final List<HeatCell> cells;

  /// Builds the grid ending at the week containing [end].
  ///
  /// Returns null when there is nothing to show at all, so the caller can drop
  /// the grid rather than reserving empty space.
  static HeatGrid? build({
    required Habit habit,
    required Map<Day, DayLog> history,
    required Day end,
    int weeks = 20,
    int weekStartDay = kDefaultWeekStartDay,
  }) {
    if (weeks <= 0) {
      return null;
    }
    const int rows = 7;
    final Day lastWeekStart = end.startOfWeek(weekStartDay);
    final Day firstWeekStart = lastWeekStart.addDays(-7 * (weeks - 1));

    final List<HeatCell> cells = List<HeatCell>.generate(weeks * rows, (
      int index,
    ) {
      final int week = index ~/ rows;
      final int row = index % rows;
      final Day day = firstWeekStart.addDays(week * 7 + row);
      final DayLog? log = history[day];

      return HeatCell(
        intensity: _intensity(habit, log),
        isSlip: !habit.isQuit ? false : log?.isSlip ?? false,
        isFuture: day.isAfter(end),
        // A day with something recorded is not "before the habit existed", whatever the start
        // day says. Back-filling a day that precedes the habit used to write fine and then
        // render as an empty cell, because the start day blanked it.
        isBeforeStart: day.isBefore(habit.startDay) && log == null,
        isToday: day.isSameDayAs(end),
      );
    }, growable: false);

    return HeatGrid(weeks: weeks, rows: rows, cells: cells);
  }

  /// How full one day was, 0–1.
  ///
  /// A quit habit is the inverse of every other type: a clean day is full, and
  /// only a slip empties it.
  static double _intensity(Habit habit, DayLog? log) {
    if (habit.isQuit) {
      return (log?.isSlip ?? false) ? 0 : 1;
    }
    if (log == null) {
      return 0;
    }
    return switch (habit.tracking) {
      TrackingType.tick => log.isCompleted ? 1 : 0,
      TrackingType.count => _ratio(log.count, habit.countGoalFor(log) ?? 0),
      TrackingType.checklist => _ratio(
        habit.checklistItemIds
            .where(log.doneChecklistItemIds.contains)
            .length,
        habit.checklistItemIds.length,
      ),
    };
  }

  static double _ratio(int current, int total) {
    if (total <= 0) {
      return current > 0 ? 1 : 0;
    }
    return (current / total).clamp(0.0, 1.0);
  }
}

/// Paints a [HeatGrid].
///
/// One painter for ~140 cells, not 140 widgets: the whole grid is a single
/// layer, which is what keeps a list of habit cards at 60fps. The `Paint` object
/// is allocated once and its colour mutated per cell.
class HeatGridPainter extends CustomPainter {
  HeatGridPainter({
    required this.grid,
    required this.ramp,
    required this.emptyColor,
    required this.slipColor,
    required this.futureColor,
    required this.todayRingColor,
    required this.cellSize,
    required this.gap,
    this.drawBeforeStart = false,
  });

  /// Draw cells that predate the habit as empty squares rather than leaving holes.
  ///
  /// The 20-week strip leaves them out so it starts where the habit starts. A full-year grid
  /// must draw them: otherwise most of the year is literally nothing, which is what made the
  /// year strip look broken.
  final bool drawBeforeStart;

  final HeatGrid grid;
  final List<Color> ramp;
  final Color emptyColor;
  final Color slipColor;
  final Color futureColor;
  final Color todayRingColor;
  final double cellSize;
  final double gap;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint fill = Paint()..style = PaintingStyle.fill;
    final Paint stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = AppSizes.hairline;

    // Scaled from the day-cell radius so a smaller grid stays proportional.
    final Radius radius = Radius.circular(
      AppRadii.cell * (cellSize / AppSizes.dayCell),
    );

    for (int week = 0; week < grid.weeks; week++) {
      for (int row = 0; row < grid.rows; row++) {
        final HeatCell cell = grid.cells[week * grid.rows + row];
        if (cell.isBeforeStart && !drawBeforeStart) {
          continue;
        }

        final double left = week * (cellSize + gap);
        final double top = row * (cellSize + gap);
        final RRect rect = RRect.fromLTRBR(
          left,
          top,
          left + cellSize,
          top + cellSize,
          radius,
        );

        fill.color = cell.isBeforeStart
            ? emptyColor
            : cell.isFuture
            ? futureColor
            : cell.isSlip
            ? slipColor
            : cell.intensity <= 0
            ? emptyColor
            : _step(cell.intensity);
        canvas.drawRRect(rect, fill);

        if (cell.isToday) {
          stroke.color = todayRingColor;
          canvas.drawRRect(rect, stroke);
        }
      }
    }
  }

  /// Maps intensity onto the four-step ramp.
  Color _step(double intensity) {
    final int index = (intensity * ramp.length).ceil().clamp(1, ramp.length) - 1;
    return ramp[index];
  }

  /// Layout height for a grid of this shape.
  static double heightFor({required int rows, required double cellSize, required double gap}) =>
      rows * cellSize + (rows - 1) * gap;

  /// Layout width for a grid of this shape.
  static double widthFor({required int weeks, required double cellSize, required double gap}) =>
      weeks * cellSize + (weeks - 1) * gap;

  /// Repaints only when the cells actually changed.
  ///
  /// `identical` was wrong here: the agenda is rebuilt on every write, which
  /// produces an equal-but-new grid, so every habit's ~140 cells were being
  /// repainted whenever *any* habit was ticked. Comparing contents is ~140 cheap
  /// checks and skips the whole paint.
  @override
  bool shouldRepaint(HeatGridPainter oldDelegate) =>
      oldDelegate.emptyColor != emptyColor ||
      oldDelegate.slipColor != slipColor ||
      oldDelegate.todayRingColor != todayRingColor ||
      oldDelegate.ramp.first != ramp.first ||
      oldDelegate.cellSize != cellSize ||
      oldDelegate.gap != gap ||
      !_sameGrid(oldDelegate.grid, grid);

  static bool _sameGrid(HeatGrid a, HeatGrid b) {
    if (identical(a, b)) {
      return true;
    }
    if (a.weeks != b.weeks ||
        a.rows != b.rows ||
        a.cells.length != b.cells.length) {
      return false;
    }
    for (int index = 0; index < a.cells.length; index++) {
      final HeatCell x = a.cells[index];
      final HeatCell y = b.cells[index];
      if (x.intensity != y.intensity ||
          x.isSlip != y.isSlip ||
          x.isFuture != y.isFuture ||
          x.isBeforeStart != y.isBeforeStart ||
          x.isToday != y.isToday) {
        return false;
      }
    }
    return true;
  }
}

/// The grid, sized by its own geometry rather than by its parent.
class HeatGridWidget extends StatelessWidget {
  const HeatGridWidget({
    super.key,
    required this.grid,
    required this.hue,
    this.cellSize = 9,
    this.gap = 3,
    this.emptyColor,
    this.drawBeforeStart = false,
  });

  final HeatGrid grid;
  final double hue;
  final double cellSize;
  final double gap;

  /// Overrides the empty-cell colour.
  ///
  /// The home card passes a faint tint of the habit's own colour, which is what makes an empty
  /// card read as colour-coded instead of being the same grey rectangle as every other.
  final Color? emptyColor;

  /// See [HeatGridPainter.drawBeforeStart].
  final bool drawBeforeStart;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final HabitColorRamp ramp = context.habitRampFor(hue);

    return RepaintBoundary(
      child: SizedBox(
        width: HeatGridPainter.widthFor(
          weeks: grid.weeks,
          cellSize: cellSize,
          gap: gap,
        ),
        height: HeatGridPainter.heightFor(
          rows: grid.rows,
          cellSize: cellSize,
          gap: gap,
        ),
        child: CustomPaint(
          painter: HeatGridPainter(
            grid: grid,
            ramp: ramp.steps,
            emptyColor: emptyColor ?? palette.surfaceSunken,
            slipColor: palette.danger.withValues(alpha: 0.55),
            futureColor: palette.surfaceSunken.withValues(alpha: 0.4),
            todayRingColor: palette.onSurfaceMuted,
            cellSize: cellSize,
            gap: gap,
            drawBeforeStart: drawBeforeStart,
          ),
        ),
      ),
    );
  }
}
