import 'dart:async';

import 'package:record/record.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/media_providers.dart';
import '../data/note_providers.dart';
import '../domain/domain.dart';

part 'voice_note_controller.g.dart';

/// What the voice control is doing.
enum VoiceNotePhase { idle, recording }

/// Records and plays voice notes.
///
/// One controller for both directions because they are mutually exclusive: you cannot
/// listen to a note and record over it, and a single phase makes that impossible rather
/// than merely discouraged.
///
/// Nothing is recorded automatically. Microphone access is asked for at the moment of
/// recording, because a permission prompt at launch is a permission prompt nobody
/// understands.
/// **Keep-alive, and that is the fix for a real bug.** This controller owns a native
/// `AudioRecorder` and a live amplitude subscription. The recorder screen only calls
/// `ref.read`, which does not keep a provider alive — so with auto-dispose the controller was
/// torn down the instant the read returned, disposing the recorder mid-recording. Anything
/// holding a platform resource has to outlive the widget that asked for it.
@Riverpod(keepAlive: true)
class VoiceNoteController extends _$VoiceNoteController {
  AudioRecorder? _recorder;
  StreamSubscription<Amplitude>? _amplitudeSubscription;

  /// Normalised input level, 0–1, while recording.
  ///
  /// A broadcast stream so the recorder screen can draw a meter without the controller
  /// knowing what a meter is. The dB value from the platform is negative (0 at clipping,
  /// around -50 at silence), which is useless to a painter.
  final StreamController<double> _levels = StreamController<double>.broadcast();
  Stream<double> get levelStream => _levels.stream;
  DateTime? _startedAt;
  String? _pendingRelative;

  @override
  VoiceNotePhase build() {
    ref.onDispose(() {
      unawaited(_amplitudeSubscription?.cancel());
      unawaited(_recorder?.dispose());
      unawaited(_levels.close());
    });
    return VoiceNotePhase.idle;
  }

  /// Begins recording. Returns false when the microphone was refused.
  Future<bool> startRecording() async {
    if (state != VoiceNotePhase.idle) {
      return false;
    }
    final recorder = _recorder ??= AudioRecorder();
    final bool granted = await recorder.hasPermission();
    if (!granted) {
      return false;
    }

    final (:String absolute, :String relative) = await ref
        .read(mediaStoreProvider)
        .newRecordingPath();
    await recorder.start(const RecordConfig(), path: absolute);

    _pendingRelative = relative;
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

  /// Ends recording and files the note. Returns false if there was nothing to file.
  Future<bool> stopRecordingAndSave({
    required String habitId,
    required Day day,
  }) async {
    if (state != VoiceNotePhase.recording) {
      return false;
    }
    await _amplitudeSubscription?.cancel();
    _amplitudeSubscription = null;
    final String? path = await _recorder?.stop();
    final String? relative = _pendingRelative;
    final DateTime? started = _startedAt;
    final int durationMs = started == null
        ? 0
        : DateTime.now().difference(started).inMilliseconds;

    _pendingRelative = null;
    _startedAt = null;
    state = VoiceNotePhase.idle;

    if (path == null || relative == null) {
      return false;
    }
    // A tap that started and stopped instantly leaves a file with nothing in it.
    if (durationMs < 400) {
      await ref.read(mediaStoreProvider).delete(relative);
      return false;
    }

    await ref
        .read(noteRepositoryProvider)
        .addAudio(
          habitId: habitId,
          day: day,
          relativeMediaPath: relative,
          durationMs: durationMs,
        );
    return true;
  }

  /// Records and discards.
  Future<void> cancelRecording() async {
    if (state != VoiceNotePhase.recording) {
      return;
    }
    await _amplitudeSubscription?.cancel();
    _amplitudeSubscription = null;
    await _recorder?.stop();
    final String? relative = _pendingRelative;
    _pendingRelative = null;
    _startedAt = null;
    state = VoiceNotePhase.idle;
    if (relative != null) {
      await ref.read(mediaStoreProvider).delete(relative);
    }
  }

}
