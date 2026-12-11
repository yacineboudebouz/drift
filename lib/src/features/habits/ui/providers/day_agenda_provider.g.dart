// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'day_agenda_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The selected day, evaluated from history that is already loaded.
///
/// **Synchronous, and that is the point.** Switching days used to rebuild an async query, so
/// every tap showed a skeleton before the new day appeared. Here the history is loaded once by
/// [habitHistoryProvider] and re-evaluating a single day is pure arithmetic over data already in
/// memory — instant, with no loading state of its own.
///
/// Null means the history has not loaded yet; the screen shows its skeleton from
/// `habitHistoryProvider` rather than from here.

@ProviderFor(dayAgenda)
final dayAgendaProvider = DayAgendaProvider._();

/// The selected day, evaluated from history that is already loaded.
///
/// **Synchronous, and that is the point.** Switching days used to rebuild an async query, so
/// every tap showed a skeleton before the new day appeared. Here the history is loaded once by
/// [habitHistoryProvider] and re-evaluating a single day is pure arithmetic over data already in
/// memory — instant, with no loading state of its own.
///
/// Null means the history has not loaded yet; the screen shows its skeleton from
/// `habitHistoryProvider` rather than from here.

final class DayAgendaProvider
    extends $FunctionalProvider<DayAgenda?, DayAgenda?, DayAgenda?>
    with $Provider<DayAgenda?> {
  /// The selected day, evaluated from history that is already loaded.
  ///
  /// **Synchronous, and that is the point.** Switching days used to rebuild an async query, so
  /// every tap showed a skeleton before the new day appeared. Here the history is loaded once by
  /// [habitHistoryProvider] and re-evaluating a single day is pure arithmetic over data already in
  /// memory — instant, with no loading state of its own.
  ///
  /// Null means the history has not loaded yet; the screen shows its skeleton from
  /// `habitHistoryProvider` rather than from here.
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
  $ProviderElement<DayAgenda?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DayAgenda? create(Ref ref) {
    return dayAgenda(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DayAgenda? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DayAgenda?>(value),
    );
  }
}

String _$dayAgendaHash() => r'96fd963de554cfd92b10e8e0179923e6bb8e9381';

/// The habits the list is currently showing.
///
/// Filtering lives here rather than in the widget so the "Due (3)" count and the rows it
/// describes can never disagree — both come from the same list.

@ProviderFor(visibleEntries)
final visibleEntriesProvider = VisibleEntriesProvider._();

/// The habits the list is currently showing.
///
/// Filtering lives here rather than in the widget so the "Due (3)" count and the rows it
/// describes can never disagree — both come from the same list.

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
  /// Filtering lives here rather than in the widget so the "Due (3)" count and the rows it
  /// describes can never disagree — both come from the same list.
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

String _$visibleEntriesHash() => r'19b380169dea5cf0af77de9b872baf60271b4e9a';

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

String _$dueCountHash() => r'c90aca63b5c38091964f81a54df340b6ab6ffc9a';

/// The overall score for the selected day, for the header pill.

@ProviderFor(dayScore)
final dayScoreProvider = DayScoreProvider._();

/// The overall score for the selected day, for the header pill.

final class DayScoreProvider extends $FunctionalProvider<int?, int?, int?>
    with $Provider<int?> {
  /// The overall score for the selected day, for the header pill.
  DayScoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'dayScoreProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$dayScoreHash();

  @$internal
  @override
  $ProviderElement<int?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  int? create(Ref ref) {
    return dayScore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int?>(value),
    );
  }
}

String _$dayScoreHash() => r'43ca73a28da89f9fc3093ee391df8b19ba95e1a7';

/// Whether anything is loaded at all — the one thing that should show a skeleton.

@ProviderFor(isFirstLoad)
final isFirstLoadProvider = IsFirstLoadProvider._();

/// Whether anything is loaded at all — the one thing that should show a skeleton.

final class IsFirstLoadProvider extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether anything is loaded at all — the one thing that should show a skeleton.
  IsFirstLoadProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'isFirstLoadProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$isFirstLoadHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return isFirstLoad(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$isFirstLoadHash() => r'c9c66e3b5e9bd6967f7dfd35f24a6ac88cd3f004';

/// The last day that can be selected: today.
///
/// A habit tracker asking whether you did something tomorrow is not a question; a future day was
/// selectable and would accept a tick, which then looked like lost data.

@ProviderFor(lastSelectableDay)
final lastSelectableDayProvider = LastSelectableDayProvider._();

/// The last day that can be selected: today.
///
/// A habit tracker asking whether you did something tomorrow is not a question; a future day was
/// selectable and would accept a tick, which then looked like lost data.

final class LastSelectableDayProvider extends $FunctionalProvider<Day, Day, Day>
    with $Provider<Day> {
  /// The last day that can be selected: today.
  ///
  /// A habit tracker asking whether you did something tomorrow is not a question; a future day was
  /// selectable and would accept a tick, which then looked like lost data.
  LastSelectableDayProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'lastSelectableDayProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$lastSelectableDayHash();

  @$internal
  @override
  $ProviderElement<Day> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Day create(Ref ref) {
    return lastSelectableDay(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Day value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Day>(value),
    );
  }
}

String _$lastSelectableDayHash() => r'4c09ce93e69006ad33f62f9a01167692ccd96100';
