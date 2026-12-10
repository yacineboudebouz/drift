import 'package:drift/native.dart';
import 'package:drift_app/src/shared/services/database/app_database.dart';
import 'package:drift_app/src/shared/services/settings/settings_repository.dart';
import 'package:flutter_test/flutter_test.dart';

/// Settings against a real in-memory database.
void main() {
  late AppDatabase db;
  late SettingsRepository settings;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    settings = SettingsRepository(db);
  });

  tearDown(() => db.close());

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 30));

  test('an empty database reads as empty, not as an error', () async {
    expect(await settings.readAll(), isEmpty);
    expect(await settings.read(SettingsKeys.themeMode), isNull);
  });

  test('a written value comes back', () async {
    await settings.put(SettingsKeys.themeMode, 'light');
    expect(await settings.read(SettingsKeys.themeMode), 'light');
  });

  test('writing twice replaces rather than duplicating', () async {
    await settings.put(SettingsKeys.themeMode, 'light');
    await settings.put(SettingsKeys.themeMode, 'system');

    expect(await settings.read(SettingsKeys.themeMode), 'system');
    expect(await settings.readAll(), hasLength(1));
  });

  test('removing falls back to absent', () async {
    await settings.put(SettingsKeys.themeMode, 'light');
    await settings.remove(SettingsKeys.themeMode);
    expect(await settings.read(SettingsKeys.themeMode), isNull);
  });

  test('watchAll re-emits when a setting changes', () async {
    final List<Map<String, String>> emitted = <Map<String, String>>[];
    final subscription = settings.watchAll().listen(emitted.add);
    addTearDown(subscription.cancel);

    await settle();
    expect(emitted.last, isEmpty);

    await settings.put(SettingsKeys.themeMode, 'light');
    await settle();
    expect(emitted.last[SettingsKeys.themeMode], 'light');

    await settings.put(SettingsKeys.themeMode, 'dark');
    await settle();
    expect(emitted.last[SettingsKeys.themeMode], 'dark');
  });

  test('keys do not collide', () async {
    await settings.put(SettingsKeys.themeMode, 'light');
    await settings.put('something_else', 'value');
    expect(await settings.readAll(), hasLength(2));
    expect(await settings.read(SettingsKeys.themeMode), 'light');
  });

  test('an empty value is stored, not treated as absent', () async {
    await settings.put('probe', '');
    expect(await settings.read('probe'), '');
  });
}
