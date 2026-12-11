import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../providers/database_provider.dart';
import '../repositories/habit_repository.dart';

part 'habit_repository_providers.g.dart';

/// Access to habits.
///
/// Deliberately not keep-alive: a repository holds no state of its own, only a
/// reference to the database, so rebuilding it costs nothing and leaving it
/// alive forever would just be a leak with good manners.
@riverpod
HabitRepository habitRepository(Ref ref) =>
    HabitRepository(ref.watch(appDatabaseProvider));

/// Access to per-day records.
@riverpod
DayLogRepository dayLogRepository(Ref ref) =>
    DayLogRepository(ref.watch(appDatabaseProvider));
