// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'note_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Writes and removes notes.
///
/// One controller for both, because they are the same operation class — write
/// something, or take it back. It owns no values: the text lives in the field's
/// controller, and the list lives in the stream.

@ProviderFor(NoteController)
final noteControllerProvider = NoteControllerProvider._();

/// Writes and removes notes.
///
/// One controller for both, because they are the same operation class — write
/// something, or take it back. It owns no values: the text lives in the field's
/// controller, and the list lives in the stream.
final class NoteControllerProvider
    extends $AsyncNotifierProvider<NoteController, void> {
  /// Writes and removes notes.
  ///
  /// One controller for both, because they are the same operation class — write
  /// something, or take it back. It owns no values: the text lives in the field's
  /// controller, and the list lives in the stream.
  NoteControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'noteControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$noteControllerHash();

  @$internal
  @override
  NoteController create() => NoteController();
}

String _$noteControllerHash() => r'0c44eb9486526162b45eb99e2d197c31e39e012d';

/// Writes and removes notes.
///
/// One controller for both, because they are the same operation class — write
/// something, or take it back. It owns no values: the text lives in the field's
/// controller, and the list lives in the stream.

abstract class _$NoteController extends $AsyncNotifier<void> {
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
