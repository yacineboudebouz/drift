// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'habit_detail_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// One habit, following later changes.
///
/// Its own provider for the same reason [activeHabits] exists: the detail stream
/// depends on the habit, and chaining them with `asyncExpand` would queue every
/// update behind a log stream that never completes — an edit would never appear.

@ProviderFor(habitById)
final habitByIdProvider = HabitByIdFamily._();

/// One habit, following later changes.
///
/// Its own provider for the same reason [activeHabits] exists: the detail stream
/// depends on the habit, and chaining them with `asyncExpand` would queue every
/// update behind a log stream that never completes — an edit would never appear.

final class HabitByIdProvider
    extends $FunctionalProvider<AsyncValue<Habit?>, Habit?, Stream<Habit?>>
    with $FutureModifier<Habit?>, $StreamProvider<Habit?> {
  /// One habit, following later changes.
  ///
  /// Its own provider for the same reason [activeHabits] exists: the detail stream
  /// depends on the habit, and chaining them with `asyncExpand` would queue every
  /// update behind a log stream that never completes — an edit would never appear.
  HabitByIdProvider._({
    required HabitByIdFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'habitByIdProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$habitByIdHash();

  @override
  String toString() {
    return r'habitByIdProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<Habit?> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<Habit?> create(Ref ref) {
    final argument = this.argument as String;
    return habitById(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is HabitByIdProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$habitByIdHash() => r'16b9018b5f6ea4cd0934fa6070265a6090de669b';

/// One habit, following later changes.
///
/// Its own provider for the same reason [activeHabits] exists: the detail stream
/// depends on the habit, and chaining them with `asyncExpand` would queue every
/// update behind a log stream that never completes — an edit would never appear.

final class HabitByIdFamily extends $Family
    with $FunctionalFamilyOverride<Stream<Habit?>, String> {
  HabitByIdFamily._()
    : super(
        retry: null,
        name: r'habitByIdProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// One habit, following later changes.
  ///
  /// Its own provider for the same reason [activeHabits] exists: the detail stream
  /// depends on the habit, and chaining them with `asyncExpand` would queue every
  /// update behind a log stream that never completes — an edit would never appear.

  HabitByIdProvider call(String habitId) =>
      HabitByIdProvider._(argument: habitId, from: this);

  @override
  String toString() => r'habitByIdProvider';
}

/// One habit, evaluated as of today, with its whole history.
///
/// Separate from `dayAgendaProvider` on purpose: the agenda is pinned to whatever
/// day the home screen is showing, whereas a detail screen is always about the
/// habit right now — browsing last Tuesday on the list must not change what the
/// detail screen reports.
///
/// Emits null when the habit no longer exists, which is a real state: it can be
/// deleted from another screen while this one is open.

@ProviderFor(habitDetail)
final habitDetailProvider = HabitDetailFamily._();

/// One habit, evaluated as of today, with its whole history.
///
/// Separate from `dayAgendaProvider` on purpose: the agenda is pinned to whatever
/// day the home screen is showing, whereas a detail screen is always about the
/// habit right now — browsing last Tuesday on the list must not change what the
/// detail screen reports.
///
/// Emits null when the habit no longer exists, which is a real state: it can be
/// deleted from another screen while this one is open.

final class HabitDetailProvider
    extends
        $FunctionalProvider<
          AsyncValue<HabitDayEntry?>,
          HabitDayEntry?,
          Stream<HabitDayEntry?>
        >
    with $FutureModifier<HabitDayEntry?>, $StreamProvider<HabitDayEntry?> {
  /// One habit, evaluated as of today, with its whole history.
  ///
  /// Separate from `dayAgendaProvider` on purpose: the agenda is pinned to whatever
  /// day the home screen is showing, whereas a detail screen is always about the
  /// habit right now — browsing last Tuesday on the list must not change what the
  /// detail screen reports.
  ///
  /// Emits null when the habit no longer exists, which is a real state: it can be
  /// deleted from another screen while this one is open.
  HabitDetailProvider._({
    required HabitDetailFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'habitDetailProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$habitDetailHash();

  @override
  String toString() {
    return r'habitDetailProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<HabitDayEntry?> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<HabitDayEntry?> create(Ref ref) {
    final argument = this.argument as String;
    return habitDetail(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is HabitDetailProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$habitDetailHash() => r'bfcd7dbd72506abb93ff9815992fdabb9852dbb2';

/// One habit, evaluated as of today, with its whole history.
///
/// Separate from `dayAgendaProvider` on purpose: the agenda is pinned to whatever
/// day the home screen is showing, whereas a detail screen is always about the
/// habit right now — browsing last Tuesday on the list must not change what the
/// detail screen reports.
///
/// Emits null when the habit no longer exists, which is a real state: it can be
/// deleted from another screen while this one is open.

final class HabitDetailFamily extends $Family
    with $FunctionalFamilyOverride<Stream<HabitDayEntry?>, String> {
  HabitDetailFamily._()
    : super(
        retry: null,
        name: r'habitDetailProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// One habit, evaluated as of today, with its whole history.
  ///
  /// Separate from `dayAgendaProvider` on purpose: the agenda is pinned to whatever
  /// day the home screen is showing, whereas a detail screen is always about the
  /// habit right now — browsing last Tuesday on the list must not change what the
  /// detail screen reports.
  ///
  /// Emits null when the habit no longer exists, which is a real state: it can be
  /// deleted from another screen while this one is open.

  HabitDetailProvider call(String habitId) =>
      HabitDetailProvider._(argument: habitId, from: this);

  @override
  String toString() => r'habitDetailProvider';
}
