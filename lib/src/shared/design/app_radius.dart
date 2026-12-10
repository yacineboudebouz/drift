import 'package:flutter/painting.dart' show BorderRadius, Radius;

/// The corner scale.
///
/// A short ladder plus two specials. [lg] is the default for anything that
/// reads as a panel; [cell] is intentionally smaller so a dense grid still
/// reads as squares and not as a field of pills.
abstract final class AppRadii {
  static const double cell = 6;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 22;

  /// Fully rounded ends. Used for the day-picker ring and status pills.
  static const double pill = 999;

  static const BorderRadius cellAll = BorderRadius.all(Radius.circular(cell));
  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgAll = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius xlAll = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius pillAll = BorderRadius.all(Radius.circular(pill));
}
