// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'voice_note_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Records and plays voice notes.
///
/// One controller for both directions because they are mutually exclusive: you cannot
/// listen to a note and record over it, and a single phase makes that impossible rather
/// than merely discouraged.
///
/// Nothing is recorded automatically. Microphone access is asked for at the moment of
/// recording, because a permission prompt at launch is a permission prompt nobody
/// understands.

@ProviderFor(VoiceNoteController)
final voiceNoteControllerProvider = VoiceNoteControllerProvider._();

/// Records and plays voice notes.
///
/// One controller for both directions because they are mutually exclusive: you cannot
/// listen to a note and record over it, and a single phase makes that impossible rather
/// than merely discouraged.
///
/// Nothing is recorded automatically. Microphone access is asked for at the moment of
/// recording, because a permission prompt at launch is a permission prompt nobody
/// understands.
final class VoiceNoteControllerProvider
    extends $NotifierProvider<VoiceNoteController, VoiceNotePhase> {
  /// Records and plays voice notes.
  ///
  /// One controller for both directions because they are mutually exclusive: you cannot
  /// listen to a note and record over it, and a single phase makes that impossible rather
  /// than merely discouraged.
  ///
  /// Nothing is recorded automatically. Microphone access is asked for at the moment of
  /// recording, because a permission prompt at launch is a permission prompt nobody
  /// understands.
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
    r'd5830cbd9da58eb2e1a7484cc0c97eca25647eff';

/// Records and plays voice notes.
///
/// One controller for both directions because they are mutually exclusive: you cannot
/// listen to a note and record over it, and a single phase makes that impossible rather
/// than merely discouraged.
///
/// Nothing is recorded automatically. Microphone access is asked for at the moment of
/// recording, because a permission prompt at launch is a permission prompt nobody
/// understands.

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
