import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers/reminder_providers.dart';
import '../../data/services/reminder_service.dart';
import '../../domain/domain.dart';
import '../providers/habit_history_provider.dart';

/// Keeps the device's scheduled reminders in step with the habits.
///
/// A widget rather than a call at every write site, because every write site is a
/// place to forget. It watches the same stream the home screen renders, so the
/// schedule can never disagree with the list.
///
/// Wrapped around the app once, above the navigator, so it stays alive no matter
/// which screen is open — archiving from the detail screen has to cancel that
/// habit's reminder too.
class ReminderSync extends ConsumerWidget {
  const ReminderSync({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<AsyncValue<List<Habit>>>(activeHabitsProvider, (
      AsyncValue<List<Habit>>? previous,
      AsyncValue<List<Habit>> next,
    ) {
      final List<Habit>? habits = next.value;
      if (habits == null) {
        return;
      }
      // Fire and forget: scheduling is not something the UI should wait on, and a
      // failure here must not break rendering the list.
      final ReminderService service = ref.read(reminderServiceProvider);
      service.syncAll(habits).catchError((Object error) {
        debugPrint('REMINDER_SYNC_FAILED: $error');
      });
      // No `fireImmediately` needed: the first value arriving is already a change
      // from the provider's loading state, so this fires on startup as well as on
      // every later edit.
    });

    return child;
  }
}
