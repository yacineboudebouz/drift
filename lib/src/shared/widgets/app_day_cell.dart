import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../design/design.dart';

/// A day you can tap.
///
/// The signature element of the app. Everything loud is spent here: the cell
/// carries the habit's own hue at full strength when done, presses in under the
/// finger, and sits in a row of six quiet siblings when it is not.
///
/// It is binary on purpose. A week strip answers "did I do it", not "how much" —
/// the gradient lives in the heat grid, where there is room to read one.
class AppDayCell extends StatefulWidget {
  const AppDayCell({
    super.key,
    required this.label,
    required this.semanticsLabel,
    required this.hue,
    this.isComplete = false,
    this.isToday = false,
    this.isSelected = false,
    this.isEnabled = true,
    this.progress,
    this.onTap,
  });

  /// The day number.
  final String label;

  /// Spoken by a screen reader — a bare number is meaningless out of context.
  final String semanticsLabel;

  /// Hue of the habit being tracked, in degrees.
  final double hue;

  final bool isComplete;
  final bool isToday;
  final bool isSelected;

  /// False for a day in the future: still visible, not tappable.
  final bool isEnabled;

  /// How much of that day's work was done, 0–1, drawn as an arc around the cell.
  ///
  /// Null when nothing was required that day, so a rest day shows no ring at all
  /// rather than a hollow "0%".
  final double? progress;

  final VoidCallback? onTap;

  @override
  State<AppDayCell> createState() => _AppDayCellState();
}

class _AppDayCellState extends State<AppDayCell> {
  bool _isPressed = false;

  void _setPressed(bool value) {
    if (_isPressed == value) {
      return;
    }
    setState(() => _isPressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final HabitColorRamp ramp = context.habitRampFor(widget.hue);
    final TextTheme text = Theme.of(context).textTheme;

    final double? progress = widget.progress;
    final bool filled = widget.isComplete;
    // A filled disc, not a ring around an empty cell: the week's story at a
    // glance is which days are solid. Selected takes the brand accent; a
    // completed day takes the habit colour's second step; a future or
    // not-required day is a sunken disc; anything else is paper, with a
    // progress arc when part-done and a plain ring when nothing was done.
    final Color fill = widget.isSelected
        ? palette.accent
        : filled
        ? ramp.stepAt(1)
        : !widget.isEnabled || progress == null
        ? palette.surfaceSunken
        : palette.surface;
    final Color content = widget.isSelected
        ? palette.onAccent
        : filled
        ? palette.onSurface
        : !widget.isEnabled || progress == null
        ? palette.onSurfaceDisabled
        : palette.onSurfaceMuted;

    // Selected wins over today: two competing rings on one cell is noise.
    // Today keeps the accent ring when it is not the selected day.
    final Color stroke = widget.isToday && !widget.isSelected
        ? palette.accent
        : progress == 0 && !filled && widget.isEnabled
        ? palette.borderStrong
        : const Color(0x00000000);
    final double strokeWidth = widget.isToday || progress == 0
        ? AppSizes.borderStrong
        : AppSizes.hairline;

    final Duration pressDuration = AppMotion.effective(
      context,
      AppDurations.press,
    );
    final Duration colourDuration = AppMotion.effective(
      context,
      AppDurations.fast,
    );

    return Semantics(
      button: widget.onTap != null,
      selected: widget.isSelected,
      enabled: widget.isEnabled,
      label: widget.semanticsLabel,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: widget.onTap == null ? null : (_) => _setPressed(true),
        onTapCancel: widget.onTap == null ? null : () => _setPressed(false),
        onTapUp: widget.onTap == null ? null : (_) => _setPressed(false),
        onTap: widget.onTap,
        // Height is fixed, width is not: the caller decides how wide a slot is,
        // so seven cells fit any screen instead of demanding 7 × 48 = 336dp.
        child: SizedBox(
          height: AppSizes.tapTarget,
          child: Center(
            child: SizedBox(
              width: 42,
              height: 42,
              child: Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  if (progress != null && progress > 0 && progress < 1)
                    Positioned.fill(
                      child: TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: 0, end: widget.progress),
                        duration: AppMotion.effective(
                          context,
                          AppDurations.base,
                        ),
                        curve: AppCurves.enter,
                        builder: (BuildContext context, double value, _) =>
                            CustomPaint(
                              painter: DayRingPainter(
                                progress: value,
                                trackColor: palette.surfaceSunken,
                                progressColor: ramp.accent,
                                strokeWidth: 2,
                              ),
                            ),
                      ),
                    ),
                  AnimatedScale(
                    scale: _isPressed ? 0.92 : 1,
                    duration: pressDuration,
                    curve: AppCurves.enter,
                    child: AnimatedContainer(
                      duration: colourDuration,
                      curve: AppCurves.enter,
                      width: 38,
                      height: 38,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: fill,
                        shape: BoxShape.circle,
                        border: Border.all(color: stroke, width: strokeWidth),
                      ),
                      child: Text(
                        widget.label,
                        style: text.labelLarge?.copyWith(
                          color: content,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The arc around a day cell: how much of that day is done.
///
/// Progress, not completion — a ring that is three-quarters round says "one habit
/// left today" without a single word, which is the whole reason the strip exists.
/// Drawn from twelve o'clock clockwise, the direction a gauge is read.
class DayRingPainter extends CustomPainter {
  const DayRingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color trackColor;
  final Color progressColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset centre = size.center(Offset.zero);
    final double radius = (size.shortestSide - strokeWidth) / 2;
    final Rect rect = Rect.fromCircle(center: centre, radius: radius);
    final Paint paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    paint.color = trackColor;
    canvas.drawArc(rect, 0, math.pi * 2, false, paint);

    final double clamped = progress.clamp(0.0, 1.0);
    if (clamped <= 0) {
      return;
    }
    paint.color = progressColor;
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * clamped, false, paint);
  }

  @override
  bool shouldRepaint(DayRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.progressColor != progressColor ||
      oldDelegate.strokeWidth != strokeWidth;
}
