import 'package:flutter/foundation.dart' show debugPrint;
import 'package:home_widget/home_widget.dart';

import '../../domain/domain.dart';

/// Pushes today's habits to the home-screen widget.
///
/// The widget renders what this writes, and this writes what the app already computed
/// — so the widget cannot claim a habit is due when the list says otherwise. There is
/// no native query: a second source of truth for "what is due today" is exactly the
/// kind of thing that drifts.
final class HabitWidgetService {
  static const String _androidProvider = 'HabitWidgetProvider';
  static const String _iOSWidget = 'HabitWidget';

  /// How many habits the widget shows. Matches the slots laid out in the RemoteViews
  /// file; more than five is unreadable at widget size.
  static const int capacity = 5;

  Future<void> update({required DayAgenda agenda}) async {
    try {
      if (agenda.entries.isEmpty) {
        await HomeWidget.saveWidgetData<String>(_key('title'), '');
      } else {
        await HomeWidget.saveWidgetData<String>(
          _key('title'),
          titleFor(agenda),
        );
      }

      final List<HabitDayEntry> shown = orderedForWidget(
        agenda,
      ).take(capacity).toList();
      for (int index = 1; index <= capacity; index++) {
        final bool hasEntry = index <= shown.length;
        await HomeWidget.saveWidgetData<String>(
          _key('habit_${index}_name'),
          hasEntry ? shown[index - 1].habit.title : '',
        );
        await HomeWidget.saveWidgetData<bool>(
          _key('habit_${index}_done'),
          hasEntry && shown[index - 1].isSatisfied,
        );
      }

      await HomeWidget.updateWidget(
        androidName: _androidProvider,
        iOSName: _iOSWidget,
      );
    } on Object catch (error) {
      // A widget that fails to refresh must never break the app.
      debugPrint('WIDGET_UPDATE_FAILED: $error');
    }
  }

  /// Outstanding habits first, so the widget answers "what is left" before "what is
  /// done" when there are more habits than slots.
  /// Public so the ordering rule can be tested without a platform channel.
  static List<HabitDayEntry> orderedForWidget(DayAgenda agenda) {
    final List<HabitDayEntry> pending = agenda.pending;
    final List<HabitDayEntry> rest = agenda.entries
        .where((HabitDayEntry entry) => !entry.needsAttention)
        .toList(growable: false);
    return <HabitDayEntry>[...pending, ...rest];
  }

  /// The line above the rows.
  static String titleFor(DayAgenda agenda) {
    final int done = agenda.completedToday;
    final int counted = agenda.countedToday;
    if (counted == 0) {
      return 'Nothing due';
    }
    return '$done of $counted done';
  }

  /// home_widget stores into one SharedPreferences file, so keys are namespaced to
  /// avoid a collision with any future widget.
  static String _key(String suffix) => 'widget_$suffix';
}
