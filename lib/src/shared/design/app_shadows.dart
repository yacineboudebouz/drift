import 'package:flutter/painting.dart' show BoxShadow, Color, Offset;

/// Elevation, as a token.
///
/// The app is flat almost everywhere — a surface sits on a background with a
/// hairline, and nothing floats. The one exception is a modal: it genuinely *is* a
/// layer above the page, and without a shadow it reads as another card. So there
/// are two elevations, not a scale.
abstract final class AppShadows {
  /// Nothing. The default, and the right answer for anything in the page flow.
  static const List<BoxShadow> none = <BoxShadow>[];

  /// A modal above the page: wide, soft, and offset downwards, which is where a
  /// shadow belongs when the light is overhead.
  static const List<BoxShadow> modal = <BoxShadow>[
    BoxShadow(
      color: Color(0x73000000),
      blurRadius: 48,
      spreadRadius: -12,
      offset: Offset(0, 20),
    ),
    BoxShadow(
      color: Color(0x29000000),
      blurRadius: 8,
      spreadRadius: 0,
      offset: Offset(0, 2),
    ),
  ];
}
