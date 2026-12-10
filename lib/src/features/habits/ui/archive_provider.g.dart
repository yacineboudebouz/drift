// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'archive_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Habits that have been put away, most recently created first.
///
/// Archive is not delete: the history stays, the streaks stay, and the habit can
/// come back. That only means something if there is a way to find it again, which
/// is what this exists for.

@ProviderFor(archivedHabits)
final archivedHabitsProvider = ArchivedHabitsProvider._();

/// Habits that have been put away, most recently created first.
///
/// Archive is not delete: the history stays, the streaks stay, and the habit can
/// come back. That only means something if there is a way to find it again, which
/// is what this exists for.

final class ArchivedHabitsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Habit>>,
          List<Habit>,
          Stream<List<Habit>>
        >
    with $FutureModifier<List<Habit>>, $StreamProvider<List<Habit>> {
  /// Habits that have been put away, most recently created first.
  ///
  /// Archive is not delete: the history stays, the streaks stay, and the habit can
  /// come back. That only means something if there is a way to find it again, which
  /// is what this exists for.
  ArchivedHabitsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'archivedHabitsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$archivedHabitsHash();

  @$internal
  @override
  $StreamProviderElement<List<Habit>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<Habit>> create(Ref ref) {
    return archivedHabits(ref);
  }
}

String _$archivedHabitsHash() => r'35241cd5ffd834552ff461b1c88702c914d690de';
