import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../domain/domain.dart';
import './habit_editor_state.dart';

part 'habit_editor_holder.g.dart';

/// The single writer of the new-habit form.
///
/// Every mutation is a `copyWith` on one immutable shape, so there is exactly one
/// owner of "what has the user typed" and the save button's enabled state cannot
/// drift away from the fields it describes.
///
/// **Keep-alive, and deliberately so.** The caller prepares this before pushing
/// the editor — `load` to edit, `reset` to create — because mutating a provider
/// during `initState` is forbidden: that runs inside the build phase, and two
/// widgets listening at that moment could observe different states. Preparing it
/// in the tap handler is the supported way, and it means the first frame is already
/// correct instead of flashing defaults and then correcting itself.
///
/// The cost is that the form outlives a back gesture, so every entry point resets
/// it. A form that forgets to reset would leak the last habit's values into the
/// next one, which is why `reset` exists rather than relying on disposal.
@Riverpod(keepAlive: true)
class HabitEditorHolder extends _$HabitEditorHolder {
  @override
  HabitEditorState build() => const HabitEditorState();

  /// Empties the form, for creating a new habit.
  void reset() => state = const HabitEditorState();

  /// Fills the form from an existing habit.
  ///
  /// Called from the tap handler that opens the editor, never from a widget
  /// life-cycle.
  void load(Habit habit) {
    state = HabitEditorState(
      editingHabitId: habit.id,
      editingStartDay: habit.startDay,
      startDay: habit.startDay,
      title: habit.title,
      description: habit.description,
      hue: habit.hue,
      iconIndex: habit.iconIndex,
      type: habit.type,
      tracking: habit.tracking,
      schedule: habit.schedule,
      countGoalText: habit.countGoal?.toString() ?? '',
      countUnit: habit.countUnit,
      countStep: habit.countStep,
      checklistItems: habit.checklistItemIds,
      categoryId: habit.categoryId,
      reminderMinuteOfDay: habit.reminderMinuteOfDay,
    );
  }

  /// Files the habit under a category, or unfiles it with null.
  void setCategory(String? categoryId) => state = categoryId == null
      ? state.copyWith(clearCategory: true)
      : state.copyWith(categoryId: categoryId);

  /// Sets the daily reminder, or clears it with [minuteOfDay] null.
  void setReminder(int? minuteOfDay) => state = minuteOfDay == null
      ? state.copyWith(clearReminder: true, reminderDenied: false)
      : state.copyWith(
          reminderMinuteOfDay: minuteOfDay,
          reminderDenied: false,
        );

  /// Records that the system refused notifications, so the form can say so.
  void denyReminder() => state = state.copyWith(
    clearReminder: true,
    reminderDenied: true,
  );

  void setTitle(String value) => state = state.copyWith(title: value);

  void setDescription(String value) =>
      state = state.copyWith(description: value);

  void setHue(double hue) => state = state.copyWith(hue: hue);

  void setIconIndex(int index) => state = state.copyWith(iconIndex: index);

  /// Sets when the habit began. Never in the future.
  void setStartDay(Day day, {required Day today}) {
    final Day clamped = day.isAfter(today) ? today : day;
    state = state.copyWith(startDay: clamped);
  }

  void setType(HabitType type) {
    if (type == state.type) {
      return;
    }
    state = state.copyWith(type: type);
  }

  void setTracking(TrackingType tracking) {
    if (tracking == state.tracking) {
      return;
    }
    state = state.copyWith(tracking: tracking);
  }

  /// Switches the schedule shape, seeding a sensible default for the new kind so
  /// the form is never in an invalid state the user did not create.
  void setFrequencyKind(FrequencyChoice choice) {
    final HabitSchedule next = switch (choice) {
      FrequencyChoice.everyday => const EverydaySchedule(),
      FrequencyChoice.weekdays => WeekdaySchedule(
        _existingWeekdays().isEmpty
            ? <int>{DateTime.now().weekday}
            : _existingWeekdays(),
      ),
      FrequencyChoice.monthDays => MonthDaySchedule(
        _existingMonthDays().isEmpty
            ? <int>{DateTime.now().day}
            : _existingMonthDays(),
      ),
      FrequencyChoice.quota => QuotaSchedule(
        target: _existingQuotaTarget(),
        unit: _existingQuotaUnit(),
      ),
    };
    state = state.copyWith(schedule: next);
  }

  /// Ticks or unticks a weekday on a weekday schedule.
  void toggleWeekday(int weekday) {
    final HabitSchedule schedule = state.schedule;
    if (schedule is! WeekdaySchedule) {
      return;
    }
    final Set<int> next = <int>{...schedule.weekdays};
    if (!next.remove(weekday)) {
      next.add(weekday);
    }
    state = state.copyWith(schedule: WeekdaySchedule(next));
  }

  /// Ticks or unticks a day of the month. Capped at 28 so February can honour it.
  void toggleMonthDay(int day) {
    final HabitSchedule schedule = state.schedule;
    if (schedule is! MonthDaySchedule || day < 1 || day > 28) {
      return;
    }
    final Set<int> next = <int>{...schedule.monthDays};
    if (!next.remove(day)) {
      next.add(day);
    }
    state = state.copyWith(schedule: MonthDaySchedule(next));
  }

  void setQuotaTarget(int target) {
    final HabitSchedule schedule = state.schedule;
    if (schedule is! QuotaSchedule) {
      return;
    }
    state = state.copyWith(
      schedule: QuotaSchedule(target: target, unit: schedule.unit),
    );
  }

  void setQuotaUnit(PeriodUnit unit) {
    final HabitSchedule schedule = state.schedule;
    if (schedule is! QuotaSchedule) {
      return;
    }
    state = state.copyWith(
      schedule: QuotaSchedule(target: schedule.target, unit: unit),
    );
  }

  void setCountGoalText(String value) =>
      state = state.copyWith(countGoalText: value);

  void setCountUnit(String value) => state = state.copyWith(countUnit: value);

  void setCountStep(int step) =>
      state = state.copyWith(countStep: step < 1 ? 1 : step);

  void addChecklistItem(String item) {
    final String trimmed = item.trim();
    if (trimmed.isEmpty || state.checklistItems.contains(trimmed)) {
      return;
    }
    state = state.copyWith(
      checklistItems: <String>[...state.checklistItems, trimmed],
    );
  }

  void removeChecklistItem(String item) => state = state.copyWith(
    checklistItems: state.checklistItems
        .where((String existing) => existing != item)
        .toList(growable: false),
  );

  /// Called when the user tries to save, so errors become visible exactly once.
  void revealValidation() {
    if (state.showValidation) {
      return;
    }
    state = state.copyWith(showValidation: true);
  }

  Set<int> _existingWeekdays() {
    final HabitSchedule schedule = state.schedule;
    return schedule is WeekdaySchedule ? schedule.weekdays : const <int>{};
  }

  Set<int> _existingMonthDays() {
    final HabitSchedule schedule = state.schedule;
    return schedule is MonthDaySchedule ? schedule.monthDays : const <int>{};
  }

  int _existingQuotaTarget() {
    final HabitSchedule schedule = state.schedule;
    return schedule is QuotaSchedule ? schedule.target : 3;
  }

  PeriodUnit _existingQuotaUnit() {
    final HabitSchedule schedule = state.schedule;
    return schedule is QuotaSchedule ? schedule.unit : PeriodUnit.week;
  }
}

/// The four schedule shapes, as the form offers them.
///
/// A UI-facing enum on purpose: the form needs a stable list to lay out, and the
/// domain type is a sealed hierarchy whose cases carry data.
enum FrequencyChoice { everyday, weekdays, monthDays, quota }
