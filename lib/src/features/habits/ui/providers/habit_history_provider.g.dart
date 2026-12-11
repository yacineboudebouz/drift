// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'habit_history_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The active habits, as a stream.
///
/// Its own provider, and **not** chained into [habitHistoryProvider] with `asyncExpand`: that
/// operator queues each outer event until the inner stream completes, and a Drift `watch()` never
/// completes — so archiving a habit would silently never reach the UI. Watching it from
/// [habitHistoryProvider] lets Riverpod cancel and replace the log subscription properly.

@ProviderFor(activeHabits)
final activeHabitsProvider = ActiveHabitsProvider._();

/// The active habits, as a stream.
///
/// Its own provider, and **not** chained into [habitHistoryProvider] with `asyncExpand`: that
/// operator queues each outer event until the inner stream completes, and a Drift `watch()` never
/// completes — so archiving a habit would silently never reach the UI. Watching it from
/// [habitHistoryProvider] lets Riverpod cancel and replace the log subscription properly.

final class ActiveHabitsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Habit>>,
          List<Habit>,
          Stream<List<Habit>>
        >
    with $FutureModifier<List<Habit>>, $StreamProvider<List<Habit>> {
  /// The active habits, as a stream.
  ///
  /// Its own provider, and **not** chained into [habitHistoryProvider] with `asyncExpand`: that
  /// operator queues each outer event until the inner stream completes, and a Drift `watch()` never
  /// completes — so archiving a habit would silently never reach the UI. Watching it from
  /// [habitHistoryProvider] lets Riverpod cancel and replace the log subscription properly.
  ActiveHabitsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'activeHabitsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$activeHabitsHash();

  @$internal
  @override
  $StreamProviderElement<List<Habit>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<Habit>> create(Ref ref) {
    return activeHabits(ref);
  }
}

String _$activeHabitsHash() => r'6dabb2752210a1cb5089b3dcae28bf31963964e5';

@ProviderFor(habitHistory)
final habitHistoryProvider = HabitHistoryProvider._();

final class HabitHistoryProvider
    extends
        $FunctionalProvider<
          AsyncValue<HabitHistory>,
          HabitHistory,
          Stream<HabitHistory>
        >
    with $FutureModifier<HabitHistory>, $StreamProvider<HabitHistory> {
  HabitHistoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'habitHistoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$habitHistoryHash();

  @$internal
  @override
  $StreamProviderElement<HabitHistory> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<HabitHistory> create(Ref ref) {
    return habitHistory(ref);
  }
}

String _$habitHistoryHash() => r'd8f4957ccd479e74d0f7169243388627b609da03';
