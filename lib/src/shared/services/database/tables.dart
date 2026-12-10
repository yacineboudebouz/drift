import 'dart:convert';

import 'package:drift/drift.dart';

import '../../models/day.dart';

/// Persists [Day] as `yyyy-MM-dd`.
///
/// Text rather than an integer serial on purpose: it is readable in a database
/// dump, it sorts lexicographically in the same order it sorts chronologically
/// (proven by a test on `Day`), and SQLite range queries —
/// `WHERE day BETWEEN '2026-01-01' AND '2026-12-31'` — work directly on it.
class DayConverter extends TypeConverter<Day, String> {
  const DayConverter();

  @override
  Day fromSql(String fromDb) => Day.parse(fromDb);

  @override
  String toSql(Day value) => value.toIso8601();
}

/// Persists an ordered id list as JSON.
class IdListConverter extends TypeConverter<List<String>, String> {
  const IdListConverter();

  @override
  List<String> fromSql(String fromDb) =>
      (jsonDecode(fromDb) as List<dynamic>).cast<String>();

  @override
  String toSql(List<String> value) => jsonEncode(value);
}

/// Persists an id set as a JSON array.
class IdSetConverter extends TypeConverter<Set<String>, String> {
  const IdSetConverter();

  @override
  Set<String> fromSql(String fromDb) =>
      (jsonDecode(fromDb) as List<dynamic>).cast<String>().toSet();

  @override
  String toSql(Set<String> value) => jsonEncode(value.toList());
}

/// The persisted discriminator for the sealed [HabitSchedule] hierarchy.
///
/// A data-layer enum, not a domain one: the domain models *when* a habit happens
/// as four types, and this is only the word used to remember which one a row
/// holds.
enum FrequencyKind { everyday, weekdays, monthDays, quota }

/// A habit.
@DataClassName('HabitRow')
class Habits extends Table {
  TextColumn get id => text()();

  TextColumn get title => text().withLength(min: 1, max: 200)();

  TextColumn get description => text().withDefault(const Constant(''))();

  /// [HabitType] by name, so reordering the enum cannot silently reinterpret
  /// existing rows.
  TextColumn get type => text()();

  /// [TrackingType] by name.
  TextColumn get tracking => text()();

  /// [FrequencyKind] by name.
  TextColumn get frequency => text()();

  /// Chosen ISO weekdays, as JSON. Only set for [FrequencyKind.weekdays].
  TextColumn get weekdays => text().nullable()();

  /// Chosen days of the month, as JSON. Only set for
  /// [FrequencyKind.monthDays].
  TextColumn get monthDays => text().nullable()();

  /// Only set for [FrequencyKind.quota].
  IntColumn get quotaTarget => integer().nullable()();

  /// [PeriodUnit] by name. Only set for [FrequencyKind.quota].
  TextColumn get quotaUnit => text().nullable()();

  /// Hue in degrees. The colour ramp is derived, never stored.
  RealColumn get hue => real()();

  IntColumn get iconIndex => integer().withDefault(const Constant(0))();

  TextColumn get categoryId => text().nullable()();

  /// Daily reminder, in minutes from local midnight. Null means off.
  IntColumn get reminderMinuteOfDay => integer().nullable()();

  TextColumn get startDay => text().map(const DayConverter())();

  IntColumn get countGoal => integer().nullable()();

  TextColumn get countUnit => text().withDefault(const Constant(''))();

  IntColumn get countStep => integer().withDefault(const Constant(1))();

  TextColumn get checklistItemIds => text().map(const IdListConverter())();

  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();

  BoolColumn get showStreaksOnTimeline =>
      boolean().withDefault(const Constant(true))();

  /// Manual ordering from the reorder screen.
  IntColumn get sortIndex => integer().withDefault(const Constant(0))();

  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// One habit's record for one day.
///
/// Sparse by design: no row means "nothing happened", which keeps a year of
/// history small and lets the heatmap read a range in one query instead of
/// walking cells.
@DataClassName('DayLogRow')
class DayLogs extends Table {
  TextColumn get habitId =>
      text().references(Habits, #id, onDelete: KeyAction.cascade)();

  TextColumn get day => text().map(const DayConverter())();

  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();

  IntColumn get count => integer().withDefault(const Constant(0))();

  TextColumn get doneChecklistItemIds =>
      text().map(const IdSetConverter())();

  BoolColumn get isSlip => boolean().withDefault(const Constant(false))();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{habitId, day};
}

/// A text, photo or voice note attached to a habit on a day.
@DataClassName('NoteRow')
class Notes extends Table {
  TextColumn get id => text()();

  TextColumn get habitId =>
      text().references(Habits, #id, onDelete: KeyAction.cascade)();

  TextColumn get day => text().map(const DayConverter())();

  /// `text`, `photo` or `audio`. Kept as a string so a future note kind does
  /// not require a migration of every row.
  TextColumn get kind => text()();

  /// Rich text as a Quill delta, or the caption for a media note.
  TextColumn get body => text().nullable()();

  /// Relative path inside the app's documents directory — never an absolute
  /// path, which breaks as soon as the app is reinstalled.
  TextColumn get mediaPath => text().nullable()();

  IntColumn get mediaDurationMs => integer().nullable()();

  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// A user-defined grouping for habits.
@DataClassName('CategoryRow')
class Categories extends Table {
  TextColumn get id => text()();

  TextColumn get name => text().withLength(min: 1, max: 80)();

  RealColumn get hue => real()();

  IntColumn get sortIndex => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// What kind of thing happened, for the timeline feed.
///
/// The feed is stored rather than derived: "unlocked a 7 day streak" cannot be
/// reconstructed from completion rows after the fact, because it depends on the
/// state of the streak at that moment.
enum TimelineEventKind {
  taskStarted,
  taskCompleted,
  streakUnlocked,
  slipMarked,
  noteAdded,
}

/// One row in a habit's timeline.
@DataClassName('TimelineEventRow')
class TimelineEvents extends Table {
  TextColumn get id => text()();

  TextColumn get habitId =>
      text().references(Habits, #id, onDelete: KeyAction.cascade)();

  TextColumn get day => text().map(const DayConverter())();

  /// [TimelineEventKind] by name.
  TextColumn get kind => text()();

  /// The note id, achievement slug or other row this event points at.
  TextColumn get referenceId => text().nullable()();

  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// A badge earned by a specific habit.
///
/// Keyed by habit as well as slug: two habits can each earn `streak_7`, and the
/// timeline has to know which one.
@DataClassName('AchievementUnlockRow')
class AchievementUnlocks extends Table {
  TextColumn get habitId =>
      text().references(Habits, #id, onDelete: KeyAction.cascade)();

  TextColumn get slug => text()();

  TextColumn get unlockedOn => text().map(const DayConverter())();

  /// Null until the celebration has been shown, so a badge is never celebrated
  /// twice.
  TextColumn get seenOn => text().map(const DayConverter()).nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{habitId, slug};
}

/// Single-row settings, stored as typed key/value pairs.
@DataClassName('SettingRow')
class Settings extends Table {
  TextColumn get key => text()();

  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{key};
}
