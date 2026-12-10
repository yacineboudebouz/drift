// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'habit_widget_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Pushes today's habits to the home-screen widget.

@ProviderFor(habitWidgetService)
final habitWidgetServiceProvider = HabitWidgetServiceProvider._();

/// Pushes today's habits to the home-screen widget.

final class HabitWidgetServiceProvider
    extends
        $FunctionalProvider<
          HabitWidgetService,
          HabitWidgetService,
          HabitWidgetService
        >
    with $Provider<HabitWidgetService> {
  /// Pushes today's habits to the home-screen widget.
  HabitWidgetServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'habitWidgetServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$habitWidgetServiceHash();

  @$internal
  @override
  $ProviderElement<HabitWidgetService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  HabitWidgetService create(Ref ref) {
    return habitWidgetService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HabitWidgetService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HabitWidgetService>(value),
    );
  }
}

String _$habitWidgetServiceHash() =>
    r'1a35c9a67e8c384f6853f5d9668a81e3f168de1a';
