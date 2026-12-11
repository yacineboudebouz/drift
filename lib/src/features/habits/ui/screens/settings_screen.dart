import 'dart:io' show File, Platform;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../shared/content/app_strings.dart';
import '../../../../shared/design/design.dart';
import '../../../../shared/services/backup/backup_codec.dart';
import '../../../../shared/services/backup/providers/backup_providers.dart';
import '../../../../shared/services/backup/backup_service.dart';
import '../../../../shared/content/app_locale.dart';
import '../../../../shared/services/settings/providers/locale_controller.dart';
import '../../../../shared/widgets/app_confirm_dialog.dart';
import '../../../../shared/widgets/app_dialog.dart';
import '../../../../shared/widgets/app_info_dialog.dart';
import '../../../../shared/widgets/app_surface.dart';
import '../../../../shared/widgets/app_circle_action.dart';
import '../../../../shared/widgets/drift_logo.dart';
import '../providers/archive_provider.dart';
import './archive_screen.dart';
import './categories_screen.dart';
import './share_card_screen.dart';
import '../state/today_holder.dart';
import '../state/today_state.dart';
import '../state/theme_controller.dart';

/// Public links shown in the About section.
///
/// TODO: confirm these handles — they are derived from the git author
/// name until the real GitHub/Ko-fi handles land here.
const String _githubUrl = 'https://github.com/yacineboudebouz';
const String _githubHandle = '@yacineboudebouz';
const String _kofiUrl = 'https://ko-fi.com/yacineboudebouz';
const String _kofiHandle = '@yacineboudebouz';

/// The place for the things you change rarely.
///
/// Appearance, categories, archive and backup were four controls competing with the
/// habit list for space. They belong behind one door: none of them is a daily act, and
/// the list is.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  /// One status line rather than a snackbar per action: backup is a slow, deliberate
  /// thing, and its outcome should stay on screen where it can be read.
  String? _status;
  bool _isBusy = false;
  String? _version;

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then((PackageInfo info) {
      if (mounted) {
        setState(() => _version = info.version);
      }
    });
  }

  Future<void> _run(Future<String?> Function() action) async {
    if (_isBusy) {
      return;
    }
    setState(() {
      _isBusy = true;
      _status = null;
    });
    final String? message = await action();
    if (!mounted) {
      return;
    }
    setState(() {
      _isBusy = false;
      _status = message;
    });
  }

  Future<void> _openLink(String url) async {
    final bool opened = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
    if (!opened && mounted) {
      setState(() => _status = AppStrings.linkFailed);
    }
  }

  void _showPrivacy() {
    showAppInfoDialog(
      context: context,
      title: AppStrings.privacy,
      paragraphs: AppStrings.privacyParagraphs,
    );
  }

  void _showLicenses() {
    showLicensePage(
      context: context,
      applicationName: AppStrings.appName,
      applicationVersion: _version,
    );
  }

  Future<void> _pickAppearance(BuildContext context) async {
    final ThemeMode current =
        ref.read(themeControllerProvider).value ?? ThemeController.defaultMode;
    final int? picked = await showAppDialog<int>(
      context: context,
      builder: (BuildContext context) => SettingsChoiceDialog(
        title: AppStrings.appearance,
        options: <String>[
          AppStrings.appearanceDark,
          AppStrings.appearanceLight,
          AppStrings.appearanceSystem,
        ],
        selectedIndex: ThemeMode.values.indexOf(current),
      ),
    );
    if (picked == null || !mounted) {
      return;
    }
    await ref
        .read(themeControllerProvider.notifier)
        .set(ThemeMode.values[picked]);
  }

  Future<void> _pickLayout(BuildContext context) async {
    final HomeLayout current = ref.read(todayHolderProvider).layout;
    final int? picked = await showAppDialog<int>(
      context: context,
      builder: (BuildContext context) => SettingsChoiceDialog(
        title: AppStrings.layout,
        options: <String>[
          AppStrings.layoutList,
          AppStrings.layoutGrid,
          AppStrings.layoutAgenda,
        ],
        selectedIndex: current.index,
      ),
    );
    if (picked == null || !mounted) {
      return;
    }
    ref.read(todayHolderProvider.notifier).setLayout(HomeLayout.values[picked]);
  }

  Future<void> _pickLanguage(BuildContext context) async {
    final AppLocale? picked = await showAppDialog<AppLocale>(
      context: context,
      builder: (BuildContext context) =>
          LanguagePickerDialog(current: ref.read(localeControllerProvider)),
    );
    if (picked == null || !mounted) {
      return;
    }
    await ref.read(localeControllerProvider.notifier).set(picked);
  }

  Future<String?> _backUp() async {
    try {
      final BackupService service = ref.read(backupServiceProvider);
      final BackupSnapshot snapshot = await service.snapshot();
      if (snapshot.isEmpty) {
        return AppStrings.backupNothing;
      }
      final file = await service.writeBackup(snapshot);
      await SharePlus.instance.share(
        ShareParams(
          files: <XFile>[XFile(file.path)],
          subject: AppStrings.backupSubject,
        ),
      );
      return AppStrings.backupMade(
        file.path.split(PlatformSeparator.value).last,
      );
    } on Object catch (error) {
      return AppStrings.backupFailed(error.toString());
    }
  }

  Future<String?> _restore() async {
    final BackupService service = ref.read(backupServiceProvider);
    final List<File> backups = await service.listBackups();
    if (!mounted) {
      return null;
    }
    if (backups.isEmpty) {
      return AppStrings.backupNone;
    }
    final File newest = backups.first;
    final bool confirmed = await showAppConfirmDialog(
      context: context,
      title: AppStrings.restoreTitle,
      body: AppStrings.restoreBody,
      confirmLabel: AppStrings.restore,
      isDestructive: true,
    );
    if (!confirmed) {
      return null;
    }
    try {
      await service.restore(await service.readBackup(newest));
      return AppStrings.restoreDone;
    } on CorruptBackup catch (error) {
      return AppStrings.backupFailed(error.reason);
    } on Object catch (error) {
      return AppStrings.backupFailed(error.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final ThemeMode themeMode =
        ref.watch(themeControllerProvider).value ?? ThemeController.defaultMode;
    final int archivedCount =
        ref.watch(archivedHabitsProvider).value?.length ?? 0;

    final String appearance = switch (themeMode) {
      ThemeMode.dark => AppStrings.appearanceDark,
      ThemeMode.light => AppStrings.appearanceLight,
      ThemeMode.system => AppStrings.appearanceSystem,
    };

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            SettingsHeader(onClose: () => Navigator.of(context).pop()),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.huge,
                ),
                children: <Widget>[
                  // One card, five rows, hairlines between — the settings
                  // are one list, not five competing panels.
                  AppSurface(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: <Widget>[
                        SettingsRow(
                          label: AppStrings.appearance,
                          icon: AppIcons.appearance,
                          iconHue: 258,
                          value: appearance,
                          onTap: () => _pickAppearance(context),
                        ),
                        Divider(height: 1, thickness: 1, color: palette.border),
                        SettingsRow(
                          label: AppStrings.language,
                          icon: AppIcons.language,
                          iconHue: 176,
                          value: ref
                              .watch(localeControllerProvider)
                              .displayName,
                          onTap: () => _pickLanguage(context),
                        ),
                        Divider(height: 1, thickness: 1, color: palette.border),
                        SettingsRow(
                          label: AppStrings.layout,
                          icon: AppIcons.layout,
                          iconHue: 142,
                          value: switch (ref
                              .watch(todayHolderProvider)
                              .layout) {
                            HomeLayout.list => AppStrings.layoutList,
                            HomeLayout.grid => AppStrings.layoutGrid,
                            HomeLayout.agenda => AppStrings.layoutAgenda,
                          },
                          onTap: () => _pickLayout(context),
                        ),
                        Divider(height: 1, thickness: 1, color: palette.border),
                        SettingsRow(
                          label: AppStrings.categories,
                          icon: AppIcons.categories,
                          iconHue: 38,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const CategoriesScreen(),
                            ),
                          ),
                        ),
                        Divider(height: 1, thickness: 1, color: palette.border),
                        SettingsRow(
                          label: AppStrings.archive,
                          icon: AppIcons.archive,
                          iconHue: 12,
                          value: archivedCount == 0 ? null : '$archivedCount',
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const ArchiveScreen(),
                            ),
                          ),
                        ),
                        Divider(height: 1, thickness: 1, color: palette.border),
                        SettingsRow(
                          label: AppStrings.shareCard,
                          icon: AppIcons.share,
                          iconHue: 200,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const ShareCardScreen(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    AppStrings.backup.toUpperCase(),
                    style: text.labelSmall?.copyWith(
                      color: palette.onSurfaceMuted,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppSurface(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(AppStrings.backupBody, style: text.bodyMedium),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: BackupActionButton(
                                icon: AppIcons.backup,
                                label: AppStrings.backupNow,
                                background: _isBusy
                                    ? palette.surfaceSunken
                                    : palette.accent,
                                foreground: _isBusy
                                    ? palette.onSurfaceDisabled
                                    : palette.onAccent,
                                onTap: _isBusy ? null : () => _run(_backUp),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: BackupActionButton(
                                icon: AppIcons.restore,
                                label: AppStrings.restore,
                                background: palette.surfaceSunken,
                                foreground: _isBusy
                                    ? palette.onSurfaceDisabled
                                    : palette.onSurface,
                                onTap: _isBusy ? null : () => _run(_restore),
                              ),
                            ),
                          ],
                        ),
                        if (_status != null) ...<Widget>[
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            _status!,
                            style: text.bodySmall?.copyWith(
                              color: palette.onSurfaceMuted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    AppStrings.about.toUpperCase(),
                    style: text.labelSmall?.copyWith(
                      color: palette.onSurfaceMuted,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppSurface(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: <Widget>[
                        SettingsRow(
                          label: AppStrings.github,
                          icon: AppIcons.github,
                          iconHue: 258,
                          value: _githubHandle,
                          onTap: () => _openLink(_githubUrl),
                        ),
                        Divider(height: 1, thickness: 1, color: palette.border),
                        SettingsRow(
                          label: AppStrings.supportKofi,
                          icon: AppIcons.coffee,
                          iconHue: 38,
                          value: _kofiHandle,
                          onTap: () => _openLink(_kofiUrl),
                        ),
                        Divider(height: 1, thickness: 1, color: palette.border),
                        SettingsRow(
                          label: AppStrings.privacy,
                          icon: AppIcons.privacy,
                          iconHue: 142,
                          onTap: _showPrivacy,
                        ),
                        Divider(height: 1, thickness: 1, color: palette.border),
                        SettingsRow(
                          label: AppStrings.licenses,
                          icon: AppIcons.licenses,
                          iconHue: 200,
                          onTap: _showLicenses,
                        ),
                      ],
                    ),
                  ),
                  if (_version != null) ...<Widget>[
                    const SizedBox(height: AppSpacing.md),
                    Center(
                      child: Column(
                        children: <Widget>[
                          const DriftLogo(size: 30),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            AppStrings.versionLine(_version!),
                            style: text.bodySmall?.copyWith(
                              color: palette.onSurfaceMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SettingsHeader extends StatelessWidget {
  const SettingsHeader({super.key, required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        0,
      ),
      child: Row(
        children: <Widget>[
          AppCircleAction(
            icon: AppIcons.back,
            label: AppStrings.back,
            onPressed: onClose,
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            AppStrings.settings,
            style: text.titleLarge?.copyWith(
              color: palette.onSurface,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

/// One navigable setting, inside the settings card.
///
/// The glyph sits in a pastel disc — the ramp's palest step of [iconHue] —
/// so the five rows file themselves by colour before a label is read.
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.label,
    required this.icon,
    required this.iconHue,
    this.value,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final double iconHue;

  /// The current state, when there is one worth showing.
  final String? value;

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final HabitColorRamp ramp = context.habitRampFor(iconHue);

    return Semantics(
      button: true,
      label: value == null ? label : '$label, $value',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          constraints: const BoxConstraints(minHeight: 60),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Row(
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: ramp.weakest,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 19, color: ramp.accent),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  label,
                  style: text.bodyLarge?.copyWith(
                    color: palette.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (value != null) ...<Widget>[
                Text(
                  value!,
                  style: text.bodyMedium?.copyWith(
                    color: palette.onSurfaceMuted,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
              ],
              Icon(
                AppIcons.chevron,
                size: AppSizes.iconMd,
                color: palette.onSurfaceMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One of the backup card's two pill actions.
class BackupActionButton extends StatelessWidget {
  const BackupActionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: background,
            borderRadius: AppRadii.pillAll,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 18, color: foreground),
              const SizedBox(width: AppSpacing.xs),
              Text(
                label,
                style: text.bodyLarge?.copyWith(
                  color: foreground,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One choice from a short list, checked — the honest version of a row
/// with a chevron: tapping it opens this, and this is what pops.
class SettingsChoiceDialog extends StatelessWidget {
  const SettingsChoiceDialog({
    super.key,
    required this.title,
    required this.options,
    required this.selectedIndex,
  });

  final String title;
  final List<String> options;
  final int selectedIndex;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return AppDialog(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: text.titleLarge?.copyWith(color: palette.onSurface),
          ),
          const SizedBox(height: AppSpacing.md),
          for (int index = 0; index < options.length; index++)
            Semantics(
              button: true,
              selected: index == selectedIndex,
              label: options[index],
              excludeSemantics: true,
              child: GestureDetector(
                onTap: () => Navigator.of(context).pop(index),
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          options[index],
                          style: text.bodyLarge?.copyWith(
                            color: palette.onSurface,
                            fontWeight: index == selectedIndex
                                ? FontWeight.w700
                                : FontWeight.w400,
                          ),
                        ),
                      ),
                      if (index == selectedIndex)
                        Icon(
                          AppIcons.check,
                          size: AppSizes.iconMd,
                          color: palette.accent,
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Which language the app speaks, each named in itself.
class LanguagePickerDialog extends StatelessWidget {
  const LanguagePickerDialog({super.key, required this.current});

  final AppLocale current;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return AppDialog(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            AppStrings.language,
            style: text.titleLarge?.copyWith(color: palette.onSurface),
          ),
          const SizedBox(height: AppSpacing.md),
          for (final AppLocale locale in AppLocale.values)
            Semantics(
              button: true,
              selected: locale == current,
              label: locale.displayName,
              excludeSemantics: true,
              child: GestureDetector(
                onTap: () => Navigator.of(context).pop(locale),
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          locale.displayName,
                          style: text.bodyLarge?.copyWith(
                            color: palette.onSurface,
                            fontWeight: locale == current
                                ? FontWeight.w700
                                : FontWeight.w400,
                          ),
                        ),
                      ),
                      if (locale == current)
                        Icon(
                          AppIcons.check,
                          size: AppSizes.iconMd,
                          color: palette.accent,
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Just the filename, for a status line — a full path is noise.
abstract final class PlatformSeparator {
  static String value = Platform.pathSeparator;
}
