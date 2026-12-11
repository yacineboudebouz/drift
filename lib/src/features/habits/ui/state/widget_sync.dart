import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers/habit_widget_providers.dart';
import '../../data/services/habit_widget_service.dart';
import '../../domain/domain.dart';
import '../providers/day_agenda_provider.dart';

/// Keeps the home-screen widget in step with the app.
///
/// Watches the same agenda the list renders, so the widget and the list can never
/// disagree — archiving a habit removes it from both without anyone remembering to
/// refresh the widget.
class WidgetSync extends ConsumerWidget {
  const WidgetSync({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<AsyncValue<DayAgenda>>(dayAgendaProvider, (
      AsyncValue<DayAgenda>? previous,
      AsyncValue<DayAgenda> next,
    ) {
      final DayAgenda? agenda = next.value;
      if (agenda == null) {
        return;
      }
      final HabitWidgetService service = ref.read(habitWidgetServiceProvider);
      service.update(agenda: agenda);
    });

    return child;
  }
}
