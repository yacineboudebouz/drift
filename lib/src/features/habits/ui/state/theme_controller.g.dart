// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'theme_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Which appearance the app is in, persisted.
///
/// A controller, not a holder: it owns one async value and one action. The map from
/// a stored string to a [ThemeMode] lives here and nowhere else, so an unrecognised
/// value (a downgrade, a hand-edited database) falls back to the default instead of
/// throwing on the first frame.
///
/// Dark is the default: the Punch Card direction was designed on graphite, and the
/// bone-paper palette is the alternate rather than the primary.

@ProviderFor(ThemeController)
final themeControllerProvider = ThemeControllerProvider._();

/// Which appearance the app is in, persisted.
///
/// A controller, not a holder: it owns one async value and one action. The map from
/// a stored string to a [ThemeMode] lives here and nowhere else, so an unrecognised
/// value (a downgrade, a hand-edited database) falls back to the default instead of
/// throwing on the first frame.
///
/// Dark is the default: the Punch Card direction was designed on graphite, and the
/// bone-paper palette is the alternate rather than the primary.
final class ThemeControllerProvider
    extends $AsyncNotifierProvider<ThemeController, ThemeMode> {
  /// Which appearance the app is in, persisted.
  ///
  /// A controller, not a holder: it owns one async value and one action. The map from
  /// a stored string to a [ThemeMode] lives here and nowhere else, so an unrecognised
  /// value (a downgrade, a hand-edited database) falls back to the default instead of
  /// throwing on the first frame.
  ///
  /// Dark is the default: the Punch Card direction was designed on graphite, and the
  /// bone-paper palette is the alternate rather than the primary.
  ThemeControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'themeControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$themeControllerHash();

  @$internal
  @override
  ThemeController create() => ThemeController();
}

String _$themeControllerHash() => r'69790edcb0268add6a6688b56d5cb1340b42b576';

/// Which appearance the app is in, persisted.
///
/// A controller, not a holder: it owns one async value and one action. The map from
/// a stored string to a [ThemeMode] lives here and nowhere else, so an unrecognised
/// value (a downgrade, a hand-edited database) falls back to the default instead of
/// throwing on the first frame.
///
/// Dark is the default: the Punch Card direction was designed on graphite, and the
/// bone-paper palette is the alternate rather than the primary.

abstract class _$ThemeController extends $AsyncNotifier<ThemeMode> {
  FutureOr<ThemeMode> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<ThemeMode>, ThemeMode>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<ThemeMode>, ThemeMode>,
              AsyncValue<ThemeMode>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
