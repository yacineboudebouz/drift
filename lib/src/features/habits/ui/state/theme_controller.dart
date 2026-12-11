import 'dart:async';

import 'package:flutter/material.dart' show ThemeMode;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../shared/services/settings/settings_repository.dart';
import '../../../../shared/services/settings/providers/settings_providers.dart';

part 'theme_controller.g.dart';

/// Which appearance the app is in, persisted.
///
/// A controller, not a holder: it owns one async value and one action. The map from
/// a stored string to a [ThemeMode] lives here and nowhere else, so an unrecognised
/// value (a downgrade, a hand-edited database) falls back to the default instead of
/// throwing on the first frame.
///
/// Dark is the default: the Punch Card direction was designed on graphite, and the
/// bone-paper palette is the alternate rather than the primary.
@riverpod
class ThemeController extends _$ThemeController {
  static const ThemeMode defaultMode = ThemeMode.dark;

  @override
  FutureOr<ThemeMode> build() async {
    final String? stored = await ref
        .watch(settingsRepositoryProvider)
        .read(SettingsKeys.themeMode);
    return _parse(stored);
  }

  /// Sets and persists the appearance.
  Future<void> set(ThemeMode mode) async {
    if (state.value == mode) {
      return;
    }
    // Optimistic: the switch should feel instant, and a failed write only means the
    // choice does not survive a restart.
    state = AsyncValue<ThemeMode>.data(mode);
    try {
      await ref
          .read(settingsRepositoryProvider)
          .put(SettingsKeys.themeMode, mode.name);
    } on Object catch (error, stackTrace) {
      if (!ref.mounted) {
        return;
      }
      state = AsyncValue<ThemeMode>.error(error, stackTrace);
    }
  }

  /// Cycles dark → light → system → dark, for the one-tap control.
  Future<void> cycle() => set(switch (state.value ?? defaultMode) {
    ThemeMode.dark => ThemeMode.light,
    ThemeMode.light => ThemeMode.system,
    ThemeMode.system => ThemeMode.dark,
  });

  static ThemeMode _parse(String? stored) {
    for (final ThemeMode mode in ThemeMode.values) {
      if (mode.name == stored) {
        return mode;
      }
    }
    return defaultMode;
  }
}
