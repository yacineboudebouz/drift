import 'dart:convert';

import 'package:drift/drift.dart' show Value;

import '../../../../shared/services/database/app_database.dart';
import '../../../../shared/services/database/tables.dart';
import '../../domain/domain.dart';

/// The one place a stored row becomes a domain object.
///
/// Nothing above this file sees `HabitRow`, `DayLogRow` or a Drift companion,
/// which is what lets the schema change without touching a single screen.
///
/// Every conversion here is total: an unrecognised discriminator throws rather
/// than falling back to a default. Silently mapping an unknown frequency onto
/// "everyday" would quietly rewrite a user's schedule, and a wrong schedule is
/// indistinguishable from lost data.
extension HabitRowMapping on HabitRow {
  Habit toDomain() {
    return Habit(
      id: id,
      title: title,
      description: description,
      type: _habitType(id: id, raw: type),
      tracking: _trackingType(id: id, raw: tracking),
      schedule: _scheduleFromRow(this),
      hue: hue,
      iconIndex: iconIndex,
      categoryId: categoryId,
      reminderMinuteOfDay: reminderMinuteOfDay,
      startDay: startDay,
      countGoal: countGoal,
      countUnit: countUnit,
      countStep: countStep,
      checklistItemIds: checklistItemIds,
      isArchived: isArchived,
      showStreaksOnTimeline: showStreaksOnTimeline,
    );
  }
}

extension DayLogRowMapping on DayLogRow {
  DayLog toDomain() => DayLog(
    isCompleted: isCompleted,
    count: count,
    doneChecklistItemIds: doneChecklistItemIds,
    isSlip: isSlip,
  );
}

/// A full row, for creating a habit.
///
/// [sortIndex] and [now] are passed in rather than read from the clock here so
/// the mapping stays a pure function of its arguments.
HabitsCompanion habitsCompanionForInsert(
  Habit habit, {
  required int sortIndex,
  required DateTime now,
}) {
  final _ScheduleColumns columns = _scheduleColumns(habit.schedule);
  return HabitsCompanion(
    id: Value<String>(habit.id),
    title: Value<String>(habit.title),
    description: Value<String>(habit.description),
    type: Value<String>(habit.type.name),
    tracking: Value<String>(habit.tracking.name),
    frequency: Value<String>(columns.frequency.name),
    weekdays: Value<String?>(columns.weekdays),
    monthDays: Value<String?>(columns.monthDays),
    quotaTarget: Value<int?>(columns.quotaTarget),
    quotaUnit: Value<String?>(columns.quotaUnit),
    hue: Value<double>(habit.hue),
    iconIndex: Value<int>(habit.iconIndex),
    categoryId: Value<String?>(habit.categoryId),
    reminderMinuteOfDay: Value<int?>(habit.reminderMinuteOfDay),
    startDay: Value<Day>(habit.startDay),
    countGoal: Value<int?>(habit.countGoal),
    countUnit: Value<String>(habit.countUnit),
    countStep: Value<int>(habit.countStep),
    checklistItemIds: Value<List<String>>(habit.checklistItemIds),
    isArchived: Value<bool>(habit.isArchived),
    showStreaksOnTimeline: Value<bool>(habit.showStreaksOnTimeline),
    sortIndex: Value<int>(sortIndex),
    createdAt: Value<DateTime>(now),
  );
}

/// The editable columns, for updating a habit in place.
///
/// Deliberately omits `sortIndex` and `createdAt`: reordering is its own
/// operation and creation time is immutable, so a save can never clobber
/// either by accident.
HabitsCompanion habitsCompanionForUpdate(Habit habit) {
  final _ScheduleColumns columns = _scheduleColumns(habit.schedule);
  return HabitsCompanion(
    title: Value<String>(habit.title),
    description: Value<String>(habit.description),
    type: Value<String>(habit.type.name),
    tracking: Value<String>(habit.tracking.name),
    frequency: Value<String>(columns.frequency.name),
    weekdays: Value<String?>(columns.weekdays),
    monthDays: Value<String?>(columns.monthDays),
    quotaTarget: Value<int?>(columns.quotaTarget),
    quotaUnit: Value<String?>(columns.quotaUnit),
    hue: Value<double>(habit.hue),
    iconIndex: Value<int>(habit.iconIndex),
    categoryId: Value<String?>(habit.categoryId),
    reminderMinuteOfDay: Value<int?>(habit.reminderMinuteOfDay),
    startDay: Value<Day>(habit.startDay),
    countGoal: Value<int?>(habit.countGoal),
    countUnit: Value<String>(habit.countUnit),
    countStep: Value<int>(habit.countStep),
    checklistItemIds: Value<List<String>>(habit.checklistItemIds),
    isArchived: Value<bool>(habit.isArchived),
    showStreaksOnTimeline: Value<bool>(habit.showStreaksOnTimeline),
  );
}

/// A whole day log, for writing.
DayLogsCompanion dayLogsCompanion({
  required String habitId,
  required Day day,
  required DayLog log,
  required DateTime now,
}) {
  return DayLogsCompanion(
    habitId: Value<String>(habitId),
    day: Value<Day>(day),
    isCompleted: Value<bool>(log.isCompleted),
    count: Value<int>(log.count),
    doneChecklistItemIds: Value<Set<String>>(log.doneChecklistItemIds),
    isSlip: Value<bool>(log.isSlip),
    updatedAt: Value<DateTime>(now),
  );
}

/// The five columns that describe a schedule, flattened for storage.
final class _ScheduleColumns {
  const _ScheduleColumns({
    required this.frequency,
    this.weekdays,
    this.monthDays,
    this.quotaTarget,
    this.quotaUnit,
  });

  final FrequencyKind frequency;
  final String? weekdays;
  final String? monthDays;
  final int? quotaTarget;
  final String? quotaUnit;
}

_ScheduleColumns _scheduleColumns(HabitSchedule schedule) {
  return switch (schedule) {
    EverydaySchedule() => const _ScheduleColumns(
      frequency: FrequencyKind.everyday,
    ),
    WeekdaySchedule(:final Set<int> weekdays) => _ScheduleColumns(
      frequency: FrequencyKind.weekdays,
      weekdays: jsonEncode(weekdays.toList()..sort()),
    ),
    MonthDaySchedule(:final Set<int> monthDays) => _ScheduleColumns(
      frequency: FrequencyKind.monthDays,
      monthDays: jsonEncode(monthDays.toList()..sort()),
    ),
    QuotaSchedule(:final int target, :final PeriodUnit unit) => _ScheduleColumns(
      frequency: FrequencyKind.quota,
      quotaTarget: target,
      quotaUnit: unit.name,
    ),
  };
}

HabitSchedule _scheduleFromRow(HabitRow row) {
  final FrequencyKind frequency = _frequency(id: row.id, raw: row.frequency);
  return switch (frequency) {
    FrequencyKind.everyday => const EverydaySchedule(),
    FrequencyKind.weekdays => WeekdaySchedule(
      _intSet(row.id, 'weekdays', row.weekdays),
    ),
    FrequencyKind.monthDays => MonthDaySchedule(
      _intSet(row.id, 'monthDays', row.monthDays),
    ),
    FrequencyKind.quota => QuotaSchedule(
      target: row.quotaTarget ?? 1,
      unit: _periodUnit(row.id, row.quotaUnit),
    ),
  };
}

HabitType _habitType({required String id, required String raw}) {
  for (final HabitType value in HabitType.values) {
    if (value.name == raw) {
      return value;
    }
  }
  throw CorruptHabitRow(habitId: id, field: 'type', value: raw);
}

TrackingType _trackingType({required String id, required String raw}) {
  for (final TrackingType value in TrackingType.values) {
    if (value.name == raw) {
      return value;
    }
  }
  throw CorruptHabitRow(habitId: id, field: 'tracking', value: raw);
}

FrequencyKind _frequency({required String id, required String raw}) {
  for (final FrequencyKind value in FrequencyKind.values) {
    if (value.name == raw) {
      return value;
    }
  }
  throw CorruptHabitRow(habitId: id, field: 'frequency', value: raw);
}

PeriodUnit _periodUnit(String id, String? raw) {
  for (final PeriodUnit value in PeriodUnit.values) {
    if (value.name == raw) {
      return value;
    }
  }
  throw CorruptHabitRow(habitId: id, field: 'quotaUnit', value: '$raw');
}

Set<int> _intSet(String id, String field, String? raw) {
  if (raw == null) {
    return const <int>{};
  }
  try {
    return (jsonDecode(raw) as List<dynamic>)
        .map((dynamic value) => value as int)
        .toSet();
  } on FormatException {
    throw CorruptHabitRow(habitId: id, field: field, value: raw);
  } on TypeError {
    throw CorruptHabitRow(habitId: id, field: field, value: raw);
  }
}

/// Thrown when a stored row cannot be understood.
///
/// A typed error at the data boundary, per the layering rule: callers above
/// never see a `FormatException` or a database error, and the message names the
/// habit and the field so a support report is actionable.
final class CorruptHabitRow implements Exception {
  const CorruptHabitRow({
    required this.habitId,
    required this.field,
    required this.value,
  });

  final String habitId;
  final String field;
  final String value;

  @override
  String toString() =>
      'CorruptHabitRow(habit: $habitId, field: $field, value: "$value")';
}
