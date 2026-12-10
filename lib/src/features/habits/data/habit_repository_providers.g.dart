// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'habit_repository_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Access to habits.
///
/// Deliberately not keep-alive: a repository holds no state of its own, only a
/// reference to the database, so rebuilding it costs nothing and leaving it
/// alive forever would just be a leak with good manners.

@ProviderFor(habitRepository)
final habitRepositoryProvider = HabitRepositoryProvider._();

/// Access to habits.
///
/// Deliberately not keep-alive: a repository holds no state of its own, only a
/// reference to the database, so rebuilding it costs nothing and leaving it
/// alive forever would just be a leak with good manners.

final class HabitRepositoryProvider
    extends
        $FunctionalProvider<HabitRepository, HabitRepository, HabitRepository>
    with $Provider<HabitRepository> {
  /// Access to habits.
  ///
  /// Deliberately not keep-alive: a repository holds no state of its own, only a
  /// reference to the database, so rebuilding it costs nothing and leaving it
  /// alive forever would just be a leak with good manners.
  HabitRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'habitRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$habitRepositoryHash();

  @$internal
  @override
  $ProviderElement<HabitRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  HabitRepository create(Ref ref) {
    return habitRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HabitRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HabitRepository>(value),
    );
  }
}

String _$habitRepositoryHash() => r'07d55cd20038fb7f1893a674f4261518c0d18bbc';

/// Access to per-day records.

@ProviderFor(dayLogRepository)
final dayLogRepositoryProvider = DayLogRepositoryProvider._();

/// Access to per-day records.

final class DayLogRepositoryProvider
    extends
        $FunctionalProvider<
          DayLogRepository,
          DayLogRepository,
          DayLogRepository
        >
    with $Provider<DayLogRepository> {
  /// Access to per-day records.
  DayLogRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'dayLogRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$dayLogRepositoryHash();

  @$internal
  @override
  $ProviderElement<DayLogRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DayLogRepository create(Ref ref) {
    return dayLogRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DayLogRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DayLogRepository>(value),
    );
  }
}

String _$dayLogRepositoryHash() => r'f281f6d35da2ae7b8e83fd3f5f4991527813be05';
