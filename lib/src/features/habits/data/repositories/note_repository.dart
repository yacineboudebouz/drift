import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../../shared/services/database/app_database.dart';
import '../../domain/domain.dart';

const Uuid _uuid = Uuid();

extension NoteRowMapping on NoteRow {
  Note toDomain() => Note(
    id: id,
    habitId: habitId,
    day: day,
    kind: _kindOf(id, kind),
    createdAt: createdAt,
    body: body,
    mediaPath: mediaPath,
    mediaDurationMs: mediaDurationMs,
  );
}

NotesCompanion noteToCompanion(Note note) => NotesCompanion(
  id: Value<String>(note.id),
  habitId: Value<String>(note.habitId),
  day: Value<Day>(note.day),
  kind: Value<String>(note.kind.name),
  body: Value<String?>(note.body),
  mediaPath: Value<String?>(note.mediaPath),
  mediaDurationMs: Value<int?>(note.mediaDurationMs),
  createdAt: Value<DateTime>(note.createdAt),
);

NoteKind _kindOf(String noteId, String raw) {
  for (final NoteKind kind in NoteKind.values) {
    if (kind.name == raw) {
      return kind;
    }
  }
  // Loud rather than silent: guessing "text" for an unreadable row would show an
  // image note as a blank one.
  throw CorruptNoteRow(noteId: noteId, value: raw);
}

/// Thrown when a stored note cannot be understood.
final class CorruptNoteRow implements Exception {
  const CorruptNoteRow({required this.noteId, required this.value});

  final String noteId;
  final String value;

  @override
  String toString() => 'CorruptNoteRow(note: $noteId, kind: "$value")';
}

/// Notes for a habit.
///
/// Small on purpose: notes are written and thrown away, not curated. There is no
/// paging because a habit's notes are bounded by the days it has existed.
final class NoteRepository {
  NoteRepository(this._db);

  final AppDatabase _db;

  /// Text notes for one day, newest first.
  Stream<List<Note>> watchForDay({required String habitId, required Day day}) {
    final $NotesTable table = _db.notes;
    final query = _db.select(table)
      ..where(
        (t) => t.habitId.equals(habitId) & t.day.equals(day.toIso8601()),
      )
      ..orderBy(<OrderingTerm Function($NotesTable)>[
        (t) => OrderingTerm.desc(t.createdAt),
      ]);
    return query.watch().map(_toDomain);
  }

  /// A habit's most recent notes, across all days.
  Stream<List<Note>> watchRecent({required String habitId, int limit = 20}) {
    final $NotesTable table = _db.notes;
    final query = _db.select(table)
      ..where((t) => t.habitId.equals(habitId))
      ..orderBy(<OrderingTerm Function($NotesTable)>[
        (t) => OrderingTerm.desc(t.createdAt),
      ])
      ..limit(limit);
    return query.watch().map(_toDomain);
  }

  /// Adds a text note, returning its id.
  ///
  /// The id is generated here so the caller never has to invent one, and an empty
  /// note is refused rather than stored — a blank row is indistinguishable from a
  /// deleted one but costs a sync in the future.
  Future<String?> addText({
    required String habitId,
    required Day day,
    required String body,
    DateTime? now,
  }) async {
    final String trimmed = body.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    final DateTime stamp = now ?? DateTime.now();
    final String id = _uuid.v4();
    await _db
        .into(_db.notes)
        .insert(
          noteToCompanion(
            Note(
              id: id,
              habitId: habitId,
              day: day,
              kind: NoteKind.text,
              createdAt: stamp,
              body: trimmed,
            ),
          ),
        );
    return id;
  }

  /// Adds a photo note pointing at [relativeMediaPath].
  Future<String?> addPhoto({
    required String habitId,
    required Day day,
    required String relativeMediaPath,
    String? caption,
    DateTime? now,
  }) async {
    final String id = _uuid.v4();
    final DateTime stamp = now ?? DateTime.now();
    await _db
        .into(_db.notes)
        .insert(
          noteToCompanion(
            Note(
              id: id,
              habitId: habitId,
              day: day,
              kind: NoteKind.photo,
              createdAt: stamp,
              body: (caption ?? '').trim().isEmpty ? null : caption!.trim(),
              mediaPath: relativeMediaPath,
            ),
          ),
        );
    return id;
  }

  /// Adds a voice note pointing at [relativeMediaPath].
  Future<String?> addAudio({
    required String habitId,
    required Day day,
    required String relativeMediaPath,
    required int durationMs,
    DateTime? now,
  }) async {
    final String id = _uuid.v4();
    await _db
        .into(_db.notes)
        .insert(
          noteToCompanion(
            Note(
              id: id,
              habitId: habitId,
              day: day,
              kind: NoteKind.audio,
              createdAt: now ?? DateTime.now(),
              mediaPath: relativeMediaPath,
              mediaDurationMs: durationMs,
            ),
          ),
        );
    return id;
  }

  /// The media path of a note, so the file can be deleted with it.
  Future<String?> mediaPathOf(String id) async {
    final $NotesTable table = _db.notes;
    final query = _db.select(table)..where((t) => t.id.equals(id));
    final NoteRow? row = await query.getSingleOrNull();
    return row?.mediaPath;
  }

  Future<void> delete(String id) async {
    final $NotesTable table = _db.notes;
    final query = _db.delete(table)..where((t) => t.id.equals(id));
    await query.go();
  }

  List<Note> _toDomain(List<NoteRow> rows) =>
      rows.map((NoteRow row) => row.toDomain()).toList(growable: false);
}
