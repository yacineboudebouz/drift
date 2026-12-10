import 'package:flutter/animation.dart' show Curve, Cubic;
import 'package:flutter/physics.dart' show SpringDescription;
import 'package:flutter/widgets.dart' show BuildContext, MediaQuery;

/// The timing scale.
///
/// Three durations plus two units. `press` and `stagger` exist because a
/// press and a cascade are not "fast" — collapsing them into one value is how
/// apps end up feeling either sluggish or twitchy.
abstract final class AppDurations {
  /// Tap acknowledgement. Short enough to feel like contact, not animation.
  static const Duration press = Duration(milliseconds: 60);

  /// Small state changes: hover, focus, colour, opacity.
  static const Duration fast = Duration(milliseconds: 120);

  /// The default. A row cascade, a sheet, a ring filling.
  static const Duration base = Duration(milliseconds: 220);

  /// Reserved for reward moments only — a milestone, never an ordinary tap.
  static const Duration celebrate = Duration(milliseconds: 600);

  /// The multiplier for a staggered entrance. Without a single unit, every
  /// screen invents its own 120ms/200ms rhythm and the app feels incoherent.
  static const Duration stagger = Duration(milliseconds: 40);
}

/// Two standard curves.
///
/// `enter` decelerates hard then settles (things arriving should feel
/// decisive); `exit` accelerates away (things leaving should not linger).
abstract final class AppCurves {
  static const Curve enter = Cubic(0.2, 0.9, 0.1, 1);
  static const Curve exit = Cubic(0.4, 0, 1, 1);
}

/// Physical spring for the one morph that should feel like a mechanism
/// snapping home: the completion check.
abstract final class AppSprings {
  static final SpringDescription checkMorph = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 420,
    ratio: 0.68,
  );
}

/// Motion resolution.
abstract final class AppMotion {
  /// Returns [duration] unless the platform asks for reduced motion, in which
  /// case it returns zero. Accessibility settings are honoured, never
  /// overridden — a celebration the user asked not to see is a defect.
  static Duration effective(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;

  /// The same, with an explicit fallback for callers that would rather
  /// cross-fade than snap when motion is disabled.
  static Duration effectiveOr(
    BuildContext context,
    Duration duration, {
    Duration reduced = AppDurations.fast,
  }) =>
      MediaQuery.disableAnimationsOf(context) ? reduced : duration;
}
