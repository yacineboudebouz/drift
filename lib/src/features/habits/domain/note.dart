import '../../../shared/models/day.dart';

/// What a note holds.
///
/// A string discriminator in the database rather than an int, so a future kind can be
/// added without reinterpreting existing rows.
enum NoteKind { text, photo, audio }

/// Something the user wrote, photographed or said about a habit, on a day.
///
/// Notes belong to a habit *and* a day, because "how did this go" is a different
/// question from "how is this going". That pairing is what lets a note appear both in
/// a day's context and in the habit's history.
final class Note {
  const Note({
    required this.id,
    required this.habitId,
    required this.day,
    required this.kind,
    required this.createdAt,
    this.body,
    this.mediaPath,
    this.mediaDurationMs,
  });

  final String id;
  final String habitId;
  final Day day;
  final NoteKind kind;
  final DateTime createdAt;

  /// The text of a text note, or a caption for media.
  final String? body;

  /// Relative path inside the app's documents directory — never absolute, which
  /// breaks on reinstall.
  final String? mediaPath;

  final int? mediaDurationMs;

  bool get isText => kind == NoteKind.text;

  /// Whether there is anything worth keeping. The editor refuses to save an empty
  /// note rather than storing a blank row.
  bool get isEmpty => (body ?? '').trim().isEmpty && mediaPath == null;
}
