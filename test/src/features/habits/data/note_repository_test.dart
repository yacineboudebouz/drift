import 'package:drift/native.dart';
import 'package:drift_app/src/features/habits/data/repositories/habit_repository.dart';
import 'package:drift_app/src/features/habits/data/repositories/note_repository.dart';
import 'package:drift_app/src/features/habits/domain/domain.dart';
import 'package:drift_app/src/shared/services/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

/// Notes against a real in-memory database.
void main() {
  late AppDatabase db;
  late NoteRepository notes;
  late HabitRepository habits;

  const Day today = Day(2026, 12, 10);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    notes = NoteRepository(db);
    habits = HabitRepository(db);
    // Foreign keys are on, so the habit has to exist before a note can point at it.
    await habits.create(
      Habit(
        id: 'h1',
        title: 'Read',
        type: HabitType.build,
        tracking: TrackingType.tick,
        schedule: const EverydaySchedule(),
        hue: 224,
        startDay: const Day(2026, 12, 1),
      ),
    );
  });

  tearDown(() => db.close());

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 30));

  group('addText', () {
    test('stores a trimmed note and returns its id', () async {
      final String? id = await notes.addText(
        habitId: 'h1',
        day: today,
        body: '  20 pages, slowly  ',
      );
      expect(id, isNotNull);

      final List<Note> stored = await notes.watchRecent(habitId: 'h1').first;
      expect(stored.single.body, '20 pages, slowly');
      expect(stored.single.kind, NoteKind.text);
      expect(stored.single.day, today);
    });

    test('refuses an empty or whitespace-only note', () async {
      expect(
        await notes.addText(habitId: 'h1', day: today, body: '   '),
        isNull,
      );
      expect(await notes.watchRecent(habitId: 'h1').first, isEmpty);
    });
  });

  group('reading', () {
    test('recent notes are newest first', () async {
      await notes.addText(
        habitId: 'h1',
        day: today,
        body: 'first',
        now: DateTime(2026, 12, 10, 8),
      );
      await notes.addText(
        habitId: 'h1',
        day: today,
        body: 'second',
        now: DateTime(2026, 12, 10, 9),
      );

      final List<Note> stored = await notes.watchRecent(habitId: 'h1').first;
      expect(stored.map((Note n) => n.body), <String>['second', 'first']);
    });

    test('a day filter sees only that day', () async {
      await notes.addText(habitId: 'h1', day: today, body: 'today');
      await notes.addText(
        habitId: 'h1',
        day: const Day(2026, 12, 9),
        body: 'yesterday',
      );

      final List<Note> forToday = await notes
          .watchForDay(habitId: 'h1', day: today)
          .first;
      expect(forToday.single.body, 'today');
    });

    test('the stream re-emits when a note is added', () async {
      final List<List<Note>> emitted = <List<Note>>[];
      final subscription = notes.watchRecent(habitId: 'h1').listen(emitted.add);
      addTearDown(subscription.cancel);

      await settle();
      expect(emitted.last, isEmpty);

      await notes.addText(habitId: 'h1', day: today, body: 'hello');
      await settle();

      expect(emitted.last.single.body, 'hello');
    });

    test('notes are scoped to their habit', () async {
      await habits.create(
        Habit(
          id: 'h2',
          title: 'Walk',
          type: HabitType.build,
          tracking: TrackingType.tick,
          schedule: const EverydaySchedule(),
          hue: 142,
          startDay: const Day(2026, 12, 1),
        ),
      );
      await notes.addText(habitId: 'h1', day: today, body: 'for one');
      await notes.addText(habitId: 'h2', day: today, body: 'for two');

      expect(
        (await notes.watchRecent(habitId: 'h1').first).single.body,
        'for one',
      );
      expect(
        (await notes.watchRecent(habitId: 'h2').first).single.body,
        'for two',
      );
    });
  });

  group('photo notes', () {
    test('stores a photo note with its media path', () async {
      final String? id = await notes.addPhoto(
        habitId: 'h1',
        day: today,
        relativeMediaPath: 'media/abc.jpg',
      );
      expect(id, isNotNull);

      final Note stored = (await notes.watchRecent(habitId: 'h1').first).single;
      expect(stored.kind, NoteKind.photo);
      expect(stored.mediaPath, 'media/abc.jpg');
      expect(stored.isText, isFalse);
    });

    test('a caption is optional and trimmed', () async {
      await notes.addPhoto(
        habitId: 'h1',
        day: today,
        relativeMediaPath: 'media/a.jpg',
        caption: '   ',
        // Explicit timestamps: two notes written in the same millisecond would
        // otherwise tie, and "newest first" would be arbitrary.
        now: DateTime(2026, 12, 10, 8),
      );
      expect(
        (await notes.watchRecent(habitId: 'h1').first).single.body,
        isNull,
      );

      await notes.addPhoto(
        habitId: 'h1',
        day: today,
        relativeMediaPath: 'media/b.jpg',
        caption: '  sun out  ',
        now: DateTime(2026, 12, 10, 9),
      );
      final List<Note> all = await notes.watchRecent(habitId: 'h1').first;
      expect(all.first.body, 'sun out');
    });

    test('the media path can be found before deleting the note', () async {
      final String id = (await notes.addPhoto(
        habitId: 'h1',
        day: today,
        relativeMediaPath: 'media/gone.jpg',
      ))!;
      expect(await notes.mediaPathOf(id), 'media/gone.jpg');
    });

    test('a text note has no media path', () async {
      final String id = (await notes.addText(
        habitId: 'h1',
        day: today,
        body: 'words',
      ))!;
      expect(await notes.mediaPathOf(id), isNull);
    });
  });

  group('audio notes', () {
    test('stores a voice note with its duration', () async {
      final String? id = await notes.addAudio(
        habitId: 'h1',
        day: today,
        relativeMediaPath: 'media/voice.m4a',
        durationMs: 4200,
      );
      expect(id, isNotNull);

      final Note stored = (await notes.watchRecent(habitId: 'h1').first).single;
      expect(stored.kind, NoteKind.audio);
      expect(stored.mediaPath, 'media/voice.m4a');
      expect(stored.mediaDurationMs, 4200);
    });

    test('a voice note has no body', () async {
      await notes.addAudio(
        habitId: 'h1',
        day: today,
        relativeMediaPath: 'media/voice.m4a',
        durationMs: 1000,
      );
      expect(
        (await notes.watchRecent(habitId: 'h1').first).single.body,
        isNull,
      );
    });
  });

  group('delete', () {
    test('removes the note and the stream notices', () async {
      final String id = (await notes.addText(
        habitId: 'h1',
        day: today,
        body: 'gone soon',
      ))!;

      final List<List<Note>> emitted = <List<Note>>[];
      final subscription = notes.watchRecent(habitId: 'h1').listen(emitted.add);
      addTearDown(subscription.cancel);

      await settle();
      expect(emitted.last, hasLength(1));

      await notes.delete(id);
      await settle();
      expect(emitted.last, isEmpty);
    });
  });

  group('deleting the habit', () {
    test('takes its notes with it', () async {
      await notes.addText(habitId: 'h1', day: today, body: 'attached');
      await habits.delete('h1');

      final $NotesTable table = db.notes;
      expect(await db.select(table).get(), isEmpty);
    });
  });
}
