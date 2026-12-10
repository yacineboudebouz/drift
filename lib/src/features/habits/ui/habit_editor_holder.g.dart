// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'habit_editor_holder.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The single writer of the new-habit form.
///
/// Every mutation is a `copyWith` on one immutable shape, so there is exactly one
/// owner of "what has the user typed" and the save button's enabled state cannot
/// drift away from the fields it describes.
///
/// **Keep-alive, and deliberately so.** The caller prepares this before pushing
/// the editor — `load` to edit, `reset` to create — because mutating a provider
/// during `initState` is forbidden: that runs inside the build phase, and two
/// widgets listening at that moment could observe different states. Preparing it
/// in the tap handler is the supported way, and it means the first frame is already
/// correct instead of flashing defaults and then correcting itself.
///
/// The cost is that the form outlives a back gesture, so every entry point resets
/// it. A form that forgets to reset would leak the last habit's values into the
/// next one, which is why `reset` exists rather than relying on disposal.

@ProviderFor(HabitEditorHolder)
final habitEditorHolderProvider = HabitEditorHolderProvider._();

/// The single writer of the new-habit form.
///
/// Every mutation is a `copyWith` on one immutable shape, so there is exactly one
/// owner of "what has the user typed" and the save button's enabled state cannot
/// drift away from the fields it describes.
///
/// **Keep-alive, and deliberately so.** The caller prepares this before pushing
/// the editor — `load` to edit, `reset` to create — because mutating a provider
/// during `initState` is forbidden: that runs inside the build phase, and two
/// widgets listening at that moment could observe different states. Preparing it
/// in the tap handler is the supported way, and it means the first frame is already
/// correct instead of flashing defaults and then correcting itself.
///
/// The cost is that the form outlives a back gesture, so every entry point resets
/// it. A form that forgets to reset would leak the last habit's values into the
/// next one, which is why `reset` exists rather than relying on disposal.
final class HabitEditorHolderProvider
    extends $NotifierProvider<HabitEditorHolder, HabitEditorState> {
  /// The single writer of the new-habit form.
  ///
  /// Every mutation is a `copyWith` on one immutable shape, so there is exactly one
  /// owner of "what has the user typed" and the save button's enabled state cannot
  /// drift away from the fields it describes.
  ///
  /// **Keep-alive, and deliberately so.** The caller prepares this before pushing
  /// the editor — `load` to edit, `reset` to create — because mutating a provider
  /// during `initState` is forbidden: that runs inside the build phase, and two
  /// widgets listening at that moment could observe different states. Preparing it
  /// in the tap handler is the supported way, and it means the first frame is already
  /// correct instead of flashing defaults and then correcting itself.
  ///
  /// The cost is that the form outlives a back gesture, so every entry point resets
  /// it. A form that forgets to reset would leak the last habit's values into the
  /// next one, which is why `reset` exists rather than relying on disposal.
  HabitEditorHolderProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'habitEditorHolderProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$habitEditorHolderHash();

  @$internal
  @override
  HabitEditorHolder create() => HabitEditorHolder();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HabitEditorState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HabitEditorState>(value),
    );
  }
}

String _$habitEditorHolderHash() => r'19dd8719c7ed0ae4bc030d6c60e4ecb374000b89';

/// The single writer of the new-habit form.
///
/// Every mutation is a `copyWith` on one immutable shape, so there is exactly one
/// owner of "what has the user typed" and the save button's enabled state cannot
/// drift away from the fields it describes.
///
/// **Keep-alive, and deliberately so.** The caller prepares this before pushing
/// the editor — `load` to edit, `reset` to create — because mutating a provider
/// during `initState` is forbidden: that runs inside the build phase, and two
/// widgets listening at that moment could observe different states. Preparing it
/// in the tap handler is the supported way, and it means the first frame is already
/// correct instead of flashing defaults and then correcting itself.
///
/// The cost is that the form outlives a back gesture, so every entry point resets
/// it. A form that forgets to reset would leak the last habit's values into the
/// next one, which is why `reset` exists rather than relying on disposal.

abstract class _$HabitEditorHolder extends $Notifier<HabitEditorState> {
  HabitEditorState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<HabitEditorState, HabitEditorState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<HabitEditorState, HabitEditorState>,
              HabitEditorState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
