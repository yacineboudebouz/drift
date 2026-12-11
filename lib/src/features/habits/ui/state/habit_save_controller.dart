import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:uuid/uuid.dart';

import '../../../../providers/today_provider.dart';
import '../../data/repositories/habit_repository.dart';
import '../../data/providers/habit_repository_providers.dart';
import '../../domain/domain.dart';
import './habit_editor_holder.dart';
import './habit_editor_state.dart';

part 'habit_save_controller.g.dart';

/// Creates a habit from the editor form.
///
/// One operation, one `AsyncValue`. Returns a bool so the screen knows whether to
/// close, and publishes the failure into state so the button can show it. It does
/// not touch the agenda afterwards: the habit stream reports the insert and the
/// list follows.
@riverpod
class HabitSaveController extends _$HabitSaveController {
  static const Uuid _uuid = Uuid();

  @override
  FutureOr<void> build() => null;

  /// Saves the form. Returns true when the habit was written.
  Future<bool> save() async {
    if (state.isLoading) {
      return false;
    }

    final HabitEditorState form = ref.read(habitEditorHolderProvider);
    if (!form.isValid) {
      // Make the errors visible rather than failing silently on a disabled
      // button the user cannot explain.
      ref.read(habitEditorHolderProvider.notifier).revealValidation();
      return false;
    }

    state = const AsyncValue<void>.loading();
    try {
      final String? editingId = form.editingHabitId;
      final Habit habit = form.toHabit(
        // An edit updates the same row and keeps its original start day, so the
        // streaks and score computed from that history do not shift.
        id: editingId ?? _uuid.v4(),
        // The form's own start day wins; an edit keeps the habit's existing one.
        startDay:
            form.startDay ??
            form.editingStartDay ??
            ref.read(todayProvider),
      );
      final HabitRepository repository = ref.read(habitRepositoryProvider);
      if (editingId == null) {
        await repository.create(habit);
      } else {
        await repository.update(habit);
      }
      if (!ref.mounted) {
        return true;
      }
      state = const AsyncValue<void>.data(null);
      return true;
    } on Object catch (error, stackTrace) {
      if (!ref.mounted) {
        return false;
      }
      state = AsyncValue<void>.error(error, stackTrace);
      return false;
    }
  }
}
