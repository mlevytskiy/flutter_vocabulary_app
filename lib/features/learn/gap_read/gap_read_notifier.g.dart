// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'gap_read_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The gap-read exercise of the Learn flow of [collectionId] (gap-read, owner
/// 2026-11-25), run in place of Talk with AI. Its words are the first
/// [gapReadWords] practice words of the flow's main dialog setup; each is
/// learned in its stored context, and a word without one gets an AI sentence,
/// which is stored as its context.

@ProviderFor(GapRead)
final gapReadProvider = GapReadFamily._();

/// The gap-read exercise of the Learn flow of [collectionId] (gap-read, owner
/// 2026-11-25), run in place of Talk with AI. Its words are the first
/// [gapReadWords] practice words of the flow's main dialog setup; each is
/// learned in its stored context, and a word without one gets an AI sentence,
/// which is stored as its context.
final class GapReadProvider extends $NotifierProvider<GapRead, GapReadState> {
  /// The gap-read exercise of the Learn flow of [collectionId] (gap-read, owner
  /// 2026-11-25), run in place of Talk with AI. Its words are the first
  /// [gapReadWords] practice words of the flow's main dialog setup; each is
  /// learned in its stored context, and a word without one gets an AI sentence,
  /// which is stored as its context.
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

String _$gapReadHash() => r'986a7c1eb494eba03be6d31a60ac0207120294df';

/// The gap-read exercise of the Learn flow of [collectionId] (gap-read, owner
/// 2026-11-25), run in place of Talk with AI. Its words are the first
/// [gapReadWords] practice words of the flow's main dialog setup; each is
/// learned in its stored context, and a word without one gets an AI sentence,
/// which is stored as its context.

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

  /// The gap-read exercise of the Learn flow of [collectionId] (gap-read, owner
  /// 2026-11-25), run in place of Talk with AI. Its words are the first
  /// [gapReadWords] practice words of the flow's main dialog setup; each is
  /// learned in its stored context, and a word without one gets an AI sentence,
  /// which is stored as its context.

  GapReadProvider call(
    String collectionId,
  ) =>
      GapReadProvider._(argument: collectionId, from: this);

  @override
  String toString() => r'gapReadProvider';
}

/// The gap-read exercise of the Learn flow of [collectionId] (gap-read, owner
/// 2026-11-25), run in place of Talk with AI. Its words are the first
/// [gapReadWords] practice words of the flow's main dialog setup; each is
/// learned in its stored context, and a word without one gets an AI sentence,
/// which is stored as its context.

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
