import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/models/word_origin.dart';
import '../../../core/models/word_pair.dart';
import '../../../core/providers.dart';
import '../../../core/services/learn_api_service.dart';
import '../../../core/words/word_forms.dart';
import 'gap_read_plan.dart';

part 'gap_read_prep.g.dart';

/// A word to prepare and the collection it lives in (a review word's own).
typedef PrepWord = ({WordPair row, String home});

/// A word's gap sentence and the word as that sentence writes it.
typedef PreparedSentence = ({String sentence, String form});

/// The most words one Worker request takes.
const _perRequest = 30;

/// The AI side of the gap-read words (gap-read word forms, owner Maksym
/// 2026-11-28), in the background, so the learner never waits for it: for a
/// word whose context the rules cannot read, the AI finds the word in it
/// ("locate"); for a word with no context, or one the AI found nowhere in
/// it, the AI writes a sentence. Each kind goes as one request per 30
/// words, the two at once; a word already on its way is not asked again.
/// What comes back is kept on the words (the form, and an AI sentence as a
/// word's context where it has none), so the next session needs no AI. The
/// Learn flow starts it when Learn is pressed; gap-read reads it.
@Riverpod(keepAlive: true)
class GapReadPrep extends _$GapReadPrep {
  /// Each word's job by its rowId, word and context; a failed one is
  /// dropped, so a later call asks again.
  final _jobs = <String, Future<PreparedSentence?>>{};

  @override
  int build() => 0;

  static String _key(WordPair w) => '${w.rowId}\u0000${w.word}\u0000${w.context}';

  /// Whether [row] needs the AI: the rules find no sentence with its word in
  /// its context (or it has none).
  static bool needsAi(WordPair row) =>
      row.word.trim().isNotEmpty && sentenceWithForm(row.context, row.word, form: row.contextForm) == null;

  /// Starts what [words] need ([needsAi]) and gives, when it is all back,
  /// each prepared word's sentence and form; a word the AI could not help
  /// with is left out. Never throws.
  Future<Map<String, PreparedSentence>> prepare(List<PrepWord> words) async {
    final fresh = <PrepWord>[];
    for (final w in words) {
      if (!needsAi(w.row) || _jobs.containsKey(_key(w.row))) continue;
      fresh.add(w);
    }
    if (fresh.isNotEmpty) {
      final batch = _run(fresh);
      for (final w in fresh) {
        final key = _key(w.row);
        _jobs[key] = batch.then((m) {
          final r = m[w.row.rowId];
          if (r == null) _jobs.remove(key);
          return r;
        });
      }
    }
    final out = <String, PreparedSentence>{};
    for (final w in words) {
      final job = _jobs[_key(w.row)];
      if (job == null) continue;
      if (await job case final r?) out[w.row.rowId] = r;
    }
    return out;
  }

  Future<Map<String, PreparedSentence>> _run(List<PrepWord> words) async {
    final byId = {for (final w in words) w.row.rowId: w};
    final withContext = [
      for (final w in words)
        if (w.row.context.trim().isNotEmpty && w.row.context.length <= maxLocateContext) w.row,
    ];
    final withoutContext = [
      for (final w in words)
        if (!withContext.contains(w.row)) w.row,
    ];
    // Both kinds at once.
    final (located, made) = await (_locate(withContext), _aiSentences(withoutContext)).wait;
    final out = <String, PreparedSentence>{...made};
    final locatedForms = <String, String>{};
    for (final w in withContext) {
      final form = located[w.rowId];
      if (form == null) continue;
      if (sentenceWithForm(w.context, w.word, form: form) case final f?) {
        out[w.rowId] = f;
        locatedForms[w.rowId] = f.form;
      }
    }
    // Found nowhere in its context: a sentence of the AI's own.
    final notFound = [
      for (final w in withContext)
        if (!out.containsKey(w.rowId)) w
    ];
    final more = await _aiSentences(notFound);
    out.addAll(more);
    final newSentences = {...made, ...more};
    if (locatedForms.isNotEmpty || newSentences.isNotEmpty) {
      try {
        await _storeWords(locatedForms, newSentences, {for (final e in byId.entries) e.key: e.value.home});
      } catch (e) {
        debugPrint('gap-read prep: not stored ($e)');
      }
    }
    return out;
  }

  /// Each of [words] as the AI found it in its context; none on failure.
  Future<Map<String, String?>> _locate(List<WordPair> words) async {
    if (words.isEmpty) return const {};
    final out = <String, String?>{};
    for (var at = 0; at < words.length; at += _perRequest) {
      final chunk = words.sublist(at, (at + _perRequest).clamp(0, words.length));
      try {
        out.addAll(await ref.read(learnApiServiceProvider).locateForms([
          for (final w in chunk)
            (rowId: w.rowId, word: w.word.trim(), translation: w.translation.trim(), context: w.context),
        ]));
      } catch (e) {
        debugPrint('gap-read: no located forms ($e)');
      }
    }
    return out;
  }

  /// The AI's sentence for each of [words] that it answered, and the word
  /// as it writes it: its "form" when that is in the sentence, else any form
  /// of the word found there; none on failure.
  Future<Map<String, PreparedSentence>> _aiSentences(List<WordPair> words) async {
    if (words.isEmpty) return const {};
    final out = <String, PreparedSentence>{};
    for (var at = 0; at < words.length; at += _perRequest) {
      final chunk = words.sublist(at, (at + _perRequest).clamp(0, words.length));
      try {
        final data = await ref.read(learnApiServiceProvider).fetchData(LearnDataKind.sentenceForm, [
          for (final w in chunk) (rowId: w.rowId, word: w.word.trim(), translation: w.translation.trim()),
        ]);
        for (final w in chunk) {
          if (data[w.rowId] case final d?) {
            if (sentenceWithForm(d.sentence, w.word, form: d.form) case final f?) out[w.rowId] = f;
          }
        }
      } catch (e) {
        debugPrint('gap-read: no AI sentences ($e)');
      }
    }
    return out;
  }

  /// Keeps on the words, in one write per collection ([homes] by rowId):
  /// [forms], the forms the AI found in their stored contexts, while the
  /// context still holds them; and [made], the AI sentences, as the contexts
  /// (kind ai) with their forms, where a word still has no context.
  Future<void> _storeWords(
      Map<String, String> forms, Map<String, PreparedSentence> made, Map<String, String> homes) async {
    final store = await ref.read(collectionStoreProvider.future);
    final ids = {...forms.keys, ...made.keys};
    for (final home in {for (final id in ids) homes[id]!}) {
      await store.update(home, (c) {
        for (final w in c.words) {
          if (forms[w.rowId] case final f? when placesOf(w.context, f).isNotEmpty) w.contextForm = f;
          final s = made[w.rowId];
          if (s == null || w.context.trim().isNotEmpty) continue;
          w
            ..context = s.sentence
            ..contextForm = s.form
            ..contextKind = ContextKind.ai
            ..contextTried = true;
        }
      });
    }
  }
}
