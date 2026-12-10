// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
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

@ProviderFor(appDatabase)
final appDatabaseProvider = AppDatabaseProvider._();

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

final class AppDatabaseProvider
    extends $FunctionalProvider<AppDatabase, AppDatabase, AppDatabase>
    with $Provider<AppDatabase> {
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
  AppDatabaseProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appDatabaseProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appDatabaseHash();

  @$internal
  @override
  $ProviderElement<AppDatabase> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AppDatabase create(Ref ref) {
    return appDatabase(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppDatabase value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppDatabase>(value),
    );
  }
}

String _$appDatabaseHash() => r'081c52cf6c385a322759aed18ee6cddd9a97d2cd';
