import 'package:drift_app/src/features/habits/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

import './habit_fixture.dart';

void main() {
  const Day today = Day(2026, 12, 10);

  List<Milestone> build({
    required Habit habit,
    required Map<Day, DayLog> history,
  }) => MilestoneRules.build(habit: habit, history: history, today: today);

  List<int> thresholds(List<Milestone> found) => found
      .where((Milestone m) => m.kind == MilestoneKind.streakThreshold)
      .map((Milestone m) => m.threshold ?? -1)
      .toList();

  group('started', () {
    test('is always the first thing that happened', () {
      final List<Milestone> found = build(
        habit: aHabit(startDay: const Day(2026, 12, 1)),
        history: const <Day, DayLog>{},
      );
      final Milestone first = found.last;
      expect(first.kind, MilestoneKind.started);
      expect(first.day, const Day(2026, 12, 1));
    });

    test('nothing is reported before the habit existed', () {
      expect(
        build(
          habit: aHabit(startDay: const Day(2026, 12, 25)),
          history: const <Day, DayLog>{},
        ),
        isEmpty,
      );
    });
  });

  group('streak thresholds', () {
    test('fires each badge as the run reaches it', () {
      final List<Milestone> found = build(
        habit: aHabit(startDay: const Day(2026, 12, 1)),
        history: everyDay(const Day(2026, 12, 1), const Day(2026, 12, 7), ticked),
      );
      expect(thresholds(found), <int>[7, 3, 1]);

      // The 7-day badge lands on the 7th, the 3-day on the 3rd, the 1-day on the 1st.
      final Milestone seven = found.firstWhere(
        (Milestone m) => m.threshold == 7,
      );
      expect(seven.day, const Day(2026, 12, 7));
    });

    test('a badge is earned once per habit, even after a break', () {
      // 7 days done, a gap, then 7 more.
      final Map<Day, DayLog> history = <Day, DayLog>{
        ...everyDay(const Day(2026, 12, 1), const Day(2026, 12, 7), ticked),
        ...everyDay(const Day(2026, 12, 9), const Day(2026, 12, 10), ticked),
      };
      final List<Milestone> found = build(
        habit: aHabit(startDay: const Day(2026, 12, 1)),
        history: history,
      );
      // 1, 3 and 7 were already earned; the second run of 2 earns nothing new.
      expect(thresholds(found), <int>[7, 3, 1]);
      expect(thresholds(found).toSet().length, thresholds(found).length);
    });
  });

  group('comeback', () {
    test('fires after a real gap', () {
      final List<Milestone> found = build(
        habit: aHabit(startDay: const Day(2026, 12, 1)),
        history: logsOf(<Day, DayLog>{
          const Day(2026, 12, 1): ticked,
          const Day(2026, 12, 6): ticked,
        }),
      );
      final Milestone comeback = found.firstWhere(
        (Milestone m) => m.kind == MilestoneKind.comeback,
      );
      expect(comeback.day, const Day(2026, 12, 6));
      // The 2nd, 3rd, 4th and 5th were missed.
      expect(comeback.value, 4);
    });

    test('a short gap is not a comeback', () {
      final List<Milestone> found = build(
        habit: aHabit(startDay: const Day(2026, 12, 1)),
        history: logsOf(<Day, DayLog>{
          const Day(2026, 12, 1): ticked,
          const Day(2026, 12, 3): ticked,
        }),
      );
      expect(
        found.where((Milestone m) => m.kind == MilestoneKind.comeback),
        isEmpty,
      );
    });

    test('the very first success is not a comeback', () {
      // Nothing to come back from: the habit started on the 1st and the first
      // completion was on the 6th.
      final List<Milestone> found = build(
        habit: aHabit(startDay: const Day(2026, 12, 1)),
        history: logsOf(<Day, DayLog>{const Day(2026, 12, 6): ticked}),
      );
      expect(
        found.where((Milestone m) => m.kind == MilestoneKind.comeback),
        isEmpty,
      );
    });
  });

  group('quit habits', () {
    test('a slip is a milestone', () {
      final List<Milestone> found = build(
        habit: aHabit(type: HabitType.quit, startDay: const Day(2026, 12, 1)),
        history: logsOf(<Day, DayLog>{const Day(2026, 12, 5): slipped}),
      );
      final Milestone slip = found.firstWhere(
        (Milestone m) => m.kind == MilestoneKind.slip,
      );
      expect(slip.day, const Day(2026, 12, 5));
    });
  });

  group('perfect months', () {
    test('a finished month with nothing missed is recognised', () {
      final List<Milestone> found = build(
        habit: aHabit(startDay: const Day(2026, 11, 1)),
        history: everyDay(
          const Day(2026, 11, 1),
          const Day(2026, 11, 30),
          ticked,
        ),
      );
      final Milestone perfect = found.firstWhere(
        (Milestone m) => m.kind == MilestoneKind.perfectMonth,
      );
      expect(perfect.day, const Day(2026, 11, 30));
      expect(perfect.value, 30);
    });

    test('the current month is never called perfect', () {
      // Every day of December so far is done — but December is not over.
      final List<Milestone> found = build(
        habit: aHabit(startDay: const Day(2026, 12, 1)),
        history: everyDay(
          const Day(2026, 12, 1),
          const Day(2026, 12, 10),
          ticked,
        ),
      );
      expect(
        found.where((Milestone m) => m.kind == MilestoneKind.perfectMonth),
        isEmpty,
      );
    });

    test('one missed day spoils the month', () {
      final Map<Day, DayLog> history = everyDay(
        const Day(2026, 11, 1),
        const Day(2026, 11, 30),
        ticked,
      )..remove(const Day(2026, 11, 15));
      final List<Milestone> found = build(
        habit: aHabit(startDay: const Day(2026, 11, 1)),
        history: history,
      );
      expect(
        found.where((Milestone m) => m.kind == MilestoneKind.perfectMonth),
        isEmpty,
      );
    });
  });

  group('notes', () {
    Note aNote({required NoteKind kind, required Day day}) => Note(
      id: 'n-${kind.name}-$day',
      habitId: 'h1',
      day: day,
      kind: kind,
      createdAt: DateTime(2026, 12, 10),
      body: kind == NoteKind.text ? 'words' : null,
      mediaPath: kind == NoteKind.text ? null : 'media/file',
    );

    test('each kind of note becomes its own milestone', () {
      final List<Milestone> found = MilestoneRules.build(
        habit: aHabit(startDay: const Day(2026, 12, 1)),
        history: const <Day, DayLog>{},
        today: today,
        notes: <Note>[
          aNote(kind: NoteKind.text, day: const Day(2026, 12, 4)),
          aNote(kind: NoteKind.photo, day: const Day(2026, 12, 5)),
          aNote(kind: NoteKind.audio, day: const Day(2026, 12, 6)),
        ],
      );
      expect(
        found.where((Milestone m) => m.kind == MilestoneKind.noteText),
        hasLength(1),
      );
      expect(
        found.where((Milestone m) => m.kind == MilestoneKind.notePhoto),
        hasLength(1),
      );
      expect(
        found.where((Milestone m) => m.kind == MilestoneKind.noteVoice),
        hasLength(1),
      );
    });

    test('a note is filed on the day it belongs to', () {
      final List<Milestone> found = MilestoneRules.build(
        habit: aHabit(startDay: const Day(2026, 12, 1)),
        history: const <Day, DayLog>{},
        today: today,
        notes: <Note>[aNote(kind: NoteKind.text, day: const Day(2026, 12, 4))],
      );
      final Milestone note = found.firstWhere(
        (Milestone m) => m.kind == MilestoneKind.noteText,
      );
      expect(note.day, const Day(2026, 12, 4));
    });

    test('no notes means no note milestones', () {
      final List<Milestone> found = build(
        habit: aHabit(startDay: const Day(2026, 12, 1)),
        history: const <Day, DayLog>{},
      );
      expect(
        found.where(
          (Milestone m) =>
              m.kind == MilestoneKind.noteText ||
              m.kind == MilestoneKind.notePhoto ||
              m.kind == MilestoneKind.noteVoice,
        ),
        isEmpty,
      );
    });
  });

  group('ordering and limits', () {
    test('newest first', () {
      final List<Milestone> found = build(
        habit: aHabit(startDay: const Day(2026, 12, 1)),
        history: everyDay(
          const Day(2026, 12, 1),
          const Day(2026, 12, 10),
          ticked,
        ),
      );
      for (int i = 1; i < found.length; i++) {
        expect(found[i].day.isAfter(found[i - 1].day), isFalse);
      }
    });

    test('respects the cap', () {
      final List<Milestone> found = MilestoneRules.build(
        habit: aHabit(startDay: const Day(2026, 11, 1)),
        history: everyDay(
          const Day(2026, 11, 1),
          const Day(2026, 12, 10),
          ticked,
        ),
        today: today,
        limit: 3,
      );
      expect(found, hasLength(3));
    });

    test('an empty history yields only the start', () {
      final List<Milestone> found = build(
        habit: aHabit(startDay: const Day(2026, 12, 1)),
        history: const <Day, DayLog>{},
      );
      expect(found, hasLength(1));
      expect(found.single.kind, MilestoneKind.started);
    });
  });
}
