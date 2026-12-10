import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:just_audio/just_audio.dart';
import 'package:record/record.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/media_providers.dart';
import '../data/note_providers.dart';
import '../domain/domain.dart';

part 'voice_note_controller.g.dart';

/// What the voice control is doing.
enum VoiceNotePhase { idle, recording, playing }

/// Records and plays voice notes.
///
/// One controller for both directions because they are mutually exclusive: you cannot
/// listen to a note and record over it, and a single phase makes that impossible rather
/// than merely discouraged.
///
/// Nothing is recorded automatically. Microphone access is asked for at the moment of
/// recording, because a permission prompt at launch is a permission prompt nobody
/// understands.
@riverpod
class VoiceNoteController extends _$VoiceNoteController {
  AudioRecorder? _recorder;
  AudioPlayer? _player;
  DateTime? _startedAt;
  String? _pendingRelative;

  @override
  VoiceNotePhase build() {
    ref.onDispose(() {
      unawaited(_recorder?.dispose());
      unawaited(_player?.dispose());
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
    await _recorder?.stop();
    final String? relative = _pendingRelative;
    _pendingRelative = null;
    _startedAt = null;
    state = VoiceNotePhase.idle;
    if (relative != null) {
      await ref.read(mediaStoreProvider).delete(relative);
    }
  }

  /// Plays a stored note.
  Future<void> play(String relativePath) async {
    if (state != VoiceNotePhase.idle) {
      return;
    }
    state = VoiceNotePhase.playing;
    try {
      final player = _player ??= AudioPlayer();
      await player.setFilePath(
        (await ref.read(mediaStoreProvider).resolve(relativePath)).path,
      );
      await player.play();
    } on Object catch (error) {
      debugPrint('VOICE_PLAYBACK_FAILED: $error');
    } finally {
      if (ref.mounted) {
        state = VoiceNotePhase.idle;
      }
    }
  }

  /// Stops playback early.
  Future<void> stopPlayback() async {
    await _player?.stop();
  }
}
