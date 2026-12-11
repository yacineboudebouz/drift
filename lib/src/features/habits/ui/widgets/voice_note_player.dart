import 'dart:async';
import 'dart:io' show File;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../../../../shared/content/app_strings.dart';
import '../../../../shared/design/design.dart';
import '../../data/providers/media_providers.dart';

/// A voice note, as a play button and a bar that fills.
///
/// Owns its own player rather than routing through the recording controller: playback is
/// per-note and must survive scrolling, and a single global player would stop one note
/// the moment another appeared. Two independent players cannot fight over a "which note
/// is playing" state that nobody needs.
///
/// The bar is the Messenger/Instagram shape — tap the button, watch the fill, read the
/// clock — because that is how people already read a voice message.
class VoiceNotePlayer extends ConsumerStatefulWidget {
  const VoiceNotePlayer({super.key, required this.relativePath});

  final String relativePath;

  @override
  ConsumerState<VoiceNotePlayer> createState() => _VoiceNotePlayerState();
}

class _VoiceNotePlayerState extends ConsumerState<VoiceNotePlayer> {
  final AudioPlayer _player = AudioPlayer();

  StreamSubscription<Duration>? _positionSubscription;
  StreamSubscription<PlayerState>? _stateSubscription;

  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  bool _isPlaying = false;
  bool _hasFailed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_prepare());
  }

  Future<void> _prepare() async {
    try {
      final File file = await ref
          .read(mediaStoreProvider)
          .resolve(widget.relativePath);
      final Duration? total = await _player.setFilePath(file.path);
      if (!mounted) {
        return;
      }
      setState(() => _duration = total ?? _duration);

      _positionSubscription = _player.positionStream.listen((Duration value) {
        if (mounted) {
          setState(() => _position = value);
        }
      });
      _stateSubscription = _player.playerStateStream.listen((
        PlayerState value,
      ) {
        if (!mounted) {
          return;
        }
        setState(() => _isPlaying = value.playing);
        // Rewind at the end, so the next tap starts the note again rather than doing
        // nothing.
        if (value.processingState == ProcessingState.completed) {
          unawaited(_player.seek(Duration.zero));
          unawaited(_player.pause());
        }
      });
    } on Object catch (error) {
      // A missing or unreadable file is a state, not a crash: say so on the row.
      debugPrint('VOICE_PLAYER_FAILED: $error');
      if (mounted) {
        setState(() => _hasFailed = true);
      }
    }
  }

  @override
  void dispose() {
    unawaited(_positionSubscription?.cancel());
    unawaited(_stateSubscription?.cancel());
    unawaited(_player.dispose());
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_isPlaying) {
      await _player.pause();
      return;
    }
    await _player.play();
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;

    if (_hasFailed) {
      return Text(
        AppStrings.notePlaying,
        style: text.bodySmall?.copyWith(color: palette.danger),
      );
    }

    final double progress = _duration.inMilliseconds <= 0
        ? 0
        : (_position.inMilliseconds / _duration.inMilliseconds).clamp(0.0, 1.0);

    return Row(
      children: <Widget>[
        Semantics(
          button: true,
          label: _isPlaying ? AppStrings.notePlaying : AppStrings.notePlay,
          excludeSemantics: true,
          child: GestureDetector(
            onTap: _toggle,
            behavior: HitTestBehavior.opaque,
            child: SizedBox(
              width: 36,
              height: 32,
              child: Icon(
                _isPlaying ? AppIcons.pause : AppIcons.play,
                size: AppSizes.iconMd,
                color: palette.onSurface,
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: ClipRRect(
            borderRadius: AppRadii.pillAll,
            child: SizedBox(
              height: 4,
              child: ColoredBox(
                color: palette.surfaceElevated,
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: progress,
                  child: ColoredBox(color: palette.onSurface),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(
          // Remaining while playing, total while idle: what a voice message shows.
          _format(_position > Duration.zero ? _position : _duration),
          style: text.bodySmall?.copyWith(color: palette.onSurfaceMuted),
        ),
      ],
    );
  }

  static String _format(Duration value) {
    final String seconds = (value.inSeconds % 60).toString().padLeft(2, '0');
    return '${value.inMinutes}:$seconds';
  }
}
