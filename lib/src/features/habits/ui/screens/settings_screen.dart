import 'dart:io' show File, Platform;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../shared/content/app_strings.dart';
import '../../../../shared/design/design.dart';
import '../../../../shared/services/backup/backup_codec.dart';
import '../../../../shared/services/backup/providers/backup_providers.dart';
import '../../../../shared/services/backup/backup_service.dart';
import '../../../../shared/widgets/app_confirm_dialog.dart';
import '../../../../shared/widgets/app_surface.dart';
import '../../../../shared/widgets/app_text_action.dart';
import '../providers/archive_provider.dart';
import './archive_screen.dart';
import './categories_screen.dart';
import './share_card_screen.dart';
import '../state/today_holder.dart';
import '../state/today_state.dart';
import '../state/theme_controller.dart';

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
      return AppStrings.backupMade(file.path.split(PlatformSeparator.value).last);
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
        ref.watch(themeControllerProvider).value ??
        ThemeController.defaultMode;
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
                  SettingsRow(
                    label: AppStrings.appearance,
                    value: appearance,
                    onTap: () =>
                        ref.read(themeControllerProvider.notifier).cycle(),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SettingsRow(
                    label: AppStrings.layout,
                    value: switch (ref.watch(todayHolderProvider).layout) {
                      HomeLayout.list => AppStrings.layoutList,
                      HomeLayout.grid => AppStrings.layoutGrid,
                      HomeLayout.agenda => AppStrings.layoutAgenda,
                    },
                    onTap: () =>
                        ref.read(todayHolderProvider.notifier).cycleLayout(),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SettingsRow(
                    label: AppStrings.categories,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const CategoriesScreen(),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SettingsRow(
                    label: AppStrings.archive,
                    value: archivedCount == 0 ? null : '$archivedCount',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ArchiveScreen(),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SettingsRow(
                    label: AppStrings.shareCard,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ShareCardScreen(),
                      ),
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
                        Text(
                          AppStrings.backupBody,
                          style: text.bodySmall?.copyWith(
                            color: palette.onSurfaceMuted,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          children: <Widget>[
                            AppTextAction(
                              label: AppStrings.backupNow,
                              onPressed: _isBusy ? null : () => _run(_backUp),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            AppTextAction(
                              label: AppStrings.restore,
                              onPressed: _isBusy ? null : () => _run(_restore),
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
        AppSpacing.sm,
        AppSpacing.sm,
        AppSpacing.lg,
        0,
      ),
      child: Row(
        children: <Widget>[
          Semantics(
            button: true,
            label: 'Back',
            excludeSemantics: true,
            child: GestureDetector(
              onTap: onClose,
              behavior: HitTestBehavior.opaque,
              child: SizedBox(
                width: AppSizes.tapTarget,
                height: AppSizes.tapTarget,
                child: Icon(AppIcons.back, color: palette.onSurface),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(AppStrings.settings, style: text.titleLarge),
        ],
      ),
    );
  }
}

/// One navigable setting.
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.label,
    this.value,
    required this.onTap,
  });

  final String label;

  /// The current state, when there is one worth showing.
  final String? value;

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return AppSurface(
      onTap: onTap,
      child: Row(
        children: <Widget>[
          Expanded(child: Text(label, style: text.bodyLarge)),
          if (value != null)
            Text(
              value!,
              style: text.bodySmall?.copyWith(color: palette.onSurfaceMuted),
            ),
          const SizedBox(width: AppSpacing.sm),
          Icon(
            AppIcons.chevron,
            size: AppSizes.iconMd,
            color: palette.onSurfaceMuted,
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
