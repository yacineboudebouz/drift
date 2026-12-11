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

  Future<void> _write(HabitDayEntry entry, DayLog next) async {
    // The double-tap guard: a fast second tap would otherwise race the first
    // write and could land the pair out of order.
    if (state.isLoading) {
      return;
    }

    state = const AsyncValue<void>.loading();
    try {
      await ref
          .read(dayLogRepositoryProvider)
          .write(habitId: entry.habit.id, day: entry.day, log: next);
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
