import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../providers/database_provider.dart';
import '../../../shared/services/settings/settings_repository.dart';

part 'settings_providers.g.dart';

/// Access to stored preferences.
@riverpod
SettingsRepository settingsRepository(Ref ref) =>
    SettingsRepository(ref.watch(appDatabaseProvider));
