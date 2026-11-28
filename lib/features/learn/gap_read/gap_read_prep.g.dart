// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'gap_read_prep.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The AI side of the gap-read words (gap-read word forms, owner Maksym
/// 2026-11-28), in the background, so the learner never waits for it: for a
/// word whose context the rules cannot read, the AI finds the word in it
/// ("locate"); for a word with no context, or one the AI found nowhere in
/// it, the AI writes a sentence. Each kind goes as one request per 30
/// words, the two at once; a word already on its way is not asked again.
/// What comes back is kept on the words (the form, and an AI sentence as a
/// word's context where it has none), so the next session needs no AI. The
/// Learn flow starts it when Learn is pressed; gap-read reads it.

@ProviderFor(GapReadPrep)
final gapReadPrepProvider = GapReadPrepProvider._();

/// The AI side of the gap-read words (gap-read word forms, owner Maksym
/// 2026-11-28), in the background, so the learner never waits for it: for a
/// word whose context the rules cannot read, the AI finds the word in it
/// ("locate"); for a word with no context, or one the AI found nowhere in
/// it, the AI writes a sentence. Each kind goes as one request per 30
/// words, the two at once; a word already on its way is not asked again.
/// What comes back is kept on the words (the form, and an AI sentence as a
/// word's context where it has none), so the next session needs no AI. The
/// Learn flow starts it when Learn is pressed; gap-read reads it.
final class GapReadPrepProvider extends $NotifierProvider<GapReadPrep, int> {
  /// The AI side of the gap-read words (gap-read word forms, owner Maksym
  /// 2026-11-28), in the background, so the learner never waits for it: for a
  /// word whose context the rules cannot read, the AI finds the word in it
  /// ("locate"); for a word with no context, or one the AI found nowhere in
  /// it, the AI writes a sentence. Each kind goes as one request per 30
  /// words, the two at once; a word already on its way is not asked again.
  /// What comes back is kept on the words (the form, and an AI sentence as a
  /// word's context where it has none), so the next session needs no AI. The
  /// Learn flow starts it when Learn is pressed; gap-read reads it.
  GapReadPrepProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'gapReadPrepProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$gapReadPrepHash();

  @$internal
  @override
  GapReadPrep create() => GapReadPrep();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$gapReadPrepHash() => r'd39ab9d71f06b6fac82ae63124c27ecb4a67c1ff';

/// The AI side of the gap-read words (gap-read word forms, owner Maksym
/// 2026-11-28), in the background, so the learner never waits for it: for a
/// word whose context the rules cannot read, the AI finds the word in it
/// ("locate"); for a word with no context, or one the AI found nowhere in
/// it, the AI writes a sentence. Each kind goes as one request per 30
/// words, the two at once; a word already on its way is not asked again.
/// What comes back is kept on the words (the form, and an AI sentence as a
/// word's context where it has none), so the next session needs no AI. The
/// Learn flow starts it when Learn is pressed; gap-read reads it.

abstract class _$GapReadPrep extends $Notifier<int> {
  int build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<int, int>;
    final element = ref.element
        as $ClassProviderElement<AnyNotifier<int, int>, int, Object?, Object?>;
    return element.handleCreate(ref, build);
  }
}
