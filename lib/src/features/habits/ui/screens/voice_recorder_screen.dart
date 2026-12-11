import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/content/app_strings.dart';
import '../../../../shared/design/design.dart';
import '../../../../shared/models/day.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_text_action.dart';
import '../../domain/domain.dart';
import '../state/voice_note_controller.dart';

/// Recording a voice note, with the microphone as the subject.
///
/// A number counting up is not feedback about whether the phone is hearing you. The ring
/// scales with input level, so silence and speech look different — which is the one thing
/// a recording screen has to tell you before you walk away from it.
class VoiceRecorderScreen extends ConsumerStatefulWidget {
  const VoiceRecorderScreen({
    super.key,
    required this.habitId,
    required this.day,
    required this.hue,
  });

  final String habitId;
  final Day day;
  final double hue;

  @override
  ConsumerState<VoiceRecorderScreen> createState() =>
      _VoiceRecorderScreenState();
}

class _VoiceRecorderScreenState extends ConsumerState<VoiceRecorderScreen> {
  double _level = 0;
  Duration _elapsed = Duration.zero;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    // Start immediately: arriving at a recording screen and finding an extra tap between you
    // and speaking is a wasted screen.
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
    _tick();
  }

  /// Captured once. Reading `.notifier` inside a callback is fine, but holding the reference
  /// means the timer loop never touches `ref` after an await.
  VoiceNoteController get _controller =>
      ref.read(voiceNoteControllerProvider.notifier);

  void _tick() {
    Future<void>.delayed(const Duration(milliseconds: 250), () {
      if (!mounted) {
        return;
      }
      if (_phase == VoiceNotePhase.recording) {
        setState(() => _elapsed += const Duration(milliseconds: 250));
        _tick();
      }
    });
  }

  /// The watched phase. Watching (not just reading) is what keeps the controller — and its
  /// native recorder — alive for as long as this screen is on screen.
  VoiceNotePhase _phase = VoiceNotePhase.idle;

  Future<void> _start() async {
    final VoiceNoteController controller = _controller;
    // Subscribe before starting, so the first levels are not lost.
    controller.levelStream.listen((double level) {
      if (mounted) {
        setState(() => _level = level);
      }
    });

    final bool started = await controller.startRecording();
    if (!mounted) {
      return;
    }
    if (!started) {
      // Refused, or no microphone. Say so and leave rather than sit on a dead screen.
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.voiceUnavailable)),
      );
      Navigator.of(context).pop();
    }
  }

  Future<void> _finish() async {
    if (_isSaving) {
      return;
    }
    setState(() => _isSaving = true);
    final bool saved = await _controller.stopRecordingAndSave(
      habitId: widget.habitId,
      day: widget.day,
    );
    if (!mounted) {
      return;
    }
    Navigator.of(context).pop(saved);
  }

  Future<void> _discard() async {
    await _controller.cancelRecording();
    if (mounted) {
      Navigator.of(context).pop(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final Color accent = context.habitRampFor(widget.hue).accent;
    // WATCH, not read: this is what keeps the provider — and the recorder — alive.
    _phase = ref.watch(voiceNoteControllerProvider);

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                0,
              ),
              child: Row(
                children: <Widget>[
                  AppTextAction(
                    label: AppStrings.cancel,
                    onPressed: _isSaving ? null : _discard,
                  ),
                  const Spacer(),
                  Text(
                    _format(_elapsed),
                    style: text.bodyLarge,
                  ),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: MicMeter(level: _level, accent: accent),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.sm,
                AppSpacing.xl,
                AppSpacing.xxl,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    AppStrings.voiceRecording,
                    style: text.bodyMedium?.copyWith(
                      color: palette.onSurfaceMuted,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppButton(
                    label: AppStrings.voiceDone,
                    isBusy: _isSaving,
                    onPressed: _finish,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _format(Duration value) {
    final String seconds = (value.inSeconds % 60).toString().padLeft(2, '0');
    return '${value.inMinutes}:$seconds';
  }
}

/// The microphone, breathing with the input.
///
/// Three concentric rings whose radius follows the level, a short way behind it so the
/// motion reads as a response rather than a jitter. `TweenAnimationBuilder` per ring with
/// staggered durations is enough — a custom painter here would be more code for less
/// control.
class MicMeter extends StatelessWidget {
  const MicMeter({super.key, required this.level, required this.accent});

  final double level;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final double clamped = level.clamp(0.0, 1.0);
    // Perceptual curve: linear dB makes speech look barely louder than silence.
    final double eased = math.sqrt(clamped);

    return SizedBox(
      width: 260,
      height: 260,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          for (int ring = 3; ring >= 1; ring--)
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: eased),
              duration: Duration(milliseconds: 140 * ring),
              curve: AppCurves.enter,
              builder: (BuildContext context, double value, _) {
                final double size = 96 + value * (30.0 * ring);
                return Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accent.withValues(alpha: 0.10 + 0.06 * value),
                  ),
                );
              },
            ),
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accent,
            ),
            child: Icon(
              AppIcons.noteVoice,
              size: 40,
              color: palette.background,
            ),
          ),
        ],
      ),
    );
  }
}
