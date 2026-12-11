// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'day_agenda_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The active habits, as a stream.
///
/// Split out on purpose. The agenda needs the habit list *and* a log stream that
/// depends on it, and the naive way to chain two streams is `asyncExpand` — which
/// **queues** each outer event until the current inner stream completes. A drift
/// `watch()` stream never completes, so the second event is never read: archiving a
/// habit persisted but the home screen never heard about it, and only a restart
/// showed the truth.
///
/// Letting Riverpod do the switching instead — watch this, return a fresh stream
/// from the dependent query — cancels the old subscription properly.

@ProviderFor(activeHabits)
final activeHabitsProvider = ActiveHabitsProvider._();

/// The active habits, as a stream.
///
/// Split out on purpose. The agenda needs the habit list *and* a log stream that
/// depends on it, and the naive way to chain two streams is `asyncExpand` — which
/// **queues** each outer event until the current inner stream completes. A drift
/// `watch()` stream never completes, so the second event is never read: archiving a
/// habit persisted but the home screen never heard about it, and only a restart
/// showed the truth.
///
/// Letting Riverpod do the switching instead — watch this, return a fresh stream
/// from the dependent query — cancels the old subscription properly.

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
  /// Split out on purpose. The agenda needs the habit list *and* a log stream that
  /// depends on it, and the naive way to chain two streams is `asyncExpand` — which
  /// **queues** each outer event until the current inner stream completes. A drift
  /// `watch()` stream never completes, so the second event is never read: archiving a
  /// habit persisted but the home screen never heard about it, and only a restart
  /// showed the truth.
  ///
  /// Letting Riverpod do the switching instead — watch this, return a fresh stream
  /// from the dependent query — cancels the old subscription properly.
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

/// The home screen's data, as one stream.
///
/// One subscription rather than one per habit: the list, every habit's history and
/// the selected day are read once, and any write re-emits. That is what removes the
/// usual "refresh after action" bug class — the screen follows the database instead
/// of chasing it.

@ProviderFor(dayAgenda)
final dayAgendaProvider = DayAgendaProvider._();

/// The home screen's data, as one stream.
///
/// One subscription rather than one per habit: the list, every habit's history and
/// the selected day are read once, and any write re-emits. That is what removes the
/// usual "refresh after action" bug class — the screen follows the database instead
/// of chasing it.

final class DayAgendaProvider
    extends
        $FunctionalProvider<AsyncValue<DayAgenda>, DayAgenda, Stream<DayAgenda>>
    with $FutureModifier<DayAgenda>, $StreamProvider<DayAgenda> {
  /// The home screen's data, as one stream.
  ///
  /// One subscription rather than one per habit: the list, every habit's history and
  /// the selected day are read once, and any write re-emits. That is what removes the
  /// usual "refresh after action" bug class — the screen follows the database instead
  /// of chasing it.
  DayAgendaProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'dayAgendaProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$dayAgendaHash();

  @$internal
  @override
  $StreamProviderElement<DayAgenda> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<DayAgenda> create(Ref ref) {
    return dayAgenda(ref);
  }
}

String _$dayAgendaHash() => r'fca8e6d949240e06e3a4a88c0851c484aac123f1';

/// The habits the list is currently showing.
///
/// Filtering lives here rather than in the widget so the "Due (3)" count and the
/// rows it describes can never disagree — both come from the same list.

@ProviderFor(visibleEntries)
final visibleEntriesProvider = VisibleEntriesProvider._();

/// The habits the list is currently showing.
///
/// Filtering lives here rather than in the widget so the "Due (3)" count and the
/// rows it describes can never disagree — both come from the same list.

final class VisibleEntriesProvider
    extends
        $FunctionalProvider<
          List<HabitDayEntry>,
          List<HabitDayEntry>,
          List<HabitDayEntry>
        >
    with $Provider<List<HabitDayEntry>> {
  /// The habits the list is currently showing.
  ///
  /// Filtering lives here rather than in the widget so the "Due (3)" count and the
  /// rows it describes can never disagree — both come from the same list.
  VisibleEntriesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'visibleEntriesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$visibleEntriesHash();

  @$internal
  @override
  $ProviderElement<List<HabitDayEntry>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  List<HabitDayEntry> create(Ref ref) {
    return visibleEntries(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<HabitDayEntry> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<HabitDayEntry>>(value),
    );
  }
}

String _$visibleEntriesHash() => r'096dfdebeacdc3fa0ffab6827e17ebe9701a12cf';

/// How many entries the "Due" filter would show, for its badge.

@ProviderFor(dueCount)
final dueCountProvider = DueCountProvider._();

/// How many entries the "Due" filter would show, for its badge.

final class DueCountProvider extends $FunctionalProvider<int, int, int>
    with $Provider<int> {
  /// How many entries the "Due" filter would show, for its badge.
  DueCountProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'dueCountProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$dueCountHash();

  @$internal
  @override
  $ProviderElement<int> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  int create(Ref ref) {
    return dueCount(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$dueCountHash() => r'8a223f9b64946b0eb3f65cbbaf65854c06937990';
