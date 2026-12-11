import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../shared/models/day.dart';
import '../../data/providers/media_providers.dart';
import '../../data/services/media_store.dart';
import '../../data/providers/note_providers.dart';
import '../../data/repositories/note_repository.dart';

part 'note_controller.g.dart';

/// Writes and removes notes.
///
/// One controller for both, because they are the same operation class — write
/// something, or take it back. It owns no values: the text lives in the field's
/// controller, and the list lives in the stream.
@riverpod
class NoteController extends _$NoteController {
  @override
  FutureOr<void> build() => null;

  /// Adds a text note. Returns false when there was nothing to add or the write
  /// failed, so the field can keep the user's text instead of clearing it.
  Future<bool> addText({
    required String habitId,
    required Day day,
    required String body,
  }) async {
    if (state.isLoading) {
      return false;
    }
    if (body.trim().isEmpty) {
      return false;
    }

    final NoteRepository repository = ref.read(noteRepositoryProvider);
    state = const AsyncValue<void>.loading();
    try {
      final String? id = await repository.addText(
        habitId: habitId,
        day: day,
        body: body,
      );
      if (!ref.mounted) {
        return id != null;
      }
      state = const AsyncValue<void>.data(null);
      return id != null;
    } on Object catch (error, stackTrace) {
      if (!ref.mounted) {
        return false;
      }
      state = AsyncValue<void>.error(error, stackTrace);
      return false;
    }
  }

  /// Picks a photo, copies it into the app, and files a note for it.
  Future<bool> addPhoto({
    required String habitId,
    required Day day,
  }) async {
    if (state.isLoading) {
      return false;
    }
    state = const AsyncValue<void>.loading();
    try {
      final MediaStore media = ref.read(mediaStoreProvider);
      final String? path = await media.pickPhoto();
      if (path == null) {
        // Cancelled: not a failure, and the field should not report one.
        if (ref.mounted) {
          state = const AsyncValue<void>.data(null);
        }
        return false;
      }
      await ref
          .read(noteRepositoryProvider)
          .addPhoto(habitId: habitId, day: day, relativeMediaPath: path);
      if (!ref.mounted) {
        return true;
      }
      state = const AsyncValue<void>.data(null);
      return true;
    } on Object catch (error, stackTrace) {
      if (!ref.mounted) {
        return false;
      }
      state = AsyncValue<void>.error(error, stackTrace);
      return false;
    }
  }

  Future<void> remove(String noteId) async {
    if (state.isLoading) {
      return;
    }
    state = const AsyncValue<void>.loading();
    try {
      final NoteRepository repository = ref.read(noteRepositoryProvider);
      // Read the media path before deleting the row: after the delete the path is
      // gone and the file would leak for the life of the install.
      final String? mediaPath = await repository.mediaPathOf(noteId);
      await repository.delete(noteId);
      if (mediaPath != null) {
        await ref.read(mediaStoreProvider).delete(mediaPath);
      }
      if (!ref.mounted) {
        return;
      }
      state = const AsyncValue<void>.data(null);
    } on Object catch (error, stackTrace) {
      if (!ref.mounted) {
        return;
      }
      state = AsyncValue<void>.error(error, stackTrace);
    }
  }
}
