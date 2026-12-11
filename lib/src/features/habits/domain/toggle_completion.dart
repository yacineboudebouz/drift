import './habit.dart';

/// The next state of a day, for each way a user can act on one.
///
/// Pure functions from "what is recorded" to "what should be recorded". The
/// controller writes the result; nothing here touches storage, so every
/// interaction has an exact expected value a test can assert.
///
/// Each function preserves the fields it does not own: marking a slip on a quit
/// habit must not erase a note count, and unticking a checklist item must not
/// clear an unrelated slip.
abstract final class ToggleCompletion {
  /// Flips a [TrackingType.tick] habit.
  static DayLog toggleTick(DayLog? current) => _merge(
    current,
    isCompleted: !(current?.isCompleted ?? false),
  );

  /// Adds one tap's worth to a counted habit.
  static DayLog addStep(DayLog? current, int step) => _merge(
    current,
    count: (current?.count ?? 0) + (step < 1 ? 1 : step),
  );

  /// Removes one tap's worth, never below zero.
  static DayLog removeStep(DayLog? current, int step) {
    final int next = (current?.count ?? 0) - (step < 1 ? 1 : step);
    return _merge(current, count: next < 0 ? 0 : next);
  }

  /// Sets a counted habit's total directly, for the long-press editor.
  static DayLog setCount(DayLog? current, int value) =>
      _merge(current, count: value < 0 ? 0 : value);

  /// Ticks or unticks one checklist item.
  static DayLog toggleChecklistItem(DayLog? current, String itemId) {
    final Set<String> done = <String>{...?current?.doneChecklistItemIds};
    if (!done.remove(itemId)) {
      done.add(itemId);
    }
    return _merge(current, doneChecklistItemIds: done);
  }

  /// Records a slip on a quit habit.
  static DayLog markSlip(DayLog? current) => _merge(current, isSlip: true);

  /// Undoes a slip. Slips are undoable — a mis-tap on a 40-day streak must not
  /// be permanent.
  static DayLog undoSlip(DayLog? current) => _merge(current, isSlip: false);

  /// Replaces everything at once, for restoring a day from a backup.
  static DayLog replace(DayLog replacement) => replacement;

  static DayLog _merge(
    DayLog? current, {
    bool? isCompleted,
    int? count,
    Set<String>? doneChecklistItemIds,
    bool? isSlip,
  }) {
    return DayLog(
      isCompleted: isCompleted ?? current?.isCompleted ?? false,
      count: count ?? current?.count ?? 0,
      doneChecklistItemIds:
          doneChecklistItemIds ?? current?.doneChecklistItemIds ?? const <String>{},
      isSlip: isSlip ?? current?.isSlip ?? false,
    );
  }
}
