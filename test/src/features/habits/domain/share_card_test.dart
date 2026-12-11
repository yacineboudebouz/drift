import 'package:drift_app/src/features/habits/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

import './habit_fixture.dart';

void main() {
  const Day november = Day(2026, 11, 15);

  group('shape', () {
    test('one row per habit, one cell per day of that month', () {
      final ShareCardData card = ShareCardRules.build(
        habits: <Habit>[
          aHabit(id: 'a'),
          aHabit(id: 'b'),
        ],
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
        habits: <Habit>[aHabit(tracking: TrackingType.count, countGoal: 10)],
        logsByHabit: <String, Map<Day, DayLog>>{
          'h1': logsOf(<Day, DayLog>{
            const Day(2026, 11, 5): const DayLog(count: 5),
          }),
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

  group('year cards', () {
    ShareCardData year({
      required Map<String, Map<Day, DayLog>> logs,
      Habit? habit,
      List<Habit>? habits,
    }) => ShareCardRules.build(
      habits:
          habits ?? <Habit>[habit ?? aHabit(startDay: const Day(2026, 1, 1))],
      logsByHabit: logs,
      month: november,
      period: ShareCardPeriod.year,
    );

    test('is one grid per habit, covering a year ending today', () {
      final ShareCardData card = ShareCardRules.build(
        habits: <Habit>[aHabit(startDay: const Day(2026, 1, 1))],
        logsByHabit: const <String, Map<Day, DayLog>>{},
        month: november,
        period: ShareCardPeriod.year,
        today: const Day(2026, 12, 11),
      );
      expect(card.isYear, isTrue);
      expect(card.rows, hasLength(1));
      expect(card.rows.single.intensities, hasLength(365));
      // Today is the last day; the window starts 364 days before it.
      expect(card.windowEnd, const Day(2026, 12, 11));
      expect(card.windowStart, const Day(2025, 12, 12));
      expect(card.windowDays, 365);
    });

    test('no cell exists for a day that has not happened', () {
      // The reported bug: a quit habit filled the rest of the month before it arrived.
      final ShareCardData card = ShareCardRules.build(
        habits: <Habit>[
          aHabit(type: HabitType.quit, startDay: const Day(2026, 1, 1)),
        ],
        logsByHabit: const <String, Map<Day, DayLog>>{},
        month: november,
        period: ShareCardPeriod.year,
        today: const Day(2026, 12, 11),
      );
      expect(card.windowEnd, const Day(2026, 12, 11));
      // 365 entries, and the last one is today — nothing beyond it exists to be filled.
      expect(card.rows.single.intensities, hasLength(365));
      expect(card.rows.single.intensities.last, 1);
    });

    test('the window is always 365 days', () {
      final ShareCardData card = ShareCardRules.build(
        habits: <Habit>[aHabit(startDay: const Day(2024, 1, 1))],
        logsByHabit: const <String, Map<Day, DayLog>>{},
        month: const Day(2024, 6, 1),
        period: ShareCardPeriod.year,
        today: const Day(2024, 3, 1),
      );
      expect(card.rows.single.intensities, hasLength(365));
      expect(card.windowEnd, const Day(2024, 3, 1));
    });

    test('a day is full when every habit due that day was done', () {
      final ShareCardData card = ShareCardRules.build(
        habits: <Habit>[aHabit(startDay: const Day(2026, 1, 1))],
        logsByHabit: <String, Map<Day, DayLog>>{
          'h1': everyDay(const Day(2026, 3, 1), const Day(2026, 3, 31), ticked),
        },
        month: november,
        period: ShareCardPeriod.year,
        today: const Day(2026, 12, 11),
      );
      // The window starts 12 December 2025, so 15 March 2026 is index 93.
      final int index = const Day(2026, 3, 15).daysSince(card.windowStart);
      expect(card.rows.single.intensities[index], 1);
      // The window opens before the habit existed, so the first cell is blank, not a miss.
      expect(card.rows.single.intensities.first, ShareCardRow.notStarted);
    });

    test('days before a habit existed contribute nothing', () {
      final ShareCardData card = year(
        logs: <String, Map<Day, DayLog>>{},
        habit: aHabit(startDay: const Day(2026, 12, 1)),
      );
      // Blank, not a miss: the habit did not exist in January.
      expect(card.rows.single.intensities.first, ShareCardRow.notStarted);
    });

    test('a year of habits is capped like a month', () {
      final ShareCardData card = ShareCardRules.build(
        habits: List<Habit>.generate(
          12,
          (int index) => aHabit(id: 'h$index', title: 'Habit $index'),
        ),
        logsByHabit: const <String, Map<Day, DayLog>>{},
        month: november,
        period: ShareCardPeriod.year,
      );
      expect(card.rows, hasLength(ShareCardRules.maximumRows));
    });

    test('each row carries the glyph and streak the year card prints', () {
      final ShareCardData card = ShareCardRules.build(
        habits: <Habit>[aHabit(startDay: const Day(2026, 11, 30))],
        logsByHabit: <String, Map<Day, DayLog>>{
          'h1': everyDay(
            const Day(2026, 11, 30),
            const Day(2026, 12, 10),
            ticked,
          ),
        },
        month: november,
        period: ShareCardPeriod.year,
        today: const Day(2026, 12, 10),
      );
      expect(card.rows.single.streak, 11);
      expect(card.rows.single.iconIndex, 0);
    });
  });

  group('days before the habit existed', () {
    test('a quit habit started last week does not paint the whole year', () {
      // A quit habit's every day is clean by default, so without a start-day check the year
      // card filled in completely.
      final ShareCardData card = ShareCardRules.build(
        habits: <Habit>[
          aHabit(type: HabitType.quit, startDay: const Day(2026, 12, 5)),
        ],
        logsByHabit: const <String, Map<Day, DayLog>>{},
        month: november,
        period: ShareCardPeriod.year,
        today: const Day(2026, 12, 10),
      );
      final List<double> cells = card.rows.single.intensities;
      expect(cells.first, ShareCardRow.notStarted);
      expect(cells[100], ShareCardRow.notStarted);
      // From the habit's start day onward it is clean, and today is the last cell.
      final int started = const Day(2026, 12, 5).daysSince(card.windowStart);
      expect(cells[started], 1);
      expect(cells.last, 1);
    });

    test('a month card blanks the days before it started too', () {
      final ShareCardData card = ShareCardRules.build(
        habits: <Habit>[
          aHabit(type: HabitType.quit, startDay: const Day(2026, 11, 20)),
        ],
        logsByHabit: const <String, Map<Day, DayLog>>{},
        month: november,
      );
      final List<double> cells = card.rows.single.intensities;
      expect(cells.first, ShareCardRow.notStarted);
      expect(cells[18], ShareCardRow.notStarted);
      expect(cells[19], 1);
    });

    test('a build habit blanks them as well', () {
      final ShareCardData card = ShareCardRules.build(
        habits: <Habit>[aHabit(startDay: const Day(2026, 11, 25))],
        logsByHabit: const <String, Map<Day, DayLog>>{},
        month: november,
      );
      expect(card.rows.single.intensities.first, ShareCardRow.notStarted);
      expect(card.rows.single.intensities.last, 0);
    });

    test('a card of nothing but not-started days has no activity', () {
      final ShareCardData card = ShareCardRules.build(
        habits: <Habit>[
          aHabit(type: HabitType.quit, startDay: const Day(2027, 6, 1)),
        ],
        logsByHabit: const <String, Map<Day, DayLog>>{},
        month: november,
        period: ShareCardPeriod.year,
      );
      expect(card.hasActivity, isFalse);
    });
  });

  group('a year of cells for the card', () {
    test('a full window is always present, so empty months stay visible', () {
      final ShareCardData card = ShareCardRules.build(
        habits: <Habit>[aHabit(startDay: const Day(2026, 12, 1))],
        logsByHabit: <String, Map<Day, DayLog>>{
          'h1': logsOf(<Day, DayLog>{const Day(2026, 12, 3): ticked}),
        },
        month: november,
        period: ShareCardPeriod.year,
        today: const Day(2026, 12, 10),
      );
      expect(card.rows.single.intensities, hasLength(365));
      expect(card.rows.single.intensities.first, ShareCardRow.notStarted);
      // Indexed from the window start, so this cannot drift with the calendar.
      final int done = const Day(2026, 12, 3).daysSince(card.windowStart);
      expect(card.rows.single.intensities[done], 1);
      final int missed = const Day(2026, 12, 2).daysSince(card.windowStart);
      expect(card.rows.single.intensities[missed], 0);
    });
  });

  group('a logged day before the start day', () {
    test('month card counts it instead of blanking it', () {
      // The bug: a habit created on the 11th blanked any earlier day, so a tick on the 10th
      // rendered as an empty cell even though the log existed.
      final ShareCardData card = ShareCardRules.build(
        habits: <Habit>[aHabit(startDay: const Day(2026, 12, 11))],
        logsByHabit: <String, Map<Day, DayLog>>{
          'h1': logsOf(<Day, DayLog>{const Day(2026, 12, 10): ticked}),
        },
        // December, so the 10th is inside the month the card covers.
        month: const Day(2026, 12, 10),
        today: const Day(2026, 12, 11),
      );
      final List<double> cells = card.rows.single.intensities;
      final int tenth = const Day(2026, 12, 10).daysSince(card.windowStart);
      final int ninth = const Day(2026, 12, 9).daysSince(card.windowStart);
      expect(cells[tenth], 1);
      // Nothing recorded the day before: still blank, not a miss.
      expect(cells[ninth], ShareCardRow.notStarted);
    });

    test('year card counts it too', () {
      final ShareCardData card = ShareCardRules.build(
        habits: <Habit>[aHabit(startDay: const Day(2026, 12, 11))],
        logsByHabit: <String, Map<Day, DayLog>>{
          'h1': logsOf(<Day, DayLog>{const Day(2026, 12, 10): ticked}),
        },
        month: november,
        period: ShareCardPeriod.year,
        today: const Day(2026, 12, 11),
      );
      final int tenth = const Day(2026, 12, 10).daysSince(card.windowStart);
      expect(card.rows.single.intensities[tenth], 1);
    });
  });

  group('month cells', () {
    test('a short month has as many squares as it has days', () {
      final ShareCardData february = ShareCardRules.build(
        habits: <Habit>[aHabit()],
        logsByHabit: const <String, Map<Day, DayLog>>{},
        month: const Day(2026, 2, 10),
      );
      expect(february.rows.single.intensities, hasLength(28));

      final ShareCardData july = ShareCardRules.build(
        habits: <Habit>[aHabit()],
        logsByHabit: const <String, Map<Day, DayLog>>{},
        month: const Day(2026, 7, 10),
      );
      expect(july.rows.single.intensities, hasLength(31));
    });

    test('the row knows which weekday it starts on', () {
      // 1 November 2026 is a Sunday (ISO 7).
      final ShareCardData card = ShareCardRules.build(
        habits: <Habit>[aHabit()],
        logsByHabit: const <String, Map<Day, DayLog>>{},
        month: november,
      );
      expect(card.rows.single.startWeekdayOffset, DateTime.sunday);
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

  group('doneDays', () {
    test('counts only the days that were done', () {
      const ShareCardRow row = ShareCardRow(
        title: 'Gym',
        hue: 142,
        iconIndex: 0,
        streak: 0,
        intensities: <double>[1, 0, -1, 0.5, 0],
        isQuit: false,
        startWeekdayOffset: 1,
      );
      // Missed (0) and not-started (-1) days are not days done.
      expect(row.doneDays, 2);
    });
  });

  group('year window anchor', () {
    test('ending the window today includes the days just checked', () {
      // Regression: the share screen held its month at the 1st and passed no
      // anchor, so the year window ended on the 1st and every recently
      // checked day fell after it — blank grid, disabled share button.
      final ShareCardData card = ShareCardRules.build(
        habits: <Habit>[aHabit(startDay: const Day(2026, 12, 7))],
        logsByHabit: <String, Map<Day, DayLog>>{
          'h1': logsOf(<Day, DayLog>{
            const Day(2026, 12, 10): ticked,
            const Day(2026, 12, 11): ticked,
          }),
        },
        month: const Day(2026, 12, 1),
        period: ShareCardPeriod.year,
        today: const Day(2026, 12, 11),
      );
      expect(card.windowEnd, const Day(2026, 12, 11));
      expect(card.hasActivity, isTrue);
      expect(card.rows.single.doneDays, 2);
    });

    test('an earlier year ends on its last day', () {
      final ShareCardData card = ShareCardRules.build(
        habits: <Habit>[aHabit(startDay: const Day(2025, 6, 1))],
        logsByHabit: <String, Map<Day, DayLog>>{
          'h1': logsOf(<Day, DayLog>{
            const Day(2025, 12, 30): ticked,
            const Day(2026, 12, 11): ticked,
          }),
        },
        month: const Day(2025, 12, 1),
        period: ShareCardPeriod.year,
        today: const Day(2025, 12, 31),
      );
      expect(card.windowEnd, const Day(2025, 12, 31));
      expect(card.rows.single.doneDays, 1);
    });
  });
}
