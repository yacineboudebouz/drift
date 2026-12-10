import 'package:flutter/material.dart';

import '../design/design.dart';

/// An icon-only action.
///
/// Icon-only controls are usually a failure — a symbol without a word is a guess.
/// This exists for the one case where the meaning is carried by the *state* rather
/// than the glyph: the appearance control, whose icon stays constant while the
/// semantics label and tooltip name the current mode. It always requires a label.
class AppIconAction extends StatefulWidget {
  const AppIconAction({
    super.key,
    required this.icon,
    required this.label,
    this.onPressed,
  });

  final IconData icon;

  /// Required, and used as both the accessibility label and the tooltip. A caller
  /// that cannot name the action has not designed it.
  final String label;

  final VoidCallback? onPressed;

  @override
  State<AppIconAction> createState() => _AppIconActionState();
}

class _AppIconActionState extends State<AppIconAction> {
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

    return Semantics(
      button: true,
      enabled: _isEnabled,
      label: widget.label,
      child: Tooltip(
        message: widget.label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: _isEnabled ? (_) => _setPressed(true) : null,
          onTapCancel: _isEnabled ? () => _setPressed(false) : null,
          onTapUp: _isEnabled ? (_) => _setPressed(false) : null,
          onTap: widget.onPressed,
          child: AnimatedOpacity(
            opacity: _isPressed ? 0.55 : 1,
            duration: AppMotion.effective(context, AppDurations.press),
            curve: AppCurves.enter,
            child: SizedBox(
              width: AppSizes.tapTarget,
              height: AppSizes.tapTarget,
              child: Icon(
                widget.icon,
                size: AppSizes.iconMd,
                color: _isEnabled
                    ? palette.onSurfaceMuted
                    : palette.onSurfaceDisabled,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
