// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'note_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Access to notes.

@ProviderFor(noteRepository)
final noteRepositoryProvider = NoteRepositoryProvider._();

/// Access to notes.

final class NoteRepositoryProvider
    extends $FunctionalProvider<NoteRepository, NoteRepository, NoteRepository>
    with $Provider<NoteRepository> {
  /// Access to notes.
  NoteRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'noteRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$noteRepositoryHash();

  @$internal
  @override
  $ProviderElement<NoteRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  NoteRepository create(Ref ref) {
    return noteRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NoteRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NoteRepository>(value),
    );
  }
}

String _$noteRepositoryHash() => r'19dc71d40d5510ae4601ecf6ce3683ec1dfecd80';

/// A habit's recent notes, newest first.

@ProviderFor(recentNotes)
final recentNotesProvider = RecentNotesFamily._();

/// A habit's recent notes, newest first.

final class RecentNotesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Note>>,
          List<Note>,
          Stream<List<Note>>
        >
    with $FutureModifier<List<Note>>, $StreamProvider<List<Note>> {
  /// A habit's recent notes, newest first.
  RecentNotesProvider._({
    required RecentNotesFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'recentNotesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$recentNotesHash();

  @override
  String toString() {
    return r'recentNotesProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<Note>> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<List<Note>> create(Ref ref) {
    final argument = this.argument as String;
    return recentNotes(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is RecentNotesProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$recentNotesHash() => r'caa5105cee8735fb9712221c6e6a85cb12ffe604';

/// A habit's recent notes, newest first.

final class RecentNotesFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<Note>>, String> {
  RecentNotesFamily._()
    : super(
        retry: null,
        name: r'recentNotesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// A habit's recent notes, newest first.

  RecentNotesProvider call(String habitId) =>
      RecentNotesProvider._(argument: habitId, from: this);

  @override
  String toString() => r'recentNotesProvider';
}

/// Text notes for one specific day.

@ProviderFor(notesForDay)
final notesForDayProvider = NotesForDayFamily._();

/// Text notes for one specific day.

final class NotesForDayProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Note>>,
          List<Note>,
          Stream<List<Note>>
        >
    with $FutureModifier<List<Note>>, $StreamProvider<List<Note>> {
  /// Text notes for one specific day.
  NotesForDayProvider._({
    required NotesForDayFamily super.from,
    required ({Day day, String habitId}) super.argument,
  }) : super(
         retry: null,
         name: r'notesForDayProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$notesForDayHash();

  @override
  String toString() {
    return r'notesForDayProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<Note>> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<List<Note>> create(Ref ref) {
    final argument = this.argument as ({Day day, String habitId});
    return notesForDay(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is NotesForDayProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$notesForDayHash() => r'7b27660f66d0c7a5b3eba89e4628fadaa6805478';

/// Text notes for one specific day.

final class NotesForDayFamily extends $Family
    with
        $FunctionalFamilyOverride<
          Stream<List<Note>>,
          ({Day day, String habitId})
        > {
  NotesForDayFamily._()
    : super(
        retry: null,
        name: r'notesForDayProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Text notes for one specific day.

  NotesForDayProvider call(({Day day, String habitId}) key) =>
      NotesForDayProvider._(argument: key, from: this);

  @override
  String toString() => r'notesForDayProvider';
}
