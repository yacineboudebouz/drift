// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'completion_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Performs the one action a habit tracker is actually about: recording that
/// something happened.
///
/// A controller, not a holder: it owns no values, only the outcome of an
/// operation. It reads the current entry it is handed, asks the domain for the
/// next state, and writes it. It never re-reads the agenda afterwards — the
/// stream reports the change and the row follows, so there is one writer and
/// one truth.
///
/// **One instance per habit** ([habitId]). That is not decoration: with a single
/// shared controller, `isLoading` is global, so tapping one habit renders every
/// other row as busy. Keying by habit means a write in flight is visible only on
/// the row it belongs to.

@ProviderFor(CompletionController)
final completionControllerProvider = CompletionControllerFamily._();

/// Performs the one action a habit tracker is actually about: recording that
/// something happened.
///
/// A controller, not a holder: it owns no values, only the outcome of an
/// operation. It reads the current entry it is handed, asks the domain for the
/// next state, and writes it. It never re-reads the agenda afterwards — the
/// stream reports the change and the row follows, so there is one writer and
/// one truth.
///
/// **One instance per habit** ([habitId]). That is not decoration: with a single
/// shared controller, `isLoading` is global, so tapping one habit renders every
/// other row as busy. Keying by habit means a write in flight is visible only on
/// the row it belongs to.
final class CompletionControllerProvider
    extends $AsyncNotifierProvider<CompletionController, void> {
  /// Performs the one action a habit tracker is actually about: recording that
  /// something happened.
  ///
  /// A controller, not a holder: it owns no values, only the outcome of an
  /// operation. It reads the current entry it is handed, asks the domain for the
  /// next state, and writes it. It never re-reads the agenda afterwards — the
  /// stream reports the change and the row follows, so there is one writer and
  /// one truth.
  ///
  /// **One instance per habit** ([habitId]). That is not decoration: with a single
  /// shared controller, `isLoading` is global, so tapping one habit renders every
  /// other row as busy. Keying by habit means a write in flight is visible only on
  /// the row it belongs to.
  CompletionControllerProvider._({
    required CompletionControllerFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'completionControllerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$completionControllerHash();

  @override
  String toString() {
    return r'completionControllerProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  CompletionController create() => CompletionController();

  @override
  bool operator ==(Object other) {
    return other is CompletionControllerProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$completionControllerHash() =>
    r'7176ec06ae37501dd5f5b4314852ed84f195c22c';

/// Performs the one action a habit tracker is actually about: recording that
/// something happened.
///
/// A controller, not a holder: it owns no values, only the outcome of an
/// operation. It reads the current entry it is handed, asks the domain for the
/// next state, and writes it. It never re-reads the agenda afterwards — the
/// stream reports the change and the row follows, so there is one writer and
/// one truth.
///
/// **One instance per habit** ([habitId]). That is not decoration: with a single
/// shared controller, `isLoading` is global, so tapping one habit renders every
/// other row as busy. Keying by habit means a write in flight is visible only on
/// the row it belongs to.

final class CompletionControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          CompletionController,
          AsyncValue<void>,
          void,
          FutureOr<void>,
          String
        > {
  CompletionControllerFamily._()
    : super(
        retry: null,
        name: r'completionControllerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Performs the one action a habit tracker is actually about: recording that
  /// something happened.
  ///
  /// A controller, not a holder: it owns no values, only the outcome of an
  /// operation. It reads the current entry it is handed, asks the domain for the
  /// next state, and writes it. It never re-reads the agenda afterwards — the
  /// stream reports the change and the row follows, so there is one writer and
  /// one truth.
  ///
  /// **One instance per habit** ([habitId]). That is not decoration: with a single
  /// shared controller, `isLoading` is global, so tapping one habit renders every
  /// other row as busy. Keying by habit means a write in flight is visible only on
  /// the row it belongs to.

  CompletionControllerProvider call(String habitId) =>
      CompletionControllerProvider._(argument: habitId, from: this);

  @override
  String toString() => r'completionControllerProvider';
}

/// Performs the one action a habit tracker is actually about: recording that
/// something happened.
///
/// A controller, not a holder: it owns no values, only the outcome of an
/// operation. It reads the current entry it is handed, asks the domain for the
/// next state, and writes it. It never re-reads the agenda afterwards — the
/// stream reports the change and the row follows, so there is one writer and
/// one truth.
///
/// **One instance per habit** ([habitId]). That is not decoration: with a single
/// shared controller, `isLoading` is global, so tapping one habit renders every
/// other row as busy. Keying by habit means a write in flight is visible only on
/// the row it belongs to.

abstract class _$CompletionController extends $AsyncNotifier<void> {
  late final _$args = ref.$arg as String;
  String get habitId => _$args;

  FutureOr<void> build(String habitId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<void>, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<void>, void>,
              AsyncValue<void>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
