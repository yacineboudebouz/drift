import 'dart:convert';

import '../../models/day.dart';
import '../database/app_database.dart';

/// Encodes the database as JSON, column for column.
///
/// Not the domain models: those are missing `sortIndex` and `createdAt`, which a
/// backup would silently lose — every habit would come back in arbitrary order with
/// today's creation date. Not `HabitRow.toJson` either: that needs a
/// `ValueSerializer` to handle the `Day` converter, and a file the user keeps should
/// not depend on generated code.
///
/// So this is deliberately dumb: every column, by name, as stored. Restoring is the
/// same thing in reverse. It costs a little duplication and buys a format that a
/// future schema change cannot quietly break.
abstract final class BackupCodec {
  static const String format = 'drift-backup';

  /// Bumped when the *shape of this file* changes, not when the schema does.
  static const int version = 1;

  static String encode(BackupSnapshot snapshot) => const JsonEncoder.withIndent(
    '  ',
  ).convert(<String, Object?>{
    'format': format,
    'version': version,
    'exportedAt': DateTime.now().toIso8601String(),
    'habits': snapshot.habits.map(habitToJson).toList(),
    'dayLogs': snapshot.dayLogs.map(dayLogToJson).toList(),
    'notes': snapshot.notes.map(noteToJson).toList(),
    'categories': snapshot.categories.map(categoryToJson).toList(),
    'settings': snapshot.settings.map(settingToJson).toList(),
  });

  /// Parses a backup, or throws [CorruptBackup] naming what is wrong.
  ///
  /// Loud on purpose: a half-read backup that is restored as "mostly empty" is how a
  /// user loses the rest of their history without noticing.
  static BackupSnapshot decode(String source) {
    final Object? parsed;
    try {
      parsed = jsonDecode(source);
    } on FormatException catch (error) {
      throw CorruptBackup('not valid JSON: ${error.message}');
    }
    if (parsed is! Map<String, Object?>) {
      throw const CorruptBackup('not a backup file');
    }
    if (parsed['format'] != format) {
      throw CorruptBackup('wrong format: ${parsed['format']}');
    }
    final int declared = parsed['version'] as int? ?? 0;
    if (declared > version) {
      throw CorruptBackup(
        'made by a newer version of Drift (backup $declared, this app reads $version)',
      );
    }

    return BackupSnapshot(
      habits: _list(parsed, 'habits').map(habitFromJson).toList(),
      dayLogs: _list(parsed, 'dayLogs').map(dayLogFromJson).toList(),
      notes: _list(parsed, 'notes').map(noteFromJson).toList(),
      categories: _list(parsed, 'categories').map(categoryFromJson).toList(),
      settings: _list(parsed, 'settings').map(settingFromJson).toList(),
    );
  }

  // ── encode ────────────────────────────────────────────────────────────────

  static Map<String, Object?> habitToJson(HabitRow row) => <String, Object?>{
    'id': row.id,
    'title': row.title,
    'description': row.description,
    'type': row.type,
    'tracking': row.tracking,
    'frequency': row.frequency,
    'weekdays': row.weekdays,
    'monthDays': row.monthDays,
    'quotaTarget': row.quotaTarget,
    'quotaUnit': row.quotaUnit,
    'hue': row.hue,
    'iconIndex': row.iconIndex,
    'categoryId': row.categoryId,
    'reminderMinuteOfDay': row.reminderMinuteOfDay,
    'startDay': row.startDay.toIso8601(),
    'countGoal': row.countGoal,
    'countUnit': row.countUnit,
    'countStep': row.countStep,
    'checklistItemIds': row.checklistItemIds,
    'isArchived': row.isArchived,
    'showStreaksOnTimeline': row.showStreaksOnTimeline,
    'sortIndex': row.sortIndex,
    'createdAt': row.createdAt.toIso8601String(),
  };

  static Map<String, Object?> dayLogToJson(DayLogRow row) => <String, Object?>{
    'habitId': row.habitId,
    'day': row.day.toIso8601(),
    'isCompleted': row.isCompleted,
    'count': row.count,
    'doneChecklistItemIds': row.doneChecklistItemIds.toList(),
    'isSlip': row.isSlip,
    'updatedAt': row.updatedAt.toIso8601String(),
  };

  static Map<String, Object?> noteToJson(NoteRow row) => <String, Object?>{
    'id': row.id,
    'habitId': row.habitId,
    'day': row.day.toIso8601(),
    'kind': row.kind,
    'body': row.body,
    'mediaPath': row.mediaPath,
    'mediaDurationMs': row.mediaDurationMs,
    'createdAt': row.createdAt.toIso8601String(),
  };

  static Map<String, Object?> categoryToJson(CategoryRow row) => <String, Object?>{
    'id': row.id,
    'name': row.name,
    'hue': row.hue,
    'sortIndex': row.sortIndex,
  };

  static Map<String, Object?> settingToJson(SettingRow row) => <String, Object?>{
    'key': row.key,
    'value': row.value,
  };

  // ── decode ────────────────────────────────────────────────────────────────

  static HabitRow habitFromJson(Map<String, Object?> json) => HabitRow(
    id: _string(json, 'id'),
    title: _string(json, 'title'),
    description: _string(json, 'description'),
    type: _string(json, 'type'),
    tracking: _string(json, 'tracking'),
    frequency: _string(json, 'frequency'),
    weekdays: json['weekdays'] as String?,
    monthDays: json['monthDays'] as String?,
    quotaTarget: json['quotaTarget'] as int?,
    quotaUnit: json['quotaUnit'] as String?,
    hue: (json['hue'] as num).toDouble(),
    iconIndex: json['iconIndex'] as int? ?? 0,
    categoryId: json['categoryId'] as String?,
    reminderMinuteOfDay: json['reminderMinuteOfDay'] as int?,
    startDay: _day(json, 'startDay'),
    countGoal: json['countGoal'] as int?,
    countUnit: json['countUnit'] as String? ?? '',
    countStep: json['countStep'] as int? ?? 1,
    checklistItemIds: _strings(json, 'checklistItemIds'),
    isArchived: json['isArchived'] as bool? ?? false,
    showStreaksOnTimeline: json['showStreaksOnTimeline'] as bool? ?? true,
    sortIndex: json['sortIndex'] as int? ?? 0,
    createdAt: _date(json, 'createdAt'),
  );

  static DayLogRow dayLogFromJson(Map<String, Object?> json) => DayLogRow(
    habitId: _string(json, 'habitId'),
    day: _day(json, 'day'),
    isCompleted: json['isCompleted'] as bool? ?? false,
    count: json['count'] as int? ?? 0,
    doneChecklistItemIds: _strings(json, 'doneChecklistItemIds').toSet(),
    isSlip: json['isSlip'] as bool? ?? false,
    updatedAt: _date(json, 'updatedAt'),
  );

  static NoteRow noteFromJson(Map<String, Object?> json) => NoteRow(
    id: _string(json, 'id'),
    habitId: _string(json, 'habitId'),
    day: _day(json, 'day'),
    kind: _string(json, 'kind'),
    body: json['body'] as String?,
    mediaPath: json['mediaPath'] as String?,
    mediaDurationMs: json['mediaDurationMs'] as int?,
    createdAt: _date(json, 'createdAt'),
  );

  static CategoryRow categoryFromJson(Map<String, Object?> json) => CategoryRow(
    id: _string(json, 'id'),
    name: _string(json, 'name'),
    hue: (json['hue'] as num).toDouble(),
    sortIndex: json['sortIndex'] as int? ?? 0,
  );

  static SettingRow settingFromJson(Map<String, Object?> json) => SettingRow(
    key: _string(json, 'key'),
    value: _string(json, 'value'),
  );

  // ── validation ────────────────────────────────────────────────────────────

  static List<Map<String, Object?>> _list(
    Map<String, Object?> json,
    String key,
  ) {
    final Object? value = json[key];
    if (value == null) {
      return const <Map<String, Object?>>[];
    }
    if (value is! List) {
      throw CorruptBackup('"$key" is not a list');
    }
    return value.map((Object? entry) {
      if (entry is! Map<String, Object?>) {
        throw CorruptBackup('"$key" contains a non-object entry');
      }
      return entry;
    }).toList();
  }

  static String _string(Map<String, Object?> json, String key) {
    final Object? value = json[key];
    if (value is! String) {
      throw CorruptBackup('missing or invalid "$key"');
    }
    return value;
  }

  static List<String> _strings(Map<String, Object?> json, String key) {
    final Object? value = json[key];
    if (value == null) {
      return const <String>[];
    }
    if (value is! List) {
      throw CorruptBackup('"$key" is not a list');
    }
    return value.map((Object? entry) => '$entry').toList();
  }

  static Day _day(Map<String, Object?> json, String key) {
    try {
      return Day.parse(_string(json, key));
    } on FormatException {
      throw CorruptBackup('"$key" is not a date');
    }
  }

  static DateTime _date(Map<String, Object?> json, String key) {
    final DateTime? parsed = DateTime.tryParse(_string(json, key));
    if (parsed == null) {
      throw CorruptBackup('"$key" is not a timestamp');
    }
    return parsed;
  }
}

/// Everything in the database, as rows.
final class BackupSnapshot {
  const BackupSnapshot({
    required this.habits,
    required this.dayLogs,
    required this.notes,
    required this.categories,
    required this.settings,
  });

  final List<HabitRow> habits;
  final List<DayLogRow> dayLogs;
  final List<NoteRow> notes;
  final List<CategoryRow> categories;
  final List<SettingRow> settings;

  int get rowCount =>
      habits.length +
      dayLogs.length +
      notes.length +
      categories.length +
      settings.length;

  bool get isEmpty => rowCount == 0;
}

/// A backup that cannot be read.
final class CorruptBackup implements Exception {
  const CorruptBackup(this.reason);

  final String reason;

  @override
  String toString() => 'CorruptBackup: $reason';
}
