import 'package:drift_app/src/features/habits/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('nextOccurrence', () {
    test('a time later today fires today', () {
      final DateTime next = ReminderRules.nextOccurrence(
        minuteOfDay: 9 * 60,
        now: DateTime(2026, 12, 10, 8),
      );
      expect(next, DateTime(2026, 12, 10, 9));
    });

    test('a time earlier today fires tomorrow', () {
      final DateTime next = ReminderRules.nextOccurrence(
        minuteOfDay: 8 * 60,
        now: DateTime(2026, 12, 10, 9),
      );
      expect(next, DateTime(2026, 12, 11, 8));
    });

    test('the current minute has already passed', () {
      // Building a reminder at exactly its own minute must not fire instantly.
      final DateTime next = ReminderRules.nextOccurrence(
        minuteOfDay: 9 * 60,
        now: DateTime(2026, 12, 10, 9),
      );
      expect(next, DateTime(2026, 12, 11, 9));
    });

    test('wraps across a month and a year', () {
      expect(
        ReminderRules.nextOccurrence(
          minuteOfDay: 60,
          now: DateTime(2026, 12, 31, 23),
        ),
        DateTime(2027, 1, 1, 1),
      );
    });

    test('handles a leap day', () {
      expect(
        ReminderRules.nextOccurrence(
          minuteOfDay: 7 * 60,
          now: DateTime(2024, 2, 28, 23),
        ),
        DateTime(2024, 2, 29, 7),
      );
    });

    test('clamps a nonsensical minute instead of throwing', () {
      // -10 clamps to midnight, which has already passed at 08:00, so it lands
      // tomorrow — the same "strictly after" rule the test above pins down.
      expect(
        ReminderRules.nextOccurrence(
          minuteOfDay: -10,
          now: DateTime(2026, 12, 10, 8),
        ),
        DateTime(2026, 12, 11),
      );
      expect(
        ReminderRules.nextOccurrence(
          minuteOfDay: 5000,
          now: DateTime(2026, 12, 10, 8),
        ),
        DateTime(2026, 12, 10, 23, 59),
      );
    });
  });

  group('format', () {
    test('is 24-hour and zero padded', () {
      expect(ReminderRules.format(0), '00:00');
      expect(ReminderRules.format(8 * 60), '08:00');
      expect(ReminderRules.format(20 * 60 + 30), '20:30');
      expect(ReminderRules.format(23 * 60 + 59), '23:59');
    });
  });

  group('minuteOfDayOf', () {
    test('converts a picked time', () {
      expect(ReminderRules.minuteOfDayOf(hour: 0, minute: 0), 0);
      expect(ReminderRules.minuteOfDayOf(hour: 8, minute: 15), 495);
      expect(ReminderRules.minuteOfDayOf(hour: 23, minute: 59), 1439);
    });

    test('round-trips through format', () {
      final int minute = ReminderRules.minuteOfDayOf(hour: 6, minute: 45);
      expect(ReminderRules.format(minute), '06:45');
    });
  });

  group('isEnabled', () {
    test('null means off, anything else means on', () {
      expect(ReminderRules.isEnabled(null), isFalse);
      expect(ReminderRules.isEnabled(0), isTrue);
      expect(ReminderRules.isEnabled(480), isTrue);
    });
  });
}
