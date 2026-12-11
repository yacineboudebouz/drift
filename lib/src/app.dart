import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import './shared/content/app_locale.dart';
import './shared/services/settings/providers/locale_controller.dart';
import './features/habits/ui/state/reminder_sync.dart';
import './features/habits/ui/state/theme_controller.dart';
import './features/habits/ui/state/widget_sync.dart';
import './features/habits/ui/screens/today_screen.dart';
import './shared/content/app_strings.dart';
import './shared/design/design.dart';

/// The app root.
///
/// Dark-first: `ThemeMode.dark` rather than `system`, because the Punch Card
/// direction was designed on graphite and the light palette is the alternate,
/// not the default.
///
/// Nothing is awaited before `runApp`. A boot sequence that blocks the first
/// frame turns a recoverable error into a white screen, and in release there is
/// no red error screen to explain it — the database opens behind the first
/// painted frame instead.
class DriftApp extends ConsumerWidget {
  const DriftApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Falls back to the default while the preference loads, so the first frame is
    // already themed instead of flashing and then correcting itself.
    final ThemeMode themeMode =
        ref.watch(themeControllerProvider).value ?? ThemeController.defaultMode;
    final AppLocale appLocale = ref.watch(localeControllerProvider);

    return MaterialApp(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      locale: appLocale.flutterLocale,
      supportedLocales: const <Locale>[
        Locale('en'),
        Locale('ar'),
        Locale('es'),
      ],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (BuildContext context, Widget? child) {
        // The string tables answer in whichever language is resolved here;
        // Arabic also mirrors the whole layout right-to-left.
        AppLocaleScope.current = AppLocale.of(Localizations.localeOf(context));
        return Directionality(
          textDirection: AppLocaleScope.current.isRtl
              ? TextDirection.rtl
              : TextDirection.ltr,
          child: child ?? const SizedBox.shrink(),
        );
      },
      scrollBehavior: const AppScrollBehavior(),
      home: const ReminderSync(child: WidgetSync(child: TodayScreen())),
    );
  }
}

/// Provides the single source of truth (the database) to the whole tree.
Widget driftRoot() => const ProviderScope(child: DriftApp());
