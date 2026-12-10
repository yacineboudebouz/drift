import 'package:drift_app/src/features/habits/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

import 'habit_fixture.dart';

void main() {
  const Day november = Day(2026, 11, 15);

  group('shape', () {
    test('one row per habit, one cell per day of that month', () {
      final ShareCardData card = ShareCardRules.build(
        habits: <Habit>[aHabit(id: 'a'), aHabit(id: 'b')],
        logsByHabit: const <String, Map<Day, DayLog>>{},
        month: november,
      );
      expect(card.rows, hasLength(2));
      // November has 30 days.
      expect(card.daysInMonth, 30);
      expect(card.rows.first.intensities, hasLength(30));
    });

    test('February honours the leap year', () {
      expect(
        ShareCardRules.build(
          habits: <Habit>[aHabit()],
          logsByHabit: const <String, Map<Day, DayLog>>{},
          month: const Day(2024, 2, 10),
        ).daysInMonth,
        29,
      );
    });

    test('rows are capped so the card stays readable', () {
      final ShareCardData card = ShareCardRules.build(
        habits: List<Habit>.generate(
          12,
          (int index) => aHabit(id: 'h$index', title: 'Habit $index'),
        ),
        logsByHabit: const <String, Map<Day, DayLog>>{},
        month: november,
      );
      expect(card.rows, hasLength(ShareCardRules.maximumRows));
    });
  });

  group('intensity', () {
    test('a ticked day is full, an unticked day is empty', () {
      final ShareCardData card = ShareCardRules.build(
        habits: <Habit>[aHabit()],
        logsByHabit: <String, Map<Day, DayLog>>{
          'h1': logsOf(<Day, DayLog>{const Day(2026, 11, 3): ticked}),
        },
        month: november,
      );
      expect(card.rows.single.intensities[2], 1);
      expect(card.rows.single.intensities[3], 0);
    });

    test('a counted day is proportional to its goal', () {
      final ShareCardData card = ShareCardRules.build(
        habits: <Habit>[
          aHabit(tracking: TrackingType.count, countGoal: 10),
        ],
        logsByHabit: <String, Map<Day, DayLog>>{
          'h1': logsOf(<Day, DayLog>{const Day(2026, 11, 5): const DayLog(count: 5)}),
        },
        month: november,
      );
      expect(card.rows.single.intensities[4], 0.5);
    });

    test('a quit habit is full except on its slips', () {
      final ShareCardData card = ShareCardRules.build(
        habits: <Habit>[aHabit(type: HabitType.quit)],
        logsByHabit: <String, Map<Day, DayLog>>{
          'h1': logsOf(<Day, DayLog>{const Day(2026, 11, 7): slipped}),
        },
        month: november,
      );
      expect(card.rows.single.intensities[6], 0);
      expect(card.rows.single.intensities[7], 1);
    });

    test('cell indices line up with the day of the month', () {
      // The 1st is index 0, so a log on the 30th must be the last cell.
      final ShareCardData card = ShareCardRules.build(
        habits: <Habit>[aHabit()],
        logsByHabit: <String, Map<Day, DayLog>>{
          'h1': logsOf(<Day, DayLog>{const Day(2026, 11, 30): ticked}),
        },
        month: november,
      );
      expect(card.rows.single.intensities.last, 1);
      expect(card.rows.single.intensities.first, 0);
    });
  });

  group('activity', () {
    test('an empty month has none', () {
      expect(
        ShareCardRules.build(
          habits: <Habit>[aHabit()],
          logsByHabit: const <String, Map<Day, DayLog>>{},
          month: november,
        ).hasActivity,
        isFalse,
      );
    });

    test('one recorded day is enough', () {
      expect(
        ShareCardRules.build(
          habits: <Habit>[aHabit()],
          logsByHabit: <String, Map<Day, DayLog>>{
            'h1': logsOf(<Day, DayLog>{const Day(2026, 11, 3): ticked}),
          },
          month: november,
        ).hasActivity,
        isTrue,
      );
    });

    test('no habits at all is empty, not a crash', () {
      final ShareCardData card = ShareCardRules.build(
        habits: const <Habit>[],
        logsByHabit: const <String, Map<Day, DayLog>>{},
        month: november,
      );
      expect(card.isEmpty, isTrue);
      expect(card.hasActivity, isFalse);
    });
  });

  group('weekday header', () {
    test('starts on the configured week start and covers seven days', () {
      final List<int> mondayFirst = ShareCardRules.weekdayHeader(november);
      expect(mondayFirst.first, DateTime.monday);
      expect(mondayFirst, hasLength(7));
      expect(mondayFirst.toSet(), hasLength(7));

      final List<int> sundayFirst = ShareCardRules.weekdayHeader(
        november,
        weekStartDay: DateTime.sunday,
      );
      expect(sundayFirst.first, DateTime.sunday);
    });
  });
}
