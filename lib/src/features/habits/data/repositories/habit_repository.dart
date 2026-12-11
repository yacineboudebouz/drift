import 'package:drift/drift.dart';

import '../../../../shared/services/database/app_database.dart';
import '../../domain/domain.dart';
import './habit_mappers.dart';

/// Every read and write of a habit, in one place.
///
/// Returns domain objects only. Nothing above this class knows that a habit
/// lives in a row, or that `isArchived` is a column.
///
/// Streams are preferred over one-shot reads: the database is the source of
/// truth, so a screen subscribes and follows it rather than re-querying after
/// every action. That is what makes the two-writers problem disappear.
final class HabitRepository {
  HabitRepository(this._db);

  final AppDatabase _db;

  /// Active habits, in the user's chosen order.
  Stream<List<Habit>> watchActive() => _watchWhere(archived: false);

  /// Archived habits, most recently created first.
  Stream<List<Habit>> watchArchived() => _watchWhere(archived: true);

  Stream<List<Habit>> _watchWhere({required bool archived}) {
    final $HabitsTable table = _db.habits;
    final query = _db.select(table)
      ..where((t) => t.isArchived.equals(archived))
      ..orderBy(<OrderingTerm Function($HabitsTable)>[
        if (archived)
          (t) => OrderingTerm.desc(t.createdAt)
        else ...<OrderingTerm Function($HabitsTable)>[
          (t) => OrderingTerm.asc(t.sortIndex),
          (t) => OrderingTerm.asc(t.createdAt),
        ],
      ]);
    return query.watch().map(
      (List<HabitRow> rows) => rows
          .map((HabitRow row) => row.toDomain())
          .toList(growable: false),
    );
  }

  /// One habit, following later changes.
  Stream<Habit?> watchById(String id) {
    final $HabitsTable table = _db.habits;
    final query = _db.select(table)..where((t) => t.id.equals(id));
    return query.watchSingleOrNull().map((HabitRow? row) => row?.toDomain());
  }

  Future<Habit?> findById(String id) async {
    final $HabitsTable table = _db.habits;
    final query = _db.select(table)..where((t) => t.id.equals(id));
    final HabitRow? row = await query.getSingleOrNull();
    return row?.toDomain();
  }

  /// Inserts a habit, placing it at the end of the current order.
  Future<void> create(Habit habit, {DateTime? now}) async {
    final int sortIndex = await _nextSortIndex();
    await _db.into(_db.habits).insert(
      habitsCompanionForInsert(
        habit,
        sortIndex: sortIndex,
        now: now ?? DateTime.now(),
      ),
    );
  }

  /// Saves edits to an existing habit.
  Future<void> update(Habit habit) async {
    final $HabitsTable table = _db.habits;
    final query = _db.update(table)..where((t) => t.id.equals(habit.id));
    await query.write(habitsCompanionForUpdate(habit));
  }

  Future<void> setArchived(String id, {required bool archived}) async {
    final $HabitsTable table = _db.habits;
    final query = _db.update(table)..where((t) => t.id.equals(id));
    await query.write(HabitsCompanion(isArchived: Value<bool>(archived)));
  }

  /// Deletes a habit.
  ///
  /// Its day logs, notes, timeline events and achievement unlocks go with it —
  /// `onDelete: cascade` is declared on every child table and the schema turns
  /// on `PRAGMA foreign_keys` per connection, so this is one statement rather
  /// than five.
  Future<void> delete(String id) async {
    final $HabitsTable table = _db.habits;
    final query = _db.delete(table)..where((t) => t.id.equals(id));
    await query.go();
  }

  /// Applies a new display order in one transaction, so a partial reorder can
  /// never be observed.
  Future<void> reorder(List<String> orderedIds) async {
    final $HabitsTable table = _db.habits;
    await _db.batch((Batch batch) {
      for (int index = 0; index < orderedIds.length; index++) {
        batch.update(
          table,
          HabitsCompanion(sortIndex: Value<int>(index)),
          where: (t) => t.id.equals(orderedIds[index]),
        );
      }
    });
  }

  /// One past the highest sort index, so a new habit lands last.
  ///
  /// Ordering the table rather than using `MAX()` keeps this to APIs whose
  /// types are unambiguous, and reads a single row.
  Future<int> _nextSortIndex() async {
    final $HabitsTable table = _db.habits;
    final query = _db.select(table)
      ..orderBy(<OrderingTerm Function($HabitsTable)>[
        (t) => OrderingTerm.desc(t.sortIndex),
      ])
      ..limit(1);
    final HabitRow? last = await query.getSingleOrNull();
    return (last?.sortIndex ?? -1) + 1;
  }
}

/// Reads and writes the sparse per-day records.
///
/// Kept separate from [HabitRepository] because the two have different write
/// shapes — a habit write is rare and large, a day-log write happens on every
/// tap and must stay a single upsert.
///
/// ## Comparing days in SQL
///
/// `day` is stored by [DayConverter] as `yyyy-MM-dd`. Queries compare it as
/// that string rather than through the converter's Dart type: the format sorts
/// lexicographically in exactly the order it sorts chronologically, so
/// `BETWEEN '2026-01-01' AND '2026-12-31'` is a correct range query and can use
/// the column's index. `Day` has a test asserting that ordering property.
final class DayLogRepository {
  DayLogRepository(this._db);

  final AppDatabase _db;

  /// Day logs for one habit inside a closed range, keyed by the day.
  ///
  /// Missing keys are days with nothing recorded, which is the common case and
  /// the reason rows are only written when something happens.
  Stream<Map<Day, DayLog>> watchRange({
    required String habitId,
    required Day from,
    required Day to,
  }) {
    return _queryRange(habitId: habitId, from: from, to: to).watch().map(_toMap);
  }

  /// One-shot read of the same range, for a headless job that is not painting.
  Future<Map<Day, DayLog>> range({
    required String habitId,
    required Day from,
    required Day to,
  }) async {
    return _toMap(
      await _queryRange(habitId: habitId, from: from, to: to).get(),
    );
  }

  /// Logs for many habits at once, for a heatmap that renders the whole list.
  ///
  /// One query rather than one per habit: the home screen draws every habit's
  /// strip from a single subscription.
  Stream<Map<String, Map<Day, DayLog>>> watchRangeForHabits({
    required List<String> habitIds,
    required Day from,
    required Day to,
  }) {
    if (habitIds.isEmpty) {
      return Stream<Map<String, Map<Day, DayLog>>>.value(
        const <String, Map<Day, DayLog>>{},
      );
    }
    final $DayLogsTable table = _db.dayLogs;
    final query = _db.select(table)
      ..where(
        (t) =>
            t.habitId.isIn(habitIds) &
            t.day.isBiggerOrEqualValue(from.toIso8601()) &
            t.day.isSmallerOrEqualValue(to.toIso8601()),
      );
    return query.watch().map((List<DayLogRow> rows) {
      final Map<String, Map<Day, DayLog>> byHabit =
          <String, Map<Day, DayLog>>{};
      for (final DayLogRow row in rows) {
        (byHabit[row.habitId] ??= <Day, DayLog>{})[row.day] = row.toDomain();
      }
      return byHabit;
    });
  }

  /// Writes a day log, or removes the row when nothing is left recorded.
  ///
  /// Un-ticking every checklist item must not leave an empty row behind — an
  /// empty row is indistinguishable from a real record for some tracking types,
  /// and the sparseness of this table is what keeps a year of history cheap.
  Future<void> write({
    required String habitId,
    required Day day,
    required DayLog log,
    DateTime? now,
  }) async {
    if (log.isEmpty) {
      await deleteDay(habitId: habitId, day: day);
      return;
    }
    await _db.into(_db.dayLogs).insertOnConflictUpdate(
      dayLogsCompanion(
        habitId: habitId,
        day: day,
        log: log,
        now: now ?? DateTime.now(),
      ),
    );
  }

  /// Writes many day logs in one transaction.
  ///
  /// Used by the demo seed today and by restore-from-backup later. Without it,
  /// restoring a year of history would be hundreds of separate transactions —
  /// hundreds of fsyncs on the main isolate.
  Future<void> writeMany(
    Iterable<({String habitId, Day day, DayLog log})> entries, {
    DateTime? now,
  }) async {
    final DateTime stamp = now ?? DateTime.now();
    final List<DayLogsCompanion> upserts = <DayLogsCompanion>[];
    final List<({String habitId, Day day})> deletions =
        <({String habitId, Day day})>[];

    for (final ({String habitId, Day day, DayLog log}) entry in entries) {
      if (entry.log.isEmpty) {
        deletions.add((habitId: entry.habitId, day: entry.day));
      } else {
        upserts.add(
          dayLogsCompanion(
            habitId: entry.habitId,
            day: entry.day,
            log: entry.log,
            now: stamp,
          ),
        );
      }
    }

    await _db.batch((Batch batch) {
      if (upserts.isNotEmpty) {
        batch.insertAllOnConflictUpdate(_db.dayLogs, upserts);
      }
      for (final ({String habitId, Day day}) deletion in deletions) {
        batch.deleteWhere(
          _db.dayLogs,
          (t) =>
              t.habitId.equals(deletion.habitId) &
              t.day.equals(deletion.day.toIso8601()),
        );
      }
    });
  }

  Future<void> deleteDay({required String habitId, required Day day}) async {
    final $DayLogsTable table = _db.dayLogs;
    final query = _db.delete(table)
      ..where(
        (t) =>
            t.habitId.equals(habitId) &
            t.day.equals(day.toIso8601()),
      );
    await query.go();
  }

  Selectable<DayLogRow> _queryRange({
    required String habitId,
    required Day from,
    required Day to,
  }) {
    final $DayLogsTable table = _db.dayLogs;
    return _db.select(table)
      ..where(
        (t) =>
            t.habitId.equals(habitId) &
            t.day.isBiggerOrEqualValue(from.toIso8601()) &
            t.day.isSmallerOrEqualValue(to.toIso8601()),
      );
  }

  Map<Day, DayLog> _toMap(List<DayLogRow> rows) {
    final Map<Day, DayLog> result = <Day, DayLog>{};
    for (final DayLogRow row in rows) {
      result[row.day] = row.toDomain();
    }
    return result;
  }
}
