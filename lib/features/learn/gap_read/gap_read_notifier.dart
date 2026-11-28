import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/models/word_pair.dart';
import '../../../core/providers.dart';
import '../flow/learn_flow_notifier.dart';
import '../session/self_check.dart';
import 'gap_read_plan.dart';
import 'gap_read_prep.dart';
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

  /// The Ukrainian translation of each sentence, by its text: the learner's
  /// own one saved with "Edit translation" (squirrel edit translation, owner
  /// 2026-11-27), else Google Translate's: every sentence of the gap card
  /// after Check (owner 2026-11-27; before, only those with a wrong gap),
  /// and each read card's sentence as it opens. One cache for the session,
  /// so a sentence is never fetched twice.
  final Map<String, String> translations;

  /// The sentences (their text) whose translation is on its way.
  final Set<String> translating;

  /// The sentences (their text) whose translation failed; it is asked again
  /// when their read card opens.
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

/// How long gap-read waits for the AI's words before it starts with the
/// words it has (gap-read word forms, owner 2026-11-28).
final gapReadQuickWaitProvider = Provider<Duration>((ref) => const Duration(milliseconds: 1500));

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
    _others = collection?.words ?? const <WordPair>[];
    final words = setup?.words ?? const <WordPair>[];
    final picked = words.where((w) => w.word.trim().isNotEmpty).toList();
    _byId = {for (final w in picked) w.rowId: w};
    // Each word's sentence and its form there: the stored form first
    // (contextForm), else any form of the word by the rules (gap-read word
    // forms). The rest wait for the AI, in the background (GapReadPrep).
    final found = <String, PreparedSentence>{
      for (final w in picked)
        if (sentenceWithForm(w.context, w.word, form: w.contextForm) case final f?) w.rowId: f,
    };
    final from = ref.read(learnFlowProvider(collectionId)).reviewFrom;
    final pending = [
      for (final w in picked)
        if (!found.containsKey(w.rowId)) (row: w, home: from[w.rowId]?.collectionId ?? collectionId),
    ];
    var job = pending.isEmpty ? null : ref.read(gapReadPrepProvider.notifier).prepare(pending);
    // A quick answer (the Worker's cache, a prefetch done) still joins the
    // first rounds; a slow one joins later rounds. Only with nothing to
    // start with does the learner wait for it all.
    if (job != null) {
      try {
        found.addAll(await (found.isEmpty ? job : job.timeout(ref.read(gapReadQuickWaitProvider))));
        job = null;
      } on TimeoutException {
        // The rest joins later ([_addRounds]).
      }
      if (_gone) return;
    }
    final rounds = _roundsOf(picked, found);
    if (rounds.isEmpty) {
      state = const GapReadState(phase: GapReadPhase.failed);
      return;
    }
    state = GapReadState(
      phase: GapReadPhase.gaps,
      plan: rounds.first,
      rounds: rounds,
      selected: rounds.first.gaps.first.id,
      translations: _ownTranslations(picked, found),
    );
    if (job != null) unawaited(job.then(_addRounds));
  }

  /// The collection's words, for the bank's other words.
  List<WordPair> _others = const [];

  /// Rounds of [gapReadWords] of [picked] (in their order) that [found]
  /// has a sentence for.
  List<GapReadPlan> _roundsOf(List<WordPair> picked, Map<String, PreparedSentence> found) {
    final targets = <GapTarget>[
      for (final w in picked)
        if (found[w.rowId] case final f?) (rowId: w.rowId, word: w.word.trim(), sentence: f.sentence, form: f.form),
    ];
    final random = ref.read(gapReadRandomProvider);
    final rounds = <GapReadPlan>[];
    for (var at = 0; at < targets.length; at += gapReadWords) {
      final chunk = targets.sublist(at, (at + gapReadWords).clamp(0, targets.length));
      final inRound = {for (final t in chunk) t.rowId};
      final others = [
        for (final w in _others)
          if (!inRound.contains(w.rowId)) w.word,
      ];
      final plan = buildGapReadPlan(chunk, others, random);
      if (plan.sentences.isNotEmpty) rounds.add(plan);
    }
    return rounds;
  }

  /// The learner's own translations, where their sentence is still the
  /// word's sentence: no Google for those.
  static Map<String, String> _ownTranslations(List<WordPair> picked, Map<String, PreparedSentence> found) => {
        for (final w in picked)
          if ((w.sentenceTranslation?.trim() ?? '') case final uk when uk.isNotEmpty)
            if (found[w.rowId]?.sentence case final s? when s == w.sentenceTranslationOf) s: uk,
      };

  /// The words the AI prepared while the learner was on the first rounds
  /// join part 1 as more rounds, if part 1 is still on; else they keep only
  /// their recall cards ([_startRecall]), and their sentences wait, stored,
  /// for the next session.
  void _addRounds(Map<String, PreparedSentence> prepared) {
    if (_gone || prepared.isEmpty) return;
    if (state.phase != GapReadPhase.gaps && state.phase != GapReadPhase.reading) return;
    final inPlay = {
      for (final r in state.rounds)
        for (final g in r.gaps) g.rowId
    };
    final picked = [
      for (final w in _byId.values)
        if (!inPlay.contains(w.rowId)) w
    ];
    final more = _roundsOf(picked, prepared);
    if (more.isEmpty) return;
    state = state.copyWith(
      rounds: [...state.rounds, ...more],
      translations: {..._ownTranslations(picked, prepared), ...state.translations},
    );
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

  /// The current read card's sentence translated as it opens (squirrel edit
  /// translation, owner 2026-11-27): from the cache, else asked (again after
  /// a failure).
  void _translateRead() {
    if (state.phase != GapReadPhase.reading) return;
    unawaited(_translate(state.plan!.reads[state.readIndex].sentence));
  }

  /// "Edit translation" saved on the current read card (squirrel edit
  /// translation, owner 2026-11-27): [text] becomes the sentence's
  /// translation for the session and is stored, for good, on every word
  /// learned in that sentence (in the word's own collection), so the next
  /// session shows it instead of Google's. Blank text changes nothing.
  Future<void> editTranslation(String text) async {
    final uk = text.trim();
    if (state.phase != GapReadPhase.reading || uk.isEmpty) return;
    final sentence = state.plan!.reads[state.readIndex].sentence;
    state = state.copyWith(
      translations: {...state.translations, sentence: uk},
      translationFailed: {...state.translationFailed}..remove(sentence),
    );
    final ids = {
      for (final s in state.plan!.sentences)
        if (s.full == sentence) ...s.gaps.map((g) => g.rowId),
    };
    for (final id in ids) {
      _byId[id]
        ?..sentenceTranslation = uk
        ..sentenceTranslationOf = sentence;
    }
    final store = await ref.read(collectionStoreProvider.future);
    final from = ref.read(learnFlowProvider(collectionId)).reviewFrom;
    final homes = {for (final id in ids) from[id]?.collectionId ?? collectionId};
    for (final home in homes) {
      await store.update(home, (c) {
        for (final w in c.words) {
          if (!ids.contains(w.rowId)) continue;
          w
            ..sentenceTranslation = uk
            ..sentenceTranslationOf = sentence;
        }
      });
    }
  }

  /// Never throws: no answer leaves the sentence without a translation and
  /// marks it [GapReadState.translationFailed]. A cached or already asked
  /// sentence is not asked again.
  Future<void> _translate(String text) async {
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
      translationFailed: done ? null : {...state.translationFailed, text},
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
        _translateRead();
      case GapReadPhase.reading when state.readIndex + 1 < state.plan!.reads.length:
        state = state.copyWith(readIndex: state.readIndex + 1);
        _translateRead();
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

  /// Part 2: a recall card for each word of part 1, in a new order, and for
  /// each session word part 1 had no sentence for (its AI sentence missing,
  /// or holding another form of it: "drove" for "drive"), so every session
  /// word shows on a card.
  void _startRecall() {
    final gapped = {
      for (final plan in state.rounds)
        for (final g in plan.gaps) g.rowId,
    };
    final ids = [
      ...gapped,
      for (final id in _byId.keys)
        if (!gapped.contains(id)) id,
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
      unawaited(ref.read(learnFlowProvider(collectionId).notifier).rateWord(row, rating, ref.read(recallSideProvider)));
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
