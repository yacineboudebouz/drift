// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'statistics_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// A habit's statistics, derived from the entry the detail screen already holds.
///
/// Derived rather than fetched: the history it needs is the history already loaded,
/// so there is no second query and no chance of the numbers disagreeing with the
/// streaks shown next to them.

@ProviderFor(habitStatistics)
final habitStatisticsProvider = HabitStatisticsFamily._();

/// A habit's statistics, derived from the entry the detail screen already holds.
///
/// Derived rather than fetched: the history it needs is the history already loaded,
/// so there is no second query and no chance of the numbers disagreeing with the
/// streaks shown next to them.

final class HabitStatisticsProvider
    extends
        $FunctionalProvider<
          HabitStatistics?,
          HabitStatistics?,
          HabitStatistics?
        >
    with $Provider<HabitStatistics?> {
  /// A habit's statistics, derived from the entry the detail screen already holds.
  ///
  /// Derived rather than fetched: the history it needs is the history already loaded,
  /// so there is no second query and no chance of the numbers disagreeing with the
  /// streaks shown next to them.
  HabitStatisticsProvider._({
    required HabitStatisticsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'habitStatisticsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$habitStatisticsHash();

  @override
  String toString() {
    return r'habitStatisticsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<HabitStatistics?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  HabitStatistics? create(Ref ref) {
    final argument = this.argument as String;
    return habitStatistics(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HabitStatistics? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HabitStatistics?>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is HabitStatisticsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$habitStatisticsHash() => r'0012f343c3864f89aa371b9254eb196f2761e1b9';

/// A habit's statistics, derived from the entry the detail screen already holds.
///
/// Derived rather than fetched: the history it needs is the history already loaded,
/// so there is no second query and no chance of the numbers disagreeing with the
/// streaks shown next to them.

final class HabitStatisticsFamily extends $Family
    with $FunctionalFamilyOverride<HabitStatistics?, String> {
  HabitStatisticsFamily._()
    : super(
        retry: null,
        name: r'habitStatisticsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// A habit's statistics, derived from the entry the detail screen already holds.
  ///
  /// Derived rather than fetched: the history it needs is the history already loaded,
  /// so there is no second query and no chance of the numbers disagreeing with the
  /// streaks shown next to them.

  HabitStatisticsProvider call(String habitId) =>
      HabitStatisticsProvider._(argument: habitId, from: this);

  @override
  String toString() => r'habitStatisticsProvider';
}
