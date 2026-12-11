import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../services/habit_widget_service.dart';

part 'habit_widget_providers.g.dart';

/// Pushes today's habits to the home-screen widget.
@Riverpod(keepAlive: true)
HabitWidgetService habitWidgetService(Ref ref) => HabitWidgetService();
