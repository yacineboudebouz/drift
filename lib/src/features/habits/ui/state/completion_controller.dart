import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/providers/habit_repository_providers.dart';
import '../../domain/domain.dart';

part 'completion_controller.g.dart';

/// Performs the one action a habit tracker is actually about: recording that
/// something happened.
///
/// A controller, not a holder: it owns no values, only the outcome of an
/// operation. It reads the current entry it is handed, asks the domain for the
/// next state, and writes it. It never re-reads the agenda afterwards — the
/// stream reports the change and the row follows, so there is one writer and
/// one truth.
///
/// **One instance per habit** ([habitId]). That is not decoration: with a single
/// shared controller, `isLoading` is global, so tapping one habit renders every
/// other row as busy. Keying by habit means a write in flight is visible only on
/// the row it belongs to.
@riverpod
class CompletionController extends _$CompletionController {
  @override
  FutureOr<void> build(String habitId) => null;

  /// Flips a tick habit.
  Future<void> toggleTick(HabitDayEntry entry) =>
      _write(entry, ToggleCompletion.toggleTick(entry.log));

  /// Adds one tap's worth to a counted habit.
  Future<void> addStep(HabitDayEntry entry) => _write(
    entry,
    ToggleCompletion.addStep(entry.log, entry.habit.countStep),
  );

  /// Removes one tap's worth from a counted habit.
  Future<void> removeStep(HabitDayEntry entry) => _write(
    entry,
    ToggleCompletion.removeStep(entry.log, entry.habit.countStep),
  );

  /// Sets a counted habit's total directly, from the long-press editor.
  Future<void> setCount(HabitDayEntry entry, int value) =>
      _write(entry, ToggleCompletion.setCount(entry.log, value));

  /// Ticks or unticks one checklist item.
  Future<void> toggleChecklistItem(HabitDayEntry entry, String itemId) =>
      _write(entry, ToggleCompletion.toggleChecklistItem(entry.log, itemId));

  /// Records a slip on a quit habit.
  Future<void> markSlip(HabitDayEntry entry) =>
      _write(entry, ToggleCompletion.markSlip(entry.log));

  /// Undoes a slip.
  Future<void> undoSlip(HabitDayEntry entry) =>
      _write(entry, ToggleCompletion.undoSlip(entry.log));

  /// Marks several past days done at once, for the check-days calendar.
  ///
  /// Tick habits only: a count or checklist day is not "done" by fiat, and a
  /// quit habit's clean days need no marking. Days already ticked are
  /// skipped, so confirming a selection that overlaps history never un-ticks
  /// anything. The writes land in one [DayLogRepository.writeMany]
  /// transaction — catching up a month is one commit, not thirty.
  Future<void> markTickedOnDays(HabitDayEntry entry, Iterable<Day> days) {
    final List<({String habitId, Day day, DayLog log})> records =
        <({String habitId, Day day, DayLog log})>[];
    for (final Day day in days) {
      final DayLog? current = entry.history[day];
      if (current?.isCompleted ?? false) {
        continue;
      }
      records.add(
        (
          habitId: entry.habit.id,
          day: day,
          log: ToggleCompletion.toggleTick(current),
        ),
      );
    }
    if (records.isEmpty) {
      return Future<void>.value();
    }
    return _run(
      () => ref.read(dayLogRepositoryProvider).writeMany(records),
    );
  }

  Future<void> _write(HabitDayEntry entry, DayLog next) => _run(
    () => ref
        .read(dayLogRepositoryProvider)
        .write(habitId: entry.habit.id, day: entry.day, log: next),
  );

  Future<void> _run(Future<void> Function() operation) async {
    // The double-tap guard: a fast second tap would otherwise race the first
    // write and could land the pair out of order.
    if (state.isLoading) {
      return;
    }

    state = const AsyncValue<void>.loading();
    try {
      await operation();
      if (!ref.mounted) {
        return;
      }
      state = const AsyncValue<void>.data(null);
    } on Object catch (error, stackTrace) {
      // Nothing is swallowed: the row's own error state reads this and offers a
      // retry, and the write is idempotent so a retry is safe.
      if (!ref.mounted) {
        return;
      }
      state = AsyncValue<void>.error(error, stackTrace);
    }
  }
}
