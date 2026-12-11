import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../domain/domain.dart';
import '../../../../providers/database_provider.dart';
import '../repositories/note_repository.dart';

part 'note_providers.g.dart';

/// Access to notes.
@riverpod
NoteRepository noteRepository(Ref ref) =>
    NoteRepository(ref.watch(appDatabaseProvider));

/// A habit's recent notes, newest first.
@riverpod
Stream<List<Note>> recentNotes(Ref ref, String habitId) =>
    ref.watch(noteRepositoryProvider).watchRecent(habitId: habitId);

/// Text notes for one specific day.
@riverpod
Stream<List<Note>> notesForDay(Ref ref, ({String habitId, Day day}) key) =>
    ref.watch(noteRepositoryProvider).watchForDay(
      habitId: key.habitId,
      day: key.day,
    );
