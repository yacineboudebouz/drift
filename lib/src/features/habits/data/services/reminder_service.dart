import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/services.dart' show MissingPluginException;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../../../shared/content/app_strings.dart';
import '../../domain/domain.dart';

/// Owns the device's scheduled reminders.
///
/// Lives in the habits feature's data layer, not in `shared/`: it schedules habits,
/// knows about `Habit`, and has no business being importable by anything else.
///
/// One reminder per habit per day, repeating. That is the whole model — no queue, no
/// calendar, no per-weekday variation — because a habit tracker's reminder is "same
/// time, every day" and anything richer belongs in the habit's own schedule, not in
/// the notification system.
final class ReminderService {
  ReminderService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _isReady = false;

  /// Set when the platform has no notification implementation at all — a stale
  /// build, or a platform the plugin does not cover.
  ///
  /// Once this is true the service stays quiet: every entry point returns rather
  /// than throwing into a UI callback. A missing plugin is a condition to report,
  /// not an exception to leak.
  bool _isUnavailable = false;

  /// Whether reminders can actually be scheduled here.
  bool get isAvailable => _isReady && !_isUnavailable;

  /// One channel, because there is one kind of notification. A second channel would
  /// only matter if the user could tune them separately, and they cannot.
  static const String _channelId = 'habit_reminders';

  /// Prepares the plugin and the timezone database.
  ///
  /// Called lazily rather than at startup: a boot sequence that awaits the platform
  /// before the first frame turns a recoverable failure into a white screen.
  Future<void> ensureReady() async {
    if (_isReady || _isUnavailable) {
      return;
    }
    try {
      tzdata.initializeTimeZones();
      try {
        final TimezoneInfo info = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(info.identifier));
      } on Object {
        // An unrecognised zone name must not stop reminders existing. UTC is wrong
        // by hours rather than absent, and the next launch usually resolves it.
        tz.setLocalLocation(tz.getLocation('UTC'));
      }

      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      _isReady = true;
    } on MissingPluginException catch (error) {
      // Almost always a stale native build: `flutter pub add` changed only Dart, so
      // Gradle has not registered the plugin yet. A full rebuild fixes it; until
      // then the app has to keep working without reminders.
      _isUnavailable = true;
      debugPrint('REMINDERS_UNAVAILABLE (stale native build?): $error');
    } on Object catch (error) {
      _isUnavailable = true;
      debugPrint('REMINDER_INIT_FAILED: $error');
    }
  }

  /// Asks for the two permissions a daily reminder actually needs.
  ///
  /// Returns false when the user said no, so the caller can keep the toggle off and
  /// say why — a switch that silently does nothing is worse than a refusal.
  Future<bool> ensurePermissions() async {
    await ensureReady();
    if (!isAvailable) {
      return false;
    }
    final IOSFlutterLocalNotificationsPlugin? ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      // iOS has no exact-alarm equivalent: a reminder repeats at a wall-clock time and
      // the system decides when to deliver it.
      return await ios.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    }

    final AndroidFlutterLocalNotificationsPlugin? android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) {
      // Neither platform implementation: there is nothing to request, and claiming
      // success would put a toggle in front of a reminder that can never fire.
      return false;
    }
    final bool granted =
        await android.requestNotificationsPermission() ?? false;
    if (!granted) {
      return false;
    }
    // Exact alarms are a separate, user-grantable permission on Android 13+. A
    // reminder a few minutes late is still useful, so a refusal here is not fatal.
    await android.requestExactAlarmsPermission();
    return true;
  }

  /// Brings the device's schedule in line with [habits].
  ///
  /// Cancel-all then re-add, rather than diffing. There are tens of habits at most,
  /// the whole pass is a handful of milliseconds, and a diff would be a state machine
  /// that can drift out of sync — with a user-visible cost only when it does.
  Future<void> syncAll(List<Habit> habits) async {
    await ensureReady();
    if (!isAvailable) {
      return;
    }
    await _plugin.cancelAll();
    for (final Habit habit in habits) {
      final int? minute = habit.reminderMinuteOfDay;
      if (minute == null || habit.isArchived) {
        continue;
      }
      await _schedule(habit, minute);
    }
  }

  Future<void> cancel(String habitId) async {
    await ensureReady();
    if (!isAvailable) {
      return;
    }
    await _plugin.cancel(id: notificationIdOf(habitId));
  }

  /// A stable notification id for a habit.
  ///
  /// FNV-1a over the id, masked to a positive 31-bit int. The plugin needs an int
  /// and habits are identified by UUID strings; this keeps the mapping deterministic
  /// across launches so a reminder can be replaced rather than duplicated.
  static int notificationIdOf(String habitId) {
    int hash = 0x811c9dc5;
    for (final int unit in habitId.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    // Zero is a legal id, but returning it for every empty-ish input is not.
    return hash == 0 ? 1 : hash;
  }

  Future<void> _schedule(Habit habit, int minuteOfDay) async {
    final DateTime next = ReminderRules.nextOccurrence(
      minuteOfDay: minuteOfDay,
      now: DateTime.now(),
    );

    await _plugin.zonedSchedule(
      id: notificationIdOf(habit.id),
      scheduledDate: tz.TZDateTime(
        tz.local,
        next.year,
        next.month,
        next.day,
        next.hour,
        next.minute,
      ),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          AppStrings.reminderChannelName,
          channelDescription: AppStrings.reminderChannelDescription,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      title: habit.title,
      body: AppStrings.reminderBody,
      payload: habit.id,
      // Daily at this clock time, which is what makes one scheduling call enough.
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }
}
