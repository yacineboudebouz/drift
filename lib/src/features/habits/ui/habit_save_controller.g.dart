// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'habit_save_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Creates a habit from the editor form.
///
/// One operation, one `AsyncValue`. Returns a bool so the screen knows whether to
/// close, and publishes the failure into state so the button can show it. It does
/// not touch the agenda afterwards: the habit stream reports the insert and the
/// list follows.

@ProviderFor(HabitSaveController)
final habitSaveControllerProvider = HabitSaveControllerProvider._();

/// Creates a habit from the editor form.
///
/// One operation, one `AsyncValue`. Returns a bool so the screen knows whether to
/// close, and publishes the failure into state so the button can show it. It does
/// not touch the agenda afterwards: the habit stream reports the insert and the
/// list follows.
final class HabitSaveControllerProvider
    extends $AsyncNotifierProvider<HabitSaveController, void> {
  /// Creates a habit from the editor form.
  ///
  /// One operation, one `AsyncValue`. Returns a bool so the screen knows whether to
  /// close, and publishes the failure into state so the button can show it. It does
  /// not touch the agenda afterwards: the habit stream reports the insert and the
  /// list follows.
  HabitSaveControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'habitSaveControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$habitSaveControllerHash();

  @$internal
  @override
  HabitSaveController create() => HabitSaveController();
}

String _$habitSaveControllerHash() =>
    r'79042d06d1da8cd2d76e46d1844b86f2fc0459cb';

/// Creates a habit from the editor form.
///
/// One operation, one `AsyncValue`. Returns a bool so the screen knows whether to
/// close, and publishes the failure into state so the button can show it. It does
/// not touch the agenda afterwards: the habit stream reports the insert and the
/// list follows.

abstract class _$HabitSaveController extends $AsyncNotifier<void> {
  FutureOr<void> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<void>, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<void>, void>,
              AsyncValue<void>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
