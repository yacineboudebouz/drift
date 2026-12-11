// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'today_holder.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The single writer of the home screen's state.
///
/// Every mutation goes through `copyWith`, so there is exactly one owner of
/// "which day am I looking at" and no widget can drift out of agreement with
/// another.

@ProviderFor(TodayHolder)
final todayHolderProvider = TodayHolderProvider._();

/// The single writer of the home screen's state.
///
/// Every mutation goes through `copyWith`, so there is exactly one owner of
/// "which day am I looking at" and no widget can drift out of agreement with
/// another.
final class TodayHolderProvider
    extends $NotifierProvider<TodayHolder, TodayState> {
  /// The single writer of the home screen's state.
  ///
  /// Every mutation goes through `copyWith`, so there is exactly one owner of
  /// "which day am I looking at" and no widget can drift out of agreement with
  /// another.
  TodayHolderProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'todayHolderProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$todayHolderHash();

  @$internal
  @override
  TodayHolder create() => TodayHolder();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TodayState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TodayState>(value),
    );
  }
}

String _$todayHolderHash() => r'd325ae89f0f89ad63ac715568e292dcb8cc62184';

/// The single writer of the home screen's state.
///
/// Every mutation goes through `copyWith`, so there is exactly one owner of
/// "which day am I looking at" and no widget can drift out of agreement with
/// another.

abstract class _$TodayHolder extends $Notifier<TodayState> {
  TodayState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<TodayState, TodayState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<TodayState, TodayState>,
              TodayState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
