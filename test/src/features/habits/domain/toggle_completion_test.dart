import 'package:drift_app/src/features/habits/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('tick habits', () {
    test('a first tap completes the day', () {
      final DayLog log = ToggleCompletion.toggleTick(null);
      expect(log.isCompleted, isTrue);
      expect(log.isEmpty, isFalse);
    });

    test('a second tap undoes it', () {
      final DayLog log = ToggleCompletion.toggleTick(
        const DayLog(isCompleted: true),
      );
      expect(log.isCompleted, isFalse);
      expect(log.isEmpty, isTrue);
    });

    test('toggling does not erase unrelated fields', () {
      final DayLog log = ToggleCompletion.toggleTick(
        const DayLog(count: 4, doneChecklistItemIds: <String>{'a'}),
      );
      expect(log.isCompleted, isTrue);
      expect(log.count, 4);
      expect(log.doneChecklistItemIds, <String>{'a'});
    });
  });

  group('counted habits', () {
    test('a step adds the configured increment', () {
      expect(ToggleCompletion.addStep(null, 3).count, 3);
      expect(ToggleCompletion.addStep(const DayLog(count: 3), 3).count, 6);
    });

    test('a step never adds less than one', () {
      expect(ToggleCompletion.addStep(null, 0).count, 1);
      expect(ToggleCompletion.addStep(null, -5).count, 1);
    });

    test('removing never goes below zero', () {
      expect(ToggleCompletion.removeStep(const DayLog(count: 2), 3).count, 0);
      expect(ToggleCompletion.removeStep(null, 1).count, 0);
    });

    test('setting a total clamps negatives', () {
      expect(ToggleCompletion.setCount(null, 42).count, 42);
      expect(ToggleCompletion.setCount(const DayLog(count: 5), -1).count, 0);
    });

    test('counting does not disturb a slip flag', () {
      final DayLog log = ToggleCompletion.addStep(
        const DayLog(isSlip: true),
        2,
      );
      expect(log.count, 2);
      expect(log.isSlip, isTrue);
    });
  });

  group('checklists', () {
    test('an item toggles on then off', () {
      final DayLog on = ToggleCompletion.toggleChecklistItem(null, 'a');
      expect(on.doneChecklistItemIds, <String>{'a'});

      final DayLog off = ToggleCompletion.toggleChecklistItem(on, 'a');
      expect(off.doneChecklistItemIds, isEmpty);
      expect(off.isEmpty, isTrue);
    });

    test('items accumulate independently', () {
      DayLog log = ToggleCompletion.toggleChecklistItem(null, 'a');
      log = ToggleCompletion.toggleChecklistItem(log, 'b');
      expect(log.doneChecklistItemIds, <String>{'a', 'b'});
    });

    test('the previous set is not mutated in place', () {
      const DayLog original = DayLog(doneChecklistItemIds: <String>{'a'});
      final DayLog next = ToggleCompletion.toggleChecklistItem(original, 'b');
      expect(original.doneChecklistItemIds, <String>{'a'});
      expect(next.doneChecklistItemIds, <String>{'a', 'b'});
    });
  });

  group('quit habits', () {
    test('a slip is recorded and undone', () {
      final DayLog slipped = ToggleCompletion.markSlip(null);
      expect(slipped.isSlip, isTrue);

      final DayLog undone = ToggleCompletion.undoSlip(slipped);
      expect(undone.isSlip, isFalse);
      expect(undone.isEmpty, isTrue);
    });

    test('undoing a slip is not destructive to other fields', () {
      final DayLog log = ToggleCompletion.undoSlip(
        const DayLog(isSlip: true, count: 9),
      );
      expect(log.isSlip, isFalse);
      expect(log.count, 9);
    });

    test('a clean day and an empty log are different things', () {
      // Absence of a record is a clean day for a quit habit; an explicit
      // un-slip on a day that also has a count is not empty.
      const DayLog clean = DayLog();
      expect(clean.isEmpty, isTrue);
      expect(clean.isSlip, isFalse);
    });
  });

  group('replace', () {
    test('passes a full log through unchanged', () {
      const DayLog restored = DayLog(
        isCompleted: true,
        count: 5,
        doneChecklistItemIds: <String>{'x'},
      );
      expect(ToggleCompletion.replace(restored), restored);
    });
  });
}
