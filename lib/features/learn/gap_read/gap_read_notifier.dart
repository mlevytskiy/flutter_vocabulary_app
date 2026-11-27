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
import '../session/self_check.dart';
import 'gap_read_plan.dart';
import 'recall_queue.dart';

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

  /// Part 2 (learn-session, owner 2026-11-26): one recall card per word of
  /// part 1 ([GapReadState.recallWord]), rated I don't remember / Hard /
  /// Medium / Easy.
  recall,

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
    this.translating = const {},
    this.translationFailed = const {},
    this.readIndex = 0,
    this.forgotten = const {},
    this.rounds = const [],
    this.round = 0,
    this.recallWord,
    this.recallFirst = true,
    this.recallDone = 0,
    this.recallTotal = 0,
  });

  final GapReadPhase phase;

  /// The current round's plan: `rounds[round]`.
  final GapReadPlan? plan;

  /// Part 1 (learn-session, owner 2026-11-26): one plan per three words, in
  /// the session's shuffled order; each is a gap card, then its read cards.
  final List<GapReadPlan> rounds;
  final int round;

  /// The word on the current recall card; null outside [GapReadPhase.recall].
  final WordPair? recallWord;

  /// Whether the current recall card's rating is its word's first: only that
  /// one moves the box, and a repeat card shows no box captions.
  final bool recallFirst;

  /// Recall cards rated so far, and rated plus waiting ("N of M").
  final int recallDone;
  final int recallTotal;

  /// The part-1 page shown now (1-based) and all part-1 pages: each round's
  /// gap card and read cards.
  int get page {
    var before = 0;
    for (final r in rounds.take(round)) {
      before += 1 + r.reads.length;
    }
    return before + (phase == GapReadPhase.reading ? readIndex + 2 : 1);
  }

  int get pages => rounds.fold(0, (n, r) => n + 1 + r.reads.length);

  /// Gap id → the bank chip (its index) put in it.
  final Map<int, int> placed;

  /// The gap the next tapped word goes into; null puts it into the first
  /// empty gap.
  final int? selected;

  /// Check was pressed: every gap shows right or wrong (owner 2026-11-25:
  /// nothing is judged before all gaps are filled and checked).
  final bool checked;

  /// The Ukrainian translation of each sentence, by its text, once Google
  /// Translate answers: every sentence of the gap card after Check (owner
  /// 2026-11-27; before, only those with a wrong gap), and a read card's
  /// sentence on "Show translation". One cache for the session, so a
  /// sentence is never fetched twice.
  final Map<String, String> translations;

  /// The sentences (their text) whose translation is on its way.
  final Set<String> translating;

  /// The sentences (their text) whose "Show translation" failed; it can be
  /// pressed again.
  final Set<String> translationFailed;

  final int readIndex;

  /// The read cards (their indexes) where "Please show full sentence" was
  /// pressed or the sheet was dragged off:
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

  GapReadState copyWith({
    GapReadPhase? phase,
    GapReadPlan? plan,
    Map<int, int>? placed,
    int? Function()? selected,
    bool? checked,
    Map<String, String>? translations,
    Set<String>? translating,
    Set<String>? translationFailed,
    int? readIndex,
    Set<int>? forgotten,
    List<GapReadPlan>? rounds,
    int? round,
    WordPair? Function()? recallWord,
    bool? recallFirst,
    int? recallDone,
    int? recallTotal,
  }) =>
      GapReadState(
        phase: phase ?? this.phase,
        plan: plan ?? this.plan,
        placed: placed ?? this.placed,
        selected: selected != null ? selected() : this.selected,
        checked: checked ?? this.checked,
        translations: translations ?? this.translations,
        translating: translating ?? this.translating,
        translationFailed: translationFailed ?? this.translationFailed,
        readIndex: readIndex ?? this.readIndex,
        forgotten: forgotten ?? this.forgotten,
        rounds: rounds ?? this.rounds,
        round: round ?? this.round,
        recallWord: recallWord != null ? recallWord() : this.recallWord,
        recallFirst: recallFirst ?? this.recallFirst,
        recallDone: recallDone ?? this.recallDone,
        recallTotal: recallTotal ?? this.recallTotal,
      );
}

/// The exercises of the Learn flow of [collectionId] (gap-read, owner
/// 2026-11-25; learn-session, owner 2026-11-26), run in place of Talk with
/// AI. Its words are the session words of the flow's main dialog setup, in
/// their shuffled order. Part 1, never scored for a box: rounds of
/// [gapReadWords] words, each a gap card and its read cards; each word is
/// learned in its stored context, and the words without one get AI sentences
/// in one request, stored as their contexts. Part 2: a recall card for each
/// word of part 1 ([RecallQueue]); the first rating of a word moves its box
/// through the flow.
@riverpod
class GapRead extends _$GapRead {
  bool _gone = false;
  RecallQueue? _queue;
  Map<String, WordPair> _byId = const {};
  final Map<String, DialogWordResult> _gapResults = {};

  @override
  GapReadState build(String collectionId) {
    ref.onDispose(() => _gone = true);
    unawaited(_load());
    return const GapReadState();
  }

  Future<void> retry() async {
    _gapResults.clear();
    state = const GapReadState();
    await _load();
  }

  Future<void> _load() async {
    final setup = ref.read(learnFlowDialogSetupProvider(collectionId));
    final store = await ref.read(collectionStoreProvider.future);
    final collection = await store.byId(collectionId);
    if (_gone) return;
    final words = setup?.words ?? const <WordPair>[];
    final picked = words.where((w) => w.word.trim().isNotEmpty).toList();
    _byId = {for (final w in picked) w.rowId: w};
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
    final random = ref.read(gapReadRandomProvider);
    final rounds = <GapReadPlan>[];
    for (var at = 0; at < targets.length; at += gapReadWords) {
      final chunk = targets.sublist(at, (at + gapReadWords).clamp(0, targets.length));
      final inRound = {for (final t in chunk) t.rowId};
      final others = [
        for (final w in collection?.words ?? const <WordPair>[])
          if (!inRound.contains(w.rowId)) w.word,
      ];
      final plan = buildGapReadPlan(chunk, others, random);
      if (plan.sentences.isNotEmpty) rounds.add(plan);
    }
    if (rounds.isEmpty) {
      state = const GapReadState(phase: GapReadPhase.failed);
      return;
    }
    state = GapReadState(phase: GapReadPhase.gaps, plan: rounds.first, rounds: rounds, selected: rounds.first.gaps.first.id);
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
    // A review word's context goes into its own collection (learning-progress).
    final from = ref.read(learnFlowProvider(collectionId)).reviewFrom;
    final homes = {for (final id in made.keys) from[id]?.collectionId ?? collectionId};
    for (final home in homes) {
      await store.update(home, (c) {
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

  /// Check: every gap is judged at once; only when all are filled. Every
  /// sentence is sent to Google Translate for its Ukrainian translation
  /// (owner 2026-11-27; before, only those with a wrong gap).
  void check() {
    if (state.phase != GapReadPhase.gaps || !state.allFilled) return;
    state = state.copyWith(checked: true, selected: () => null);
    for (final s in state.plan!.sentences) {
      unawaited(_translate(s.full));
    }
  }

  /// "Show translation" on the current read card (squirrel drag, owner
  /// 2026-11-27): the sentence's translation from the cache, else asked.
  Future<void> translateRead() async {
    if (state.phase != GapReadPhase.reading) return;
    await _translate(state.plan!.reads[state.readIndex].sentence, fromReadCard: true);
  }

  /// Never throws: no answer leaves the sentence without a translation, and
  /// asked [fromReadCard] marks it [GapReadState.translationFailed]. A cached
  /// or already asked sentence is not asked again.
  Future<void> _translate(String text, {bool fromReadCard = false}) async {
    if (state.translations.containsKey(text) || state.translating.contains(text)) return;
    state = state.copyWith(
      translating: {...state.translating, text},
      translationFailed: {...state.translationFailed}..remove(text),
    );
    String? uk;
    try {
      final result = await ref.read(googleTranslateServiceProvider).translate(text, to: 'uk', from: 'en');
      uk = result.text.trim();
    } catch (e) {
      debugPrint('gap-read: no translation ($e)');
    }
    if (_gone) return;
    final done = uk != null && uk.isNotEmpty;
    state = state.copyWith(
      translations: done ? {...state.translations, text: uk} : null,
      translating: {...state.translating}..remove(text),
      translationFailed: done || !fromReadCard ? null : {...state.translationFailed, text},
    );
  }

  /// Next: from the checked gap card to the first read card, then card by
  /// card; after a round's last read card the next round's gap card, and
  /// after the last round the recall cards.
  void next() {
    switch (state.phase) {
      case GapReadPhase.gaps when state.checked:
        _gapResults.addAll(_roundResults());
        state = state.copyWith(phase: GapReadPhase.reading, readIndex: 0);
      case GapReadPhase.reading when state.readIndex + 1 < state.plan!.reads.length:
        state = state.copyWith(readIndex: state.readIndex + 1);
      case GapReadPhase.reading when state.round + 1 < state.rounds.length:
        final plan = state.rounds[state.round + 1];
        state = GapReadState(
          phase: GapReadPhase.gaps,
          plan: plan,
          rounds: state.rounds,
          round: state.round + 1,
          selected: plan.gaps.first.id,
          translations: state.translations,
          translationFailed: state.translationFailed,
        );
      case GapReadPhase.reading:
        _startRecall();
      default:
        break;
    }
  }

  /// Part 2: a recall card for each word of part 1, in a new order.
  void _startRecall() {
    final ids = [
      for (final plan in state.rounds)
        for (final g in plan.gaps) g.rowId,
    ];
    final queue = _queue = RecallQueue(ids, ref.read(gapReadRandomProvider));
    _showRecall(queue);
  }

  void _showRecall(RecallQueue queue) {
    final id = queue.current;
    if (id == null) return _finish();
    state = state.copyWith(
      phase: GapReadPhase.recall,
      recallWord: () => _byId[id],
      recallFirst: queue.isFirst,
      recallDone: queue.done,
      recallTotal: queue.total,
    );
  }

  /// The current recall card rated: its word's first rating moves the box
  /// through the flow, with the side the card showed first; then the next
  /// card ([RecallQueue] brings forgotten and hard words back).
  void rate(SelfRating rating) {
    final queue = _queue;
    final row = state.recallWord;
    if (state.phase != GapReadPhase.recall || queue == null || row == null) return;
    if (queue.isFirst) {
      unawaited(ref
          .read(learnFlowProvider(collectionId).notifier)
          .rateWord(row, rating, ref.read(recallSideProvider)));
    }
    queue.rate(rating);
    _showRecall(queue);
  }

  /// "Please show full sentence" on the current read card, or its sheet
  /// dragged off: the squirrel hides with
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

  /// Every round's gap results so far: each word whose gaps were all right
  /// counts as used, else missed. Never moves a box (learn-session).
  Map<String, DialogWordResult> results() => {..._gapResults, if (state.checked) ..._roundResults()};

  Map<String, DialogWordResult> _roundResults() {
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
