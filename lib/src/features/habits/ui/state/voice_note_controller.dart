import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:record/record.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/providers/media_providers.dart';
import '../../data/services/media_store.dart';
import '../../data/providers/note_providers.dart';
import '../../data/repositories/note_repository.dart';
import '../../domain/domain.dart';

part 'voice_note_controller.g.dart';

/// What the voice control is doing.
enum VoiceNotePhase { idle, recording }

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
@riverpod
class VoiceNoteController extends _$VoiceNoteController {
  AudioRecorder? _recorder;
  StreamSubscription<Amplitude>? _amplitudeSubscription;
  DateTime? _startedAt;
  String? _pendingRelative;

  /// Normalised input level, 0–1, while recording.
  ///
  /// A broadcast stream so the recorder screen can draw a meter without this class knowing
  /// what a meter is. The dB value from the platform is negative (0 at clipping, around -50
  /// at silence), which is useless to a painter.
  final StreamController<double> _levels = StreamController<double>.broadcast();
  Stream<double> get levelStream => _levels.stream;

  @override
  VoiceNotePhase build() {
    ref.onDispose(() {
      // Dispose order matters: stop feeding the stream, then release the device.
      unawaited(_amplitudeSubscription?.cancel());
      _amplitudeSubscription = null;
      unawaited(_recorder?.dispose());
      _recorder = null;
      unawaited(_levels.close());
    });
    return VoiceNotePhase.idle;
  }

  /// Begins recording. Returns false when the microphone was refused or is unavailable.
  Future<bool> startRecording() async {
    if (state != VoiceNotePhase.idle || !ref.mounted) {
      return false;
    }

    // Read dependencies before any await, so nothing touches `ref` after a gap.
    final MediaStore media = ref.read(mediaStoreProvider);
    final AudioRecorder recorder = _recorder ??= AudioRecorder();

    final bool granted = await recorder.hasPermission();
    if (!ref.mounted || !granted) {
      return false;
    }

    final ({String absolute, String relative}) paths;
    try {
      paths = await media.newRecordingPath();
      await recorder.start(const RecordConfig(), path: paths.absolute);
    } on Object catch (error) {
      debugPrint('VOICE_RECORD_FAILED: $error');
      return false;
    }
    if (!ref.mounted) {
      // The screen went away while the platform was starting. Release the device.
      await recorder.cancel();
      return false;
    }

    _pendingRelative = paths.relative;
    _startedAt = DateTime.now();

    _amplitudeSubscription = recorder
        .onAmplitudeChanged(const Duration(milliseconds: 90))
        .listen((Amplitude value) {
          // -50 dB → 0, 0 dB → 1, clamped: the floor varies by device.
          final double level = ((value.current + 50) / 50).clamp(0.0, 1.0);
          if (!_levels.isClosed) {
            _levels.add(level);
          }
        });

    state = VoiceNotePhase.recording;
    return true;
  }

  /// Ends recording and files the note. Returns false when there was nothing to file.
  Future<bool> stopRecordingAndSave({
    required String habitId,
    required Day day,
  }) async {
    if (state != VoiceNotePhase.recording || !ref.mounted) {
      return false;
    }

    // Read before the gap.
    final NoteRepository repository = ref.read(noteRepositoryProvider);
    final MediaStore media = ref.read(mediaStoreProvider);

    String? path;
    try {
      path = await _recorder?.stop();
    } on Object catch (error) {
      debugPrint('VOICE_STOP_FAILED: $error');
    }

    await _amplitudeSubscription?.cancel();
    _amplitudeSubscription = null;

    final String? relative = _pendingRelative;
    final DateTime? started = _startedAt;
    final int durationMs = started == null
        ? 0
        : DateTime.now().difference(started).inMilliseconds;

    _pendingRelative = null;
    _startedAt = null;
    if (ref.mounted) {
      state = VoiceNotePhase.idle;
    }

    if (path == null || relative == null) {
      return false;
    }
    // A tap that started and stopped instantly leaves a file with nothing in it.
    if (durationMs < 400) {
      await media.delete(relative);
      return false;
    }

    await repository.addAudio(
      habitId: habitId,
      day: day,
      relativeMediaPath: relative,
      durationMs: durationMs,
    );
    return true;
  }

  /// Stops and discards.
  Future<void> cancelRecording() async {
    if (state != VoiceNotePhase.recording) {
      return;
    }
    final MediaStore? media = ref.mounted ? ref.read(mediaStoreProvider) : null;

    try {
      await _recorder?.cancel();
    } on Object catch (error) {
      debugPrint('VOICE_CANCEL_FAILED: $error');
    }
    await _amplitudeSubscription?.cancel();
    _amplitudeSubscription = null;

    final String? relative = _pendingRelative;
    _pendingRelative = null;
    _startedAt = null;
    if (ref.mounted) {
      state = VoiceNotePhase.idle;
    }
    if (relative != null && media != null) {
      await media.delete(relative);
    }
  }
}
