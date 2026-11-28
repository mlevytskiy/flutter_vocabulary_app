// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'gap_read_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The exercises of the Learn flow of [collectionId] (gap-read, owner
/// 2026-11-25; learn-session, owner 2026-11-26), run in place of Talk with
/// AI. Its words are the session words of the flow's main dialog setup, in
/// their shuffled order. Part 1, never scored for a box: rounds of
/// [gapReadWords] words, each a gap card and its read cards; each word is
/// learned in its stored context (in any form of the word); the words the
/// rules cannot place get theirs from the AI in the background
/// ([GapReadPrep]) and join later rounds when slow. Part 2: a recall card for each
/// word of part 1 ([RecallQueue]); the first rating of a word moves its box
/// through the flow.

@ProviderFor(GapRead)
final gapReadProvider = GapReadFamily._();

/// The exercises of the Learn flow of [collectionId] (gap-read, owner
/// 2026-11-25; learn-session, owner 2026-11-26), run in place of Talk with
/// AI. Its words are the session words of the flow's main dialog setup, in
/// their shuffled order. Part 1, never scored for a box: rounds of
/// [gapReadWords] words, each a gap card and its read cards; each word is
/// learned in its stored context (in any form of the word); the words the
/// rules cannot place get theirs from the AI in the background
/// ([GapReadPrep]) and join later rounds when slow. Part 2: a recall card for each
/// word of part 1 ([RecallQueue]); the first rating of a word moves its box
/// through the flow.
final class GapReadProvider extends $NotifierProvider<GapRead, GapReadState> {
  /// The exercises of the Learn flow of [collectionId] (gap-read, owner
  /// 2026-11-25; learn-session, owner 2026-11-26), run in place of Talk with
  /// AI. Its words are the session words of the flow's main dialog setup, in
  /// their shuffled order. Part 1, never scored for a box: rounds of
  /// [gapReadWords] words, each a gap card and its read cards; each word is
  /// learned in its stored context (in any form of the word); the words the
  /// rules cannot place get theirs from the AI in the background
  /// ([GapReadPrep]) and join later rounds when slow. Part 2: a recall card for each
  /// word of part 1 ([RecallQueue]); the first rating of a word moves its box
  /// through the flow.
  GapReadProvider._(
      {required GapReadFamily super.from, required String super.argument})
      : super(
          retry: null,
          name: r'gapReadProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$gapReadHash();

  @override
  String toString() {
    return r'gapReadProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  GapRead create() => GapRead();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GapReadState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GapReadState>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is GapReadProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$gapReadHash() => r'791da1ee33d89e7ca6863146a2436a54cb6ff25d';

/// The exercises of the Learn flow of [collectionId] (gap-read, owner
/// 2026-11-25; learn-session, owner 2026-11-26), run in place of Talk with
/// AI. Its words are the session words of the flow's main dialog setup, in
/// their shuffled order. Part 1, never scored for a box: rounds of
/// [gapReadWords] words, each a gap card and its read cards; each word is
/// learned in its stored context (in any form of the word); the words the
/// rules cannot place get theirs from the AI in the background
/// ([GapReadPrep]) and join later rounds when slow. Part 2: a recall card for each
/// word of part 1 ([RecallQueue]); the first rating of a word moves its box
/// through the flow.

final class GapReadFamily extends $Family
    with
        $ClassFamilyOverride<GapRead, GapReadState, GapReadState, GapReadState,
            String> {
  GapReadFamily._()
      : super(
          retry: null,
          name: r'gapReadProvider',
          dependencies: null,
          $allTransitiveDependencies: null,
          isAutoDispose: true,
        );

  /// The exercises of the Learn flow of [collectionId] (gap-read, owner
  /// 2026-11-25; learn-session, owner 2026-11-26), run in place of Talk with
  /// AI. Its words are the session words of the flow's main dialog setup, in
  /// their shuffled order. Part 1, never scored for a box: rounds of
  /// [gapReadWords] words, each a gap card and its read cards; each word is
  /// learned in its stored context (in any form of the word); the words the
  /// rules cannot place get theirs from the AI in the background
  /// ([GapReadPrep]) and join later rounds when slow. Part 2: a recall card for each
  /// word of part 1 ([RecallQueue]); the first rating of a word moves its box
  /// through the flow.

  GapReadProvider call(
    String collectionId,
  ) =>
      GapReadProvider._(argument: collectionId, from: this);

  @override
  String toString() => r'gapReadProvider';
}

/// The exercises of the Learn flow of [collectionId] (gap-read, owner
/// 2026-11-25; learn-session, owner 2026-11-26), run in place of Talk with
/// AI. Its words are the session words of the flow's main dialog setup, in
/// their shuffled order. Part 1, never scored for a box: rounds of
/// [gapReadWords] words, each a gap card and its read cards; each word is
/// learned in its stored context (in any form of the word); the words the
/// rules cannot place get theirs from the AI in the background
/// ([GapReadPrep]) and join later rounds when slow. Part 2: a recall card for each
/// word of part 1 ([RecallQueue]); the first rating of a word moves its box
/// through the flow.

abstract class _$GapRead extends $Notifier<GapReadState> {
  late final _$args = ref.$arg as String;
  String get collectionId => _$args;

  GapReadState build(
    String collectionId,
  );
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<GapReadState, GapReadState>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<GapReadState, GapReadState>,
        GapReadState,
        Object?,
        Object?>;
    return element.handleCreate(
        ref,
        () => build(
              _$args,
            ));
  }
}
