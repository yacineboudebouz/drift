import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../shared/services/database/app_database.dart';

part 'database_provider.g.dart';

/// The app's single database handle.
///
/// **Keep-alive, and this one is not negotiable.** Drift invalidates `watch()`
/// streams per *database instance*, not per file. If this provider is torn down and
/// re-created — which auto-dispose would do whenever the last repository stopped
/// listening — the app gets a second connection to the same file. Writes made
/// through the new connection are persisted and read back on the next launch, but
/// they never notify the streams still held by the first one, so the running UI
/// silently keeps showing stale rows.
///
/// That is exactly what happened: archiving a habit persisted, but the home screen
/// kept it until a restart. One connection for the app's lifetime is the only way a
/// stream query can be trusted, and closing it is tied to the container.
@Riverpod(keepAlive: true)
AppDatabase appDatabase(Ref ref) {
  final AppDatabase database = AppDatabase.open();
  ref.onDispose(() => database.close());
  return database;
}
