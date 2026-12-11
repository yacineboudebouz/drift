import 'package:flutter/material.dart';

import '../design/design.dart';

/// A round icon button, for the chrome row on a header.
///
/// Round rather than square: at this size a disc reads as a target you press, where a square
/// reads as a tile you select. `AppSurface` is for content; this is for chrome.
class AppCircleAction extends StatefulWidget {
  const AppCircleAction({
    super.key,
    required this.icon,
    required this.label,
    this.onPressed,
    this.size = 44,
    this.isHighlighted = false,
  });

  final IconData icon;

  /// Required: an icon without a name is a guess. Used for both the tooltip and the
  /// accessibility label.
  final String label;

  final VoidCallback? onPressed;
  final double size;

  /// Filled with paper instead of a tint, for the one action that needs to lead.
  final bool isHighlighted;

  @override
  State<AppCircleAction> createState() => _AppCircleActionState();
}

class _AppCircleActionState extends State<AppCircleAction> {
  bool _isPressed = false;

  bool get _isEnabled => widget.onPressed != null;

  void _setPressed(bool value) {
    if (_isPressed == value) {
      return;
    }
    setState(() => _isPressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;

    final Color fill = widget.isHighlighted
        ? palette.onSurface
        : palette.surfaceElevated;
    final Color content = widget.isHighlighted
        ? palette.background
        : palette.onSurfaceMuted;

    return Semantics(
      button: true,
      enabled: _isEnabled,
      label: widget.label,
      excludeSemantics: true,
      child: Tooltip(
        message: widget.label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: _isEnabled ? (_) => _setPressed(true) : null,
          onTapCancel: _isEnabled ? () => _setPressed(false) : null,
          onTapUp: _isEnabled ? (_) => _setPressed(false) : null,
          onTap: widget.onPressed,
          child: AnimatedScale(
            scale: _isPressed ? 0.92 : 1,
            duration: AppMotion.effective(context, AppDurations.press),
            curve: AppCurves.enter,
            child: Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(color: fill, shape: BoxShape.circle),
              child: Icon(
                widget.icon,
                size: AppSizes.iconMd,
                color: _isEnabled ? content : palette.onSurfaceDisabled,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
