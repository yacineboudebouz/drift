import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../providers/database_provider.dart';
import '../backup_service.dart';

part 'backup_providers.g.dart';

/// Reads and writes backups of the whole database.
@riverpod
BackupService backupService(Ref ref) =>
    BackupService(ref.watch(appDatabaseProvider));
