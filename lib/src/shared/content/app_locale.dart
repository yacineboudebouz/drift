import 'package:flutter/widgets.dart' show Locale;

/// A language Drift speaks.
///
/// The system is deliberately small: English is the fallback written into
/// every getter in `AppStrings`, and each other locale is a table consulted
/// before that fallback. Adding a language is one more enum value and one
/// more table — no call site changes.
enum AppLocale {
  en,
  ar,
  es;

  /// The Flutter locale to hand `MaterialApp`.
  Locale get flutterLocale => switch (this) {
    AppLocale.en => const Locale('en'),
    AppLocale.ar => const Locale('ar'),
    AppLocale.es => const Locale('es'),
  };

  /// Arabic is the only right-to-left language here; the app mirrors for it
  /// and stays left-to-right for the rest.
  bool get isRtl => this == AppLocale.ar;

  /// The language's own name for itself, as shown in the picker.
  String get displayName => switch (this) {
    AppLocale.en => 'English',
    AppLocale.ar => 'العربية',
    AppLocale.es => 'Español',
  };

  /// The app language for a platform locale, falling back to English for
  /// anything Drift does not speak yet.
  static AppLocale of(Locale locale) => switch (locale.languageCode) {
    'ar' => AppLocale.ar,
    'es' => AppLocale.es,
    _ => AppLocale.en,
  };
}

/// Which language the string tables are currently answering in.
///
/// Set by the app root from the device (or chosen) locale on every build.
/// A plain holder rather than a widget lookup because `AppStrings` is
/// reached from places with no `BuildContext` — callbacks, builders,
/// domain-adjacent helpers — and a context requirement there would mean
/// threading one through half the app for no gain.
abstract final class AppLocaleScope {
  static AppLocale current = AppLocale.en;
}
