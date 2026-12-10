import 'dart:io' show File;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/content/app_dates.dart';
import '../../../../shared/content/app_strings.dart';
import '../../../../shared/design/design.dart';
import '../../../../shared/widgets/app_surface.dart';
import '../../../../shared/widgets/app_text_action.dart';
import '../../data/media_providers.dart';
import '../../data/note_providers.dart';
import '../../domain/domain.dart';
import '../note_controller.dart';
import '../voice_note_controller.dart';

/// Write something about a habit, and read what you wrote.
///
/// Notes are scoped to a habit rather than to a day in the UI: "what have I noticed
/// about this" is the question people actually have, and a note still records the day
/// it belongs to. The field stays open after adding — a thought rarely arrives alone.
class NotesSection extends ConsumerStatefulWidget {
  const NotesSection({
    super.key,
    required this.habitId,
    required this.day,
  });

  final String habitId;

  /// The day a new note is filed under — the day being viewed.
  final Day day;

  @override
  ConsumerState<NotesSection> createState() => _NotesSectionState();
}

class _NotesSectionState extends ConsumerState<NotesSection> {
  late final TextEditingController _field = TextEditingController();
  final FocusNode _focus = FocusNode();

  @override
  void dispose() {
    _field.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final String body = _field.text;
    if (body.trim().isEmpty) {
      return;
    }
    final bool added = await ref
        .read(noteControllerProvider.notifier)
        .addText(habitId: widget.habitId, day: widget.day, body: body);
    if (!mounted || !added) {
      return;
    }
    _field.clear();
    // Stay in the field: the second thought is the common case.
    _focus.requestFocus();
  }

  /// One control, two meanings: start recording, or stop and file it.
  Future<void> _voice(VoiceNotePhase phase) async {
    final VoiceNoteController controller = ref.read(
      voiceNoteControllerProvider.notifier,
    );
    if (phase == VoiceNotePhase.recording) {
      await controller.stopRecordingAndSave(
        habitId: widget.habitId,
        day: widget.day,
      );
      return;
    }
    await controller.startRecording();
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final AsyncValue<List<Note>> notes = ref.watch(
      recentNotesProvider(widget.habitId),
    );
    final bool isBusy = ref.watch(noteControllerProvider).isLoading;
    final bool hasFailed = ref.watch(noteControllerProvider).hasError;
    final VoiceNotePhase phase = ref.watch(voiceNoteControllerProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: TextField(
                controller: _field,
                focusNode: _focus,
                minLines: 1,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                style: text.bodyMedium,
                cursorColor: palette.onSurface,
                onSubmitted: (_) => _add(),
                decoration: InputDecoration(
                  hintText: AppStrings.noteHint,
                  hintStyle: text.bodyMedium?.copyWith(
                    color: palette.onSurfaceMuted,
                  ),
                  filled: true,
                  fillColor: palette.surfaceSunken,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.md,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: AppRadii.mdAll,
                    borderSide: BorderSide(color: palette.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: AppRadii.mdAll,
                    borderSide: BorderSide(color: palette.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: AppRadii.mdAll,
                    borderSide: BorderSide(
                      color: palette.onSurface,
                      width: AppSizes.borderStrong,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            AppTextAction(
              label: AppStrings.noteAdd,
              onPressed: isBusy ? null : _add,
            ),
            AppTextAction(
              label: AppStrings.noteAddPhoto,
              onPressed: isBusy
                  ? null
                  : () => ref
                        .read(noteControllerProvider.notifier)
                        .addPhoto(habitId: widget.habitId, day: widget.day),
            ),
            AppTextAction(
              label: phase == VoiceNotePhase.recording
                  ? AppStrings.noteStop
                  : AppStrings.noteAddVoice,
              tone: phase == VoiceNotePhase.recording
                  ? AppTextActionTone.danger
                  : AppTextActionTone.normal,
              onPressed: () => _voice(phase),
            ),
          ],
        ),
        if (hasFailed) ...<Widget>[
          const SizedBox(height: AppSpacing.sm),
          Text(
            AppStrings.noteFailed,
            style: text.bodySmall?.copyWith(color: palette.danger),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        switch (notes) {
          AsyncData<List<Note>>(value: final List<Note> list) =>
            list.isEmpty
                ? Text(
                    AppStrings.noteEmpty,
                    style: text.bodySmall?.copyWith(
                      color: palette.onSurfaceMuted,
                    ),
                  )
                : Column(
                    children: <Widget>[
                      for (final Note note in list)
                        Padding(
                          padding: const EdgeInsets.only(
                            bottom: AppSpacing.sm,
                          ),
                          child: NoteTile(
                            note: note,
                            isPlaying: phase == VoiceNotePhase.playing,
                            onPlay: note.kind == NoteKind.audio &&
                                    note.mediaPath != null
                                ? () => ref
                                      .read(voiceNoteControllerProvider.notifier)
                                      .play(note.mediaPath!)
                                : null,
                            onDelete: () => ref
                                .read(noteControllerProvider.notifier)
                                .remove(note.id),
                          ),
                        ),
                    ],
                  ),
          AsyncError<List<Note>>() => Text(
            AppStrings.noteFailed,
            style: text.bodySmall?.copyWith(color: palette.danger),
          ),
          _ => const SizedBox(height: AppSizes.tapTarget),
        },
      ],
    );
  }
}

/// A photo note's image, resolved from its stored relative path.
class NotePhoto extends ConsumerWidget {
  const NotePhoto({super.key, required this.relativePath});

  final String relativePath;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder<File>(
      future: ref.read(mediaStoreProvider).resolve(relativePath),
      builder: (BuildContext context, AsyncSnapshot<File> snapshot) {
        final File? file = snapshot.data;
        if (file == null) {
          return const SizedBox(height: 80);
        }
        return ClipRRect(
          borderRadius: AppRadii.mdAll,
          child: Image.file(
            file,
            height: 160,
            fit: BoxFit.cover,
            // Full-size images decoded for a thumbnail is a real cost on a list.
            cacheHeight: 320,
            errorBuilder: (_, _, _) => const SizedBox(height: 80),
          ),
        );
      },
    );
  }
}

/// One note: what was written, and when.
class NoteTile extends StatelessWidget {
  const NoteTile({
    super.key,
    required this.note,
    required this.onDelete,
    this.onPlay,
    this.isPlaying = false,
  });

  final Note note;
  final VoidCallback onDelete;

  /// Set for an audio note; null for everything else.
  final VoidCallback? onPlay;

  final bool isPlaying;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return AppSurface(
      tone: AppSurfaceTone.sunken,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.xs,
        AppSpacing.sm,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (note.kind == NoteKind.photo && note.mediaPath != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: NotePhoto(relativePath: note.mediaPath!),
                  ),
                if (onPlay != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
                    child: AppTextAction(
                      label: isPlaying
                          ? AppStrings.notePlaying
                          : AppStrings.notePlay,
                      onPressed: isPlaying ? null : onPlay,
                    ),
                  ),
                if ((note.body ?? '').isNotEmpty)
                  Text(note.body!, style: text.bodyMedium),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  '${AppDates.ordinal(note.day.day)} '
                  '${AppDates.monthShort(note.day)}',
                  style: text.bodySmall?.copyWith(
                    color: palette.onSurfaceMuted,
                  ),
                ),
              ],
            ),
          ),
          AppTextAction(
            label: AppStrings.noteDelete,
            tone: AppTextActionTone.danger,
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}
