import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/providers/habit_repository_providers.dart';
import '../../domain/domain.dart';

part 'archive_provider.g.dart';

/// Habits that have been put away, most recently created first.
///
/// Archive is not delete: the history stays, the streaks stay, and the habit can
/// come back. That only means something if there is a way to find it again, which
/// is what this exists for.
@riverpod
Stream<List<Habit>> archivedHabits(Ref ref) =>
    ref.watch(habitRepositoryProvider).watchArchived();
