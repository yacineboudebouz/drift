import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';

/// Bouncing scroll everywhere.
///
/// Two reasons this is a deliberate choice and not a platform default:
///
/// * **Feel.** A clamp just stops; a bounce tells you where the end is and that
///   you hit it. On a screen whose whole job is "scroll your habits", the
///   acknowledgement is worth the platform inconsistency.
/// * **Overscroll glow.** Android's glowing edge is a Material artefact and looks
///   wrong on a flat graphite surface. `BouncingScrollPhysics` has no glow.
///
/// Mouse and trackpad are added to `dragDevices` so the same feel works when the
/// app runs on desktop, where scrolling with a mouse otherwise does nothing.
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());

  @override
  Set<PointerDeviceKind> get dragDevices => <PointerDeviceKind>{
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.stylus,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.invertedStylus,
    PointerDeviceKind.unknown,
  };
}
