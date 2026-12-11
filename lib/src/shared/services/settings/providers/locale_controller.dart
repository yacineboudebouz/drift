import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../content/app_locale.dart';
import '../settings_repository.dart';
import 'settings_providers.dart';

/// Which language the app is in, persisted.
///
/// Hand-written rather than generated so it needs no codegen pass: the
/// shape is the same as ThemeController's — the stored string maps to an
/// [AppLocale] here and nowhere else, an unrecognised value falls back to
/// English, and the choice is optimistic (a failed write only means the
/// choice does not survive a restart).
class LocaleController extends Notifier<AppLocale> {
  @override
  AppLocale build() {
    unawaited(_load());
    return AppLocale.en;
  }

  Future<void> _load() async {
    final String? stored = await ref
        .read(settingsRepositoryProvider)
        .read(SettingsKeys.language);
    if (!ref.mounted || stored == null) {
      return;
    }
    state = _parse(stored);
  }

  /// Sets and persists the language.
  Future<void> set(AppLocale locale) async {
    if (state == locale) {
      return;
    }
    state = locale;
    try {
      await ref
          .read(settingsRepositoryProvider)
          .put(SettingsKeys.language, locale.name);
    } on Object catch (error) {
      if (!ref.mounted) {
        return;
      }
      debugPrint('LOCALE_SAVE_FAILED: $error');
    }
  }

  static AppLocale _parse(String? stored) {
    for (final AppLocale locale in AppLocale.values) {
      if (locale.name == stored) {
        return locale;
      }
    }
    return AppLocale.en;
  }
}

/// The current app language; watching it rebuilds the app in that language.
final NotifierProvider<LocaleController, AppLocale> localeControllerProvider =
    NotifierProvider<LocaleController, AppLocale>(LocaleController.new);
