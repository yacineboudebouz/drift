import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../services/reminder_service.dart';

part 'reminder_providers.g.dart';

/// The one reminder service for the app.
///
/// Keep-alive so the notification plugin is initialised once. Re-creating it would
/// re-initialise the platform channel and re-read the timezone database for no
/// benefit.
@Riverpod(keepAlive: true)
ReminderService reminderService(Ref ref) => ReminderService();
