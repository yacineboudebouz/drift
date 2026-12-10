import 'package:flutter/material.dart';

import '../design/design.dart';

/// A shimmering placeholder block.
///
/// A skeleton beats a spinner because it says *what* is coming rather than just
/// "not yet" — the layout does not jump when the data lands, which is the part
/// people actually feel.
///
/// The animation stops dead when the platform asks for reduced motion: a block
/// that fades to a flat tone is still a perfectly good placeholder, and honouring
/// the setting costs nothing.
class AppSkeleton extends StatefulWidget {
  const AppSkeleton({super.key, this.width, this.height = 12, this.radius});

  /// Null means "as wide as the parent allows".
  final double? width;

  final double height;
  final double? radius;

  @override
  State<AppSkeleton> createState() => _AppSkeletonState();
}

class _AppSkeletonState extends State<AppSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1150),
  );

  bool _isAnimating = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool reduced = MediaQuery.disableAnimationsOf(context);
    if (reduced && _isAnimating) {
      _controller.stop();
      _isAnimating = false;
    } else if (!reduced && !_isAnimating) {
      _controller.repeat();
      _isAnimating = true;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final double radius = widget.radius ?? AppRadii.cell;
    final Color base = palette.surfaceSunken;
    final Color highlight = palette.surfaceElevated;

    Widget block(double sweep) => Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        color: base,
        gradient: sweep < 0
            ? null
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[base, highlight, base],
                // A band of light travelling across the block. The stops stay
                // ordered because they are clamped into 0–1.
                stops: <double>[
                  (sweep - 0.35).clamp(0.0, 1.0),
                  sweep.clamp(0.0, 1.0),
                  (sweep + 0.35).clamp(0.0, 1.0),
                ],
              ),
      ),
    );

    final Widget content = _isAnimating
        ? AnimatedBuilder(
            animation: _controller,
            builder: (BuildContext context, Widget? child) =>
                block(_controller.value),
          )
        : block(-1);

    return Semantics(
      label: 'Loading',
      excludeSemantics: true,
      child: content,
    );
  }
}
