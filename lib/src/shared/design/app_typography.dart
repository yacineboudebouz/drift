import 'dart:ui' show FontFeature, FontVariation, FontWeight;

import 'package:flutter/painting.dart' show TextStyle;

/// The three type roles.
///
/// TickOff paired Fira Sans with a custom icon font. We deliberately do not:
/// the display role is one variable face driven by its **width axis**, which
/// gives a counter-panel feel that a static weight cannot. Nothing here
/// depends on a network fetch — `google_fonts` downloads at runtime, which
/// breaks offline-first and leaks a request.
///
/// All three faces are bundled in `assets/fonts/` (OFL, offline — never a
/// runtime fetch). Arabic glyphs fall back per-character to IBM Plex Sans
/// Arabic, Archivo's matching grotesk companion, so the same styles render
/// both scripts without a locale branch anywhere.
abstract final class AppFontFamilies {
  /// Variable grotesk used for numerals and titles. Carries a `wdth` axis.
  static const String display = 'Archivo';

  /// Same family, regular width, for running text. One face, two expressions.
  static const String body = 'Archivo';

  /// Data face: dates, counts, eyebrows like `DAY` or `WEEK 24`.
  static const String data = 'IBM Plex Mono';

  /// Arabic first: Archivo has no Arabic glyphs, so Arabic text lands on
  /// its companion face before the platform defaults.
  static const List<String> fallback = <String>[
    'IBM Plex Sans Arabic',
    'Roboto',
    'Helvetica Neue',
    'Arial',
  ];
}

/// Variable-font axes, named by intent.
///
/// `wdth` above 100 widens; `wght` is the weight. Keeping these as tokens
/// means "wider" is a system decision, not a number invented at a call site.
abstract final class AppFontVariations {
  static const List<FontVariation> expandedHeavy = <FontVariation>[
    FontVariation('wdth', 118),
    FontVariation('wght', 800),
  ];

  static const List<FontVariation> expandedBold = <FontVariation>[
    FontVariation('wdth', 112),
    FontVariation('wght', 700),
  ];
}

/// Tabular figures, so a count-up animation cannot jitter the layout.
const List<FontFeature> kTabularFigures = <FontFeature>[
  FontFeature.tabularFigures(),
];

/// The raw scale. Sizes live here and nowhere else; widgets use the roles in
/// [AppTextStyles] instead.
abstract final class AppTypeScale {
  static const double numeralXl = 44;
  static const double numeralLg = 34;
  static const double titleXl = 26;
  static const double title = 22;
  static const double body = 15;
  static const double label = 13;
  static const double data = 12;
  static const double eyebrow = 11;
}

/// Semantic text roles.
///
/// These carry no colour: the palette supplies it. That keeps a role usable in
/// both modes, and keeps two sources of truth out of the type system.
///
/// Mapping onto Flutter's `TextTheme` slots happens once, in
/// `AppTheme.textThemeFor` — see the table documented there.
abstract final class AppTextStyles {
  /// The biggest number on a screen: a streak, a count. Wide, heavy, tabular.
  static const TextStyle numeralXl = TextStyle(
    fontFamily: AppFontFamilies.display,
    fontFamilyFallback: AppFontFamilies.fallback,
    fontSize: AppTypeScale.numeralXl,
    height: 1.09,
    fontWeight: FontWeight.w800,
    fontVariations: AppFontVariations.expandedHeavy,
    fontFeatures: kTabularFigures,
    letterSpacing: -0.5,
  );

  /// A section-level figure or a hero label.
  static const TextStyle numeralLg = TextStyle(
    fontFamily: AppFontFamilies.display,
    fontFamilyFallback: AppFontFamilies.fallback,
    fontSize: AppTypeScale.numeralLg,
    height: 1.12,
    fontWeight: FontWeight.w800,
    fontVariations: AppFontVariations.expandedHeavy,
    fontFeatures: kTabularFigures,
    letterSpacing: -0.3,
  );

  /// A screen or sheet heading.
  static const TextStyle title = TextStyle(
    fontFamily: AppFontFamilies.display,
    fontFamilyFallback: AppFontFamilies.fallback,
    fontSize: AppTypeScale.title,
    height: 1.27,
    fontWeight: FontWeight.w700,
    fontVariations: AppFontVariations.expandedBold,
    letterSpacing: -0.2,
  );

  /// Running text, and the default for anything unclassified.
  static const TextStyle body = TextStyle(
    fontFamily: AppFontFamilies.body,
    fontFamilyFallback: AppFontFamilies.fallback,
    fontSize: AppTypeScale.body,
    height: 1.47,
    fontWeight: FontWeight.w400,
  );

  /// Body at emphasis — a habit name, a value in a row.
  static const TextStyle bodyStrong = TextStyle(
    fontFamily: AppFontFamilies.body,
    fontFamilyFallback: AppFontFamilies.fallback,
    fontSize: AppTypeScale.body,
    height: 1.47,
    fontWeight: FontWeight.w600,
  );

  /// Buttons, chips, row actions.
  static const TextStyle label = TextStyle(
    fontFamily: AppFontFamilies.body,
    fontFamilyFallback: AppFontFamilies.fallback,
    fontSize: AppTypeScale.label,
    height: 1.38,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.1,
  );

  /// Dates, counts, units. Monospaced so columns line up across rows.
  static const TextStyle data = TextStyle(
    fontFamily: AppFontFamilies.data,
    fontFamilyFallback: AppFontFamilies.fallback,
    fontSize: AppTypeScale.data,
    height: 1.33,
    fontWeight: FontWeight.w400,
    fontFeatures: kTabularFigures,
    letterSpacing: 0.2,
  );

  /// The quiet label above a group or a figure — "Colour", "Current streak".
  ///
  /// Sentence case, in the reading face, with no tracking. Tracked capitals above
  /// every heading are the most reliable sign of a template: they add rhythm where
  /// hierarchy should do the work, and they shout a word that is only a signpost.
  /// A label should be readable, not emphatic.
  static const TextStyle sectionLabel = TextStyle(
    fontFamily: AppFontFamilies.body,
    fontFamilyFallback: AppFontFamilies.fallback,
    fontSize: AppTypeScale.label,
    height: 1.38,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
  );
}
