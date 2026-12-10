// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'today_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The current calendar day.
///
/// App-wide rather than per-screen, because "today" is the anchor every habit
/// streak is measured against — two screens disagreeing about what day it is
/// would be a bug nobody could reproduce.
///
/// It refreshes itself just after local midnight. Without that, an app left
/// open overnight would keep offering yesterday, and a tap at 00:05 would
/// complete the wrong day.

@ProviderFor(today)
final todayProvider = TodayProvider._();

/// The current calendar day.
///
/// App-wide rather than per-screen, because "today" is the anchor every habit
/// streak is measured against — two screens disagreeing about what day it is
/// would be a bug nobody could reproduce.
///
/// It refreshes itself just after local midnight. Without that, an app left
/// open overnight would keep offering yesterday, and a tap at 00:05 would
/// complete the wrong day.

final class TodayProvider extends $FunctionalProvider<Day, Day, Day>
    with $Provider<Day> {
  /// The current calendar day.
  ///
  /// App-wide rather than per-screen, because "today" is the anchor every habit
  /// streak is measured against — two screens disagreeing about what day it is
  /// would be a bug nobody could reproduce.
  ///
  /// It refreshes itself just after local midnight. Without that, an app left
  /// open overnight would keep offering yesterday, and a tap at 00:05 would
  /// complete the wrong day.
  TodayProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'todayProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$todayHash();

  @$internal
  @override
  $ProviderElement<Day> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Day create(Ref ref) {
    return today(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Day value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Day>(value),
    );
  }
}

String _$todayHash() => r'11e18cedec9389965e25aab69eca6500bfc348db';
