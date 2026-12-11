// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'voice_note_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Records voice notes.
///
/// Holds a native `AudioRecorder` and an amplitude subscription, which makes it a resource
/// owner rather than a value holder. Two consequences, both learned the hard way:
///
/// 1. **The screen must `watch` this provider**, not only `read` it. `read` does not keep a
///    provider alive, so the controller was being torn down — and its recorder disposed — the
///    instant the read returned, mid-recording. Watching is the fix, and auto-dispose is then
///    exactly right: when the screen closes, the microphone is released.
/// 2. **Every `ref` use after an `await` is guarded with `ref.mounted`.** A controller that
///    outlives its listener, or is disposed while a platform call is in flight, must not throw
///    `UnmountedRefException` into a tap handler.
///
/// Nothing is recorded automatically: the microphone is requested at the moment of recording,
/// never at launch.

@ProviderFor(VoiceNoteController)
final voiceNoteControllerProvider = VoiceNoteControllerProvider._();

/// Records voice notes.
///
/// Holds a native `AudioRecorder` and an amplitude subscription, which makes it a resource
/// owner rather than a value holder. Two consequences, both learned the hard way:
///
/// 1. **The screen must `watch` this provider**, not only `read` it. `read` does not keep a
///    provider alive, so the controller was being torn down — and its recorder disposed — the
///    instant the read returned, mid-recording. Watching is the fix, and auto-dispose is then
///    exactly right: when the screen closes, the microphone is released.
/// 2. **Every `ref` use after an `await` is guarded with `ref.mounted`.** A controller that
///    outlives its listener, or is disposed while a platform call is in flight, must not throw
///    `UnmountedRefException` into a tap handler.
///
/// Nothing is recorded automatically: the microphone is requested at the moment of recording,
/// never at launch.
final class VoiceNoteControllerProvider
    extends $NotifierProvider<VoiceNoteController, VoiceNotePhase> {
  /// Records voice notes.
  ///
  /// Holds a native `AudioRecorder` and an amplitude subscription, which makes it a resource
  /// owner rather than a value holder. Two consequences, both learned the hard way:
  ///
  /// 1. **The screen must `watch` this provider**, not only `read` it. `read` does not keep a
  ///    provider alive, so the controller was being torn down — and its recorder disposed — the
  ///    instant the read returned, mid-recording. Watching is the fix, and auto-dispose is then
  ///    exactly right: when the screen closes, the microphone is released.
  /// 2. **Every `ref` use after an `await` is guarded with `ref.mounted`.** A controller that
  ///    outlives its listener, or is disposed while a platform call is in flight, must not throw
  ///    `UnmountedRefException` into a tap handler.
  ///
  /// Nothing is recorded automatically: the microphone is requested at the moment of recording,
  /// never at launch.
  VoiceNoteControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'voiceNoteControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$voiceNoteControllerHash();

  @$internal
  @override
  VoiceNoteController create() => VoiceNoteController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VoiceNotePhase value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VoiceNotePhase>(value),
    );
  }
}

String _$voiceNoteControllerHash() =>
    r'17cc683e754dc91ede7bf451e364df12b70af724';

/// Records voice notes.
///
/// Holds a native `AudioRecorder` and an amplitude subscription, which makes it a resource
/// owner rather than a value holder. Two consequences, both learned the hard way:
///
/// 1. **The screen must `watch` this provider**, not only `read` it. `read` does not keep a
///    provider alive, so the controller was being torn down — and its recorder disposed — the
///    instant the read returned, mid-recording. Watching is the fix, and auto-dispose is then
///    exactly right: when the screen closes, the microphone is released.
/// 2. **Every `ref` use after an `await` is guarded with `ref.mounted`.** A controller that
///    outlives its listener, or is disposed while a platform call is in flight, must not throw
///    `UnmountedRefException` into a tap handler.
///
/// Nothing is recorded automatically: the microphone is requested at the moment of recording,
/// never at launch.

abstract class _$VoiceNoteController extends $Notifier<VoiceNotePhase> {
  VoiceNotePhase build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<VoiceNotePhase, VoiceNotePhase>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<VoiceNotePhase, VoiceNotePhase>,
              VoiceNotePhase,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
