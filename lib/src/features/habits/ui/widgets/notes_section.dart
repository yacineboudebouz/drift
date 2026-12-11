import 'dart:io' show File;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/content/app_dates.dart';
import '../../../../shared/content/app_strings.dart';
import '../../../../shared/design/design.dart';
import '../../../../shared/widgets/app_surface.dart';
import '../../../../shared/widgets/app_text_action.dart';
import '../../data/providers/media_providers.dart';
import '../../data/providers/note_providers.dart';
import '../../domain/domain.dart';
import '../screens/note_composer_screen.dart';
import '../state/note_controller.dart';
import './voice_note_player.dart';

/// Write something about a habit, and read what you wrote.
///
/// Notes are scoped to a habit rather than to a day in the UI: "what have I noticed
/// about this" is the question people actually have, and a note still records the day
/// it belongs to. The field stays open after adding — a thought rarely arrives alone.
class NotesSection extends ConsumerStatefulWidget {
  const NotesSection({
    super.key,
    required this.habitId,
    required this.habitTitle,
    required this.day,
    required this.hue,
  });

  final String habitId;
  final String habitTitle;
  final double hue;

  /// The day a new note is filed under — the day being viewed.
  final Day day;

  @override
  ConsumerState<NotesSection> createState() => _NotesSectionState();
}

class _NotesSectionState extends ConsumerState<NotesSection> {
  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final AsyncValue<List<Note>> notes = ref.watch(
      recentNotesProvider(widget.habitId),
    );
    final bool hasFailed = ref.watch(noteControllerProvider).hasError;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Text(
              AppStrings.notes,
              style: text.labelLarge?.copyWith(
                color: palette.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            // Composing is its own screen: a form field wedged under the
            // action row gave a paragraph of thought four lines of room.
            Semantics(
              button: true,
              label: AppStrings.newNote,
              excludeSemantics: true,
              child: GestureDetector(
                onTap: () => _compose(context),
                behavior: HitTestBehavior.opaque,
                child: Container(
                  height: 36,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: context.habitRampFor(widget.hue).weakest,
                    borderRadius: AppRadii.pillAll,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        AppIcons.noteEdit,
                        size: 15,
                        color: palette.onSurface,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        AppStrings.newNote,
                        style: text.labelLarge?.copyWith(
                          color: palette.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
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
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: AppRadii.lgAll,
            border: Border.all(color: palette.border, width: AppSizes.hairline),
          ),
          child: switch (notes) {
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
        ),
      ],
    );
  }

  /// Writing happens on its own screen; this list only shows what was written.
  Future<void> _compose(BuildContext context) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => NoteComposerScreen(
          habitId: widget.habitId,
          habitTitle: widget.habitTitle,
          day: widget.day,
          hue: widget.hue,
        ),
      ),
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
  const NoteTile({super.key, required this.note, required this.onDelete});

  final Note note;
  final VoidCallback onDelete;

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
                if (note.kind == NoteKind.audio && note.mediaPath != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: VoiceNotePlayer(relativePath: note.mediaPath!),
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
