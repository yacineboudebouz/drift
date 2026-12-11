import 'package:drift/drift.dart' show Value;

import '../database/app_database.dart';

/// Typed keys for the settings table.
///
/// Constants, not raw strings at call sites: a typo in a settings key is a silently
/// lost preference, which is the kind of bug nobody reports and nobody can reproduce.
abstract final class SettingsKeys {
  static const String themeMode = 'theme_mode';
  static const String language = 'language';
}

/// Reads and writes the app's key/value preferences.
///
/// Deliberately untyped at this layer — one table, two columns, and the shape of each
/// preference belongs to whatever owns it (a controller, not the storage). Adding a
/// typed accessor here for every setting would be a second model to keep in sync.
final class SettingsRepository {
  SettingsRepository(this._db);

  final AppDatabase _db;

  /// Every setting, following later writes.
  Stream<Map<String, String>> watchAll() {
    final $SettingsTable table = _db.settings;
    final query = _db.select(table);
    return query.watch().map(
      (List<SettingRow> rows) => <String, String>{
        for (final SettingRow row in rows) row.key: row.value,
      },
    );
  }

  Future<Map<String, String>> readAll() async {
    final $SettingsTable table = _db.settings;
    final List<SettingRow> rows = await (_db.select(table)).get();
    return <String, String>{
      for (final SettingRow row in rows) row.key: row.value,
    };
  }

  Future<String?> read(String key) async {
    final $SettingsTable table = _db.settings;
    final query = _db.select(table)..where((t) => t.key.equals(key));
    final SettingRow? row = await query.getSingleOrNull();
    return row?.value;
  }

  /// Writes [value] for [key], replacing any existing value.
  Future<void> put(String key, String value) async {
    await _db
        .into(_db.settings)
        .insertOnConflictUpdate(
          SettingsCompanion(
            key: Value<String>(key),
            value: Value<String>(value),
          ),
        );
  }

  /// Forgets a setting, so the app falls back to its default.
  Future<void> remove(String key) async {
    final $SettingsTable table = _db.settings;
    final query = _db.delete(table)..where((t) => t.key.equals(key));
    await query.go();
  }
}
