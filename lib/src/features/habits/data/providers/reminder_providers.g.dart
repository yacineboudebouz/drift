// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reminder_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The one reminder service for the app.
///
/// Keep-alive so the notification plugin is initialised once. Re-creating it would
/// re-initialise the platform channel and re-read the timezone database for no
/// benefit.

@ProviderFor(reminderService)
final reminderServiceProvider = ReminderServiceProvider._();

/// The one reminder service for the app.
///
/// Keep-alive so the notification plugin is initialised once. Re-creating it would
/// re-initialise the platform channel and re-read the timezone database for no
/// benefit.

final class ReminderServiceProvider
    extends
        $FunctionalProvider<ReminderService, ReminderService, ReminderService>
    with $Provider<ReminderService> {
  /// The one reminder service for the app.
  ///
  /// Keep-alive so the notification plugin is initialised once. Re-creating it would
  /// re-initialise the platform channel and re-read the timezone database for no
  /// benefit.
  ReminderServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reminderServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reminderServiceHash();

  @$internal
  @override
  $ProviderElement<ReminderService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ReminderService create(Ref ref) {
    return reminderService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ReminderService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ReminderService>(value),
    );
  }
}

String _$reminderServiceHash() => r'd069071a3c1ecfd3b56fb444132415b9e0cde5c9';
