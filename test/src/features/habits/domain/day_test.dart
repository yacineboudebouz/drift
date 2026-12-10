import 'package:drift_app/src/features/habits/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Day construction', () {
    test('normalises overflow past the end of a month', () {
      expect(Day.normalized(2026, 12, 32), const Day(2027, 1, 1));
      expect(Day.normalized(2026, 2, 30), const Day(2026, 3, 2));
      expect(Day.normalized(2026, 1, 0), const Day(2025, 12, 31));
    });

    test('reads the local day out of an instant', () {
      expect(Day.of(DateTime(2026, 12, 10, 23, 59, 59)), const Day(2026, 12, 10));
      expect(Day.of(DateTime(2026, 12, 10, 0, 0, 1)), const Day(2026, 12, 10));
    });
  });

  group('Day arithmetic', () {
    test('counts calendar days between days', () {
      expect(
        const Day(2026, 12, 10).daysSince(const Day(2026, 12, 1)),
        9,
      );
      // Across a leap day.
      expect(
        const Day(2024, 3, 1).daysSince(const Day(2024, 2, 28)),
        2,
      );
    });

    test('is negative when the other day is later', () {
      expect(
        const Day(2026, 12, 1).daysSince(const Day(2026, 12, 10)),
        -9,
      );
    });

    test('next and previous cross month and year boundaries', () {
      expect(const Day(2026, 12, 31).next, const Day(2027, 1, 1));
      expect(const Day(2027, 1, 1).previous, const Day(2026, 12, 31));
      expect(const Day(2024, 2, 28).next, const Day(2024, 2, 29));
      expect(const Day(2025, 2, 28).next, const Day(2025, 3, 1));
    });

    test('a full year of next() visits 365 distinct days', () {
      final Set<Day> visited = <Day>{};
      Day cursor = const Day(2025, 1, 1);
      for (int i = 0; i < 365; i++) {
        visited.add(cursor);
        cursor = cursor.next;
      }
      expect(visited, hasLength(365));
      expect(cursor, const Day(2026, 1, 1));
    });
  });

  group('Day week and month bounds', () {
    test('exposes ISO weekday numbering', () {
      // 2026-12-10 is a Thursday, matching the device screenshot this was
      // reverse-engineered from.
      expect(const Day(2026, 12, 10).weekday, DateTime.thursday);
      expect(const Day(2026, 12, 7).weekday, DateTime.monday);
      expect(const Day(2026, 12, 13).weekday, DateTime.sunday);
    });

    test('start of week respects the configured first day', () {
      const Day thursday = Day(2026, 12, 10);
      expect(
        thursday.startOfWeek(DateTime.monday),
        const Day(2026, 12, 7),
      );
      expect(
        thursday.startOfWeek(DateTime.sunday),
        const Day(2026, 12, 6),
      );
      // A day that is already the week start is its own start.
      expect(
        const Day(2026, 12, 7).startOfWeek(DateTime.monday),
        const Day(2026, 12, 7),
      );
    });

    test('month bounds handle leap years without a special case', () {
      expect(const Day(2026, 2, 15).endOfMonth, const Day(2026, 2, 28));
      expect(const Day(2024, 2, 15).endOfMonth, const Day(2024, 2, 29));
      expect(const Day(2026, 12, 10).endOfMonth, const Day(2026, 12, 31));
      expect(const Day(2026, 12, 10).startOfMonth, const Day(2026, 12, 1));
    });
  });

  group('Day value semantics', () {
    test('is usable as a map key', () {
      final Map<Day, String> map = <Day, String>{
        const Day(2026, 12, 10): 'today',
      };
      expect(map[Day.normalized(2026, 12, 10)], 'today');
      expect(map[const Day(2026, 12, 11)], isNull);
    });

    test('implements ordering', () {
      final List<Day> days = <Day>[
        const Day(2026, 12, 10),
        const Day(2025, 12, 31),
        const Day(2026, 1, 1),
      ]..sort();
      expect(days, <Day>[
        const Day(2025, 12, 31),
        const Day(2026, 1, 1),
        const Day(2026, 12, 10),
      ]);
      expect(const Day(2026, 12, 10).isAfter(const Day(2026, 12, 9)), isTrue);
      expect(const Day(2026, 12, 8).isBefore(const Day(2026, 12, 9)), isTrue);
      expect(
        const Day(2026, 12, 9).isSameDayAs(const Day(2026, 12, 9)),
        isTrue,
      );
    });
  });

  group('Day serialisation', () {
    test('round-trips through ISO 8601', () {
      const Day day = Day(2026, 2, 9);
      expect(day.toIso8601(), '2026-02-09');
      expect(Day.parse('2026-02-09'), day);
    });

    test('rejects a malformed value', () {
      expect(() => Day.parse('2026-02'), throwsFormatException);
      expect(() => Day.parse('not-a-day'), throwsFormatException);
    });

    test('sorts lexicographically in the same order as chronologically', () {
      const List<Day> days = <Day>[
        Day(2026, 12, 10),
        Day(2026, 2, 9),
        Day(2025, 12, 31),
      ];
      final List<String> iso =
          days.map((Day day) => day.toIso8601()).toList()..sort();
      expect(iso, <String>['2025-12-31', '2026-02-09', '2026-12-10']);
    });
  });
}
