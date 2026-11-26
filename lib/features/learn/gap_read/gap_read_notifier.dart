import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/dialogues/dialogue_match.dart';
import '../../../core/models/word_origin.dart';
import '../../../core/models/word_pair.dart';
import '../../../core/providers.dart';
import '../../../core/services/learn_api_service.dart';
import '../flow/learn_flow_notifier.dart';
import 'gap_read_plan.dart';

part 'gap_read_notifier.g.dart';

/// The gap-read exercise's dice (sentence order, bank, covers); tests pin it.
final gapReadRandomProvider = Provider<Random>((ref) => Random());

enum GapReadPhase {
  /// Reading the words; asking the AI for missing sentences.
  loading,

  /// No sentence could be made: Retry or Skip.
  failed,

  /// The gap card: fill every gap, then Check.
  gaps,

  /// The read cards, one at a time ([GapReadState.readIndex]).
  reading,

  /// Finished: the result is handed to the Learn flow.
  done,
}

@immutable
class GapReadState {
  const GapReadState({
    this.phase = GapReadPhase.loading,
    this.plan,
    this.placed = const {},
    this.selected,
    this.checked = false,
    this.translations = const {},
    this.readIndex = 0,
    this.forgotten = const {},
  });

  final GapReadPhase phase;
  final GapReadPlan? plan;

  /// Gap id → the bank chip (its index) put in it.
  final Map<int, int> placed;

  /// The gap the next tapped word goes into; null puts it into the first
  /// empty gap.
  final int? selected;

  /// Check was pressed: every gap shows right or wrong (owner 2026-11-25:
  /// nothing is judged before all gaps are filled and checked).
  final bool checked;

  /// After Check: the Ukrainian translation of each sentence (its index in
  /// the plan) with a wrong gap, once Google Translate answers (owner
  /// 2026-11-25).
  final Map<int, String> translations;

  final int readIndex;

  /// The read cards (their indexes) where "I don't remember" was pressed:
  /// the squirrel took its sheet away (owner 2026-11-25).
  final Set<int> forgotten;

  List<GapSlot> get gaps => plan?.gaps ?? const [];

  bool get allFilled => gaps.isNotEmpty && gaps.every((g) => placed.containsKey(g.id));

  /// The word in gap [id], or null when it is empty.
  String? wordIn(int id) {
    final chip = placed[id];
    return chip == null ? null : plan!.bank[chip];
  }

  bool isRight(GapSlot gap) => wordIn(gap.id)?.toLowerCase() == gap.answer.toLowerCase();

  bool chipUsed(int chip) => placed.containsValue(chip);

  /// The sentences (their indexes in the plan) with a wrong gap.
  List<int> get wrongSentences => [
        for (final (i, s) in (plan?.sentences ?? const <GapSentence>[]).indexed)
          if (s.gaps.any((g) => !isRight(g))) i,
      ];

  GapReadState copyWith({
    GapReadPhase? phase,
    GapReadPlan? plan,
    Map<int, int>? placed,
    int? Function()? selected,
    bool? checked,
    Map<int, String>? translations,
    int? readIndex,
    Set<int>? forgotten,
  }) =>
      GapReadState(
        phase: phase ?? this.phase,
        plan: plan ?? this.plan,
        placed: placed ?? this.placed,
        selected: selected != null ? selected() : this.selected,
        checked: checked ?? this.checked,
        translations: translations ?? this.translations,
        readIndex: readIndex ?? this.readIndex,
        forgotten: forgotten ?? this.forgotten,
      );
}

/// The gap-read exercise of the Learn flow of [collectionId] (gap-read, owner
/// 2026-11-25), run in place of Talk with AI. Its words are the first
/// [gapReadWords] practice words of the flow's main dialog setup; each is
/// learned in its stored context, and a word without one gets an AI sentence,
/// which is stored as its context.
@riverpod
class GapRead extends _$GapRead {
  bool _gone = false;

  @override
  GapReadState build(String collectionId) {
    ref.onDispose(() => _gone = true);
    unawaited(_load());
    return const GapReadState();
  }

  Future<void> retry() async {
    state = const GapReadState();
    await _load();
  }

  Future<void> _load() async {
    final setup = ref.read(learnFlowDialogSetupProvider(collectionId));
    final store = await ref.read(collectionStoreProvider.future);
    final collection = await store.byId(collectionId);
    if (_gone) return;
    final words = setup?.words ?? const <WordPair>[];
    final picked = words.where((w) => w.word.trim().isNotEmpty).take(gapReadWords).toList();
    final sentences = <String, String>{
      for (final w in picked)
        if (sentenceWith(w.context, w.word) case final s?) w.rowId: s,
    };
    final missing = [for (final w in picked) if (!sentences.containsKey(w.rowId)) w];
    if (missing.isNotEmpty) {
      final made = await _aiSentences(missing);
      if (_gone) return;
      sentences.addAll(made);
      if (made.isNotEmpty) unawaited(_storeContexts(made));
    }
    final targets = <GapTarget>[
      for (final w in picked)
        if (sentences[w.rowId] case final s?) (rowId: w.rowId, word: w.word.trim(), sentence: s),
    ];
    final pickedIds = {for (final w in picked) w.rowId};
    final others = [
      for (final w in collection?.words ?? const <WordPair>[])
        if (!pickedIds.contains(w.rowId)) w.word,
    ];
    final plan = buildGapReadPlan(targets, others, ref.read(gapReadRandomProvider));
    if (plan.sentences.isEmpty) {
      state = const GapReadState(phase: GapReadPhase.failed);
      return;
    }
    state = GapReadState(phase: GapReadPhase.gaps, plan: plan, selected: plan.gaps.first.id);
  }

  /// The AI's sentence for each of [words] that it answered; none on failure.
  Future<Map<String, String>> _aiSentences(List<WordPair> words) async {
    try {
      final data = await ref.read(learnApiServiceProvider).fetchData(LearnDataKind.sentence, [
        for (final w in words) (rowId: w.rowId, word: w.word.trim(), translation: w.translation.trim()),
      ]);
      return {
        for (final w in words)
          if (data[w.rowId]?.sentence case final s? when appears(s, w.word)) w.rowId: s,
      };
    } catch (e) {
      debugPrint('gap-read: no AI sentences ($e)');
      return const {};
    }
  }

  /// The AI sentences become the words' contexts (kind ai), where a word
  /// still has none.
  Future<void> _storeContexts(Map<String, String> made) async {
    final store = await ref.read(collectionStoreProvider.future);
    await store.update(collectionId, (c) {
      for (final w in c.words) {
        final s = made[w.rowId];
        if (s == null || w.context.trim().isNotEmpty) continue;
        w
          ..context = s
          ..contextKind = ContextKind.ai
          ..contextTried = true;
      }
    });
  }

  /// A tap on gap [id] before Check: a filled gap gives its word back and
  /// takes the next word. After Check the gaps take no taps: a wrong one
  /// already shows its right word.
  void tapGap(int id) {
    if (state.phase != GapReadPhase.gaps || state.checked) return;
    final placed = {...state.placed}..remove(id);
    state = state.copyWith(placed: placed, selected: () => id);
  }

  /// A tap on bank chip [chip]: it goes into the selected gap (or the first
  /// empty one), leaving any gap it was in; the next empty gap is selected.
  void tapChip(int chip) {
    if (state.phase != GapReadPhase.gaps || state.checked) return;
    final gaps = state.gaps;
    final placed = {...state.placed}..removeWhere((_, c) => c == chip);
    final target = state.selected ?? gaps.where((g) => !placed.containsKey(g.id)).firstOrNull?.id;
    if (target == null) return;
    placed[target] = chip;
    final order = [for (final g in gaps) g.id];
    final from = order.indexOf(target);
    final next = [...order.skip(from + 1), ...order.take(from)].where((id) => !placed.containsKey(id)).firstOrNull;
    state = state.copyWith(placed: placed, selected: () => next);
  }

  /// Check: every gap is judged at once; only when all are filled. Each
  /// sentence with a wrong gap is sent to Google Translate for its Ukrainian
  /// translation (owner 2026-11-25).
  void check() {
    if (state.phase != GapReadPhase.gaps || !state.allFilled) return;
    state = state.copyWith(checked: true, selected: () => null);
    for (final i in state.wrongSentences) {
      unawaited(_translate(i));
    }
  }

  /// Never throws: no answer leaves the sentence without a translation.
  Future<void> _translate(int sentence) async {
    final text = state.plan!.sentences[sentence].full;
    try {
      final result = await ref.read(googleTranslateServiceProvider).translate(text, to: 'uk', from: 'en');
      final uk = result.text.trim();
      if (_gone || uk.isEmpty) return;
      state = state.copyWith(translations: {...state.translations, sentence: uk});
    } catch (e) {
      debugPrint('gap-read: no translation ($e)');
    }
  }

  /// Next: from the checked gap card to the first read card, then card by
  /// card; after the last one the result goes to the Learn flow.
  void next() {
    switch (state.phase) {
      case GapReadPhase.gaps when state.checked:
        state = state.copyWith(phase: GapReadPhase.reading, readIndex: 0);
      case GapReadPhase.reading when state.readIndex + 1 < state.plan!.reads.length:
        state = state.copyWith(readIndex: state.readIndex + 1);
      case GapReadPhase.reading:
        _finish();
      default:
        break;
    }
  }

  /// "I don't remember" on the current read card: the squirrel hides with
  /// its sheet and the whole sentence shows.
  void forget() {
    if (state.phase != GapReadPhase.reading) return;
    state = state.copyWith(forgotten: {...state.forgotten, state.readIndex});
  }

  /// No sentence: straight to the results, every practice word unused.
  void skip() {
    if (state.phase != GapReadPhase.failed) return;
    ref.read(learnFlowProvider(collectionId).notifier).recordDialog(const {}, byExercises: true);
    state = state.copyWith(phase: GapReadPhase.done);
  }

  /// Each word whose gaps were all right counts as used, else missed.
  Map<String, DialogWordResult> results() {
    final out = <String, DialogWordResult>{};
    for (final g in state.gaps) {
      final right = state.isRight(g);
      final before = out[g.rowId];
      out[g.rowId] = right && before != DialogWordResult.missed ? DialogWordResult.used : DialogWordResult.missed;
    }
    return out;
  }

  void _finish() {
    ref.read(learnFlowProvider(collectionId).notifier).recordDialog(results(), byExercises: true);
    state = state.copyWith(phase: GapReadPhase.done);
  }
}
