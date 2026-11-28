import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/subtitle_import_options.dart';
import '../../core/models/vocab_word.dart';
import '../../core/models/word_origin.dart';
import '../../core/models/word_pair.dart';
import '../../core/providers.dart';
import '../../core/services/ai_words_service.dart';
import '../../core/services/pdf_words_service.dart';
import 'pdf_import_flow.dart' show freshPdfWords;
import 'subtitle_import_flow.dart' show SubtitleFilmRow;
import 'widgets/ai_words_dialog.dart';
import 'widgets/pdf_progress_dialog.dart';
import 'widgets/vocab_result_dialog.dart';

/// The progress dialog's title while words are generated.
const aiWordsProgressTitle = 'Generating words…';

/// The Worker's bound on the collection words sent.
const aiWordsMaxCollectionWords = 500;

/// "Generate words with AI" (words-from-ai AC-02–AC-06), from the speed dial
/// to Done: the dialog (level from the PDF import's, and remembered there),
/// the PDF progress dialog over [AiWordsService.generate] (Cancel abandons
/// it, a failure says its [AiWordsMessages] text), then the PDF results
/// dialog named after the topic. Done adds the kept words the collection does
/// not hold through [addWords], each row with its example as an AI context,
/// or through [addWordsTo] when another collection was opened meanwhile.
Future<void> runAiWordsImport({
  required BuildContext context,
  required WidgetRef ref,
  required String? Function() currentCollectionId,
  required List<String> Function() collectionWords,
  required void Function(List<VocabWord> words, SubtitleFilmRow row) addWords,
  Future<void> Function(String collectionId, List<VocabWord> words, SubtitleFilmRow row)? addWordsTo,
}) async {
  void say(String message) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));

  final prefsNotifier = ref.read(pdfImportPrefsProvider.notifier);
  await prefsNotifier.loaded;
  if (!context.mounted) return;
  final request = await showAiWordsDialog(context, initialLevel: ref.read(pdfImportPrefsProvider).level);
  if (request == null || !context.mounted) return;
  final prefs = ref.read(pdfImportPrefsProvider);
  // Only the level changes: the PDF's maximum and Rules stay as they are.
  await prefsNotifier.recordUsed(prefs.maximum, request.level, prefs.rules);
  if (!context.mounted) return;

  final startedIn = currentCollectionId();
  final held = collectionWords();
  final stopwatch = Stopwatch()..start();
  final generated = ref
      .read(aiWordsServiceProvider)
      .generate(
        topic: request.topic,
        count: request.count,
        level: request.level.name,
        // The newest ones when the collection holds more than the Worker takes.
        collectionWords: held.length > aiWordsMaxCollectionWords
            ? held.sublist(held.length - aiWordsMaxCollectionWords)
            : held,
      )
      .whenComplete(stopwatch.stop);

  final outcome = await showPdfProgressDialog(context, words: generated, title: aiWordsProgressTitle);
  if (!context.mounted) return;
  final PdfWordsResult result;
  switch (outcome) {
    case PdfProgressCancelled():
      return;
    case PdfProgressFailed(:final error):
      debugPrint('AI words: $error');
      say(AiWordsMessages.of(error));
      return;
    case PdfProgressDone(result: final done):
      result = done;
  }

  final kept = await showPdfResultDialog(
    context,
    words: [
      for (final w in result.words)
        PdfResultWord(
            word: w.word, translation: w.translation, definition: w.definition, context: w.context, form: w.form),
    ],
    pdfName: request.topic,
    infoLine: pdfInfoLine(
      model: SubtitleModel.byId(result.model) ?? SubtitleModel.sonnet5,
      elapsed: stopwatch.elapsed,
      inputTokens: result.inputTokens,
      outputTokens: result.outputTokens,
    ),
  );
  if (kept == null || kept.isEmpty || !context.mounted) return;
  final fresh = freshPdfWords(kept, collectionWords());
  if (fresh == null) return;
  final (:words, contexts: examples, :forms) = fresh;
  WordPair row(WordPair r) => aiWordRow(r, examples, forms);
  if (startedIn != null && currentCollectionId() != startedIn) {
    await addWordsTo?.call(startedIn, words, row);
  } else {
    addWords(words, row);
  }
}

/// [row] with its example from [examples] (keyed by the lower-case word) as
/// a context the AI wrote, with the word's form there from [forms]; returns
/// the same row.
WordPair aiWordRow(WordPair row, Map<String, String> examples, [Map<String, String> forms = const {}]) {
  final key = row.word.trim().toLowerCase();
  final example = (examples[key] ?? '').trim();
  return row
    ..context = example
    ..contextForm = example.isEmpty ? null : forms[key]
    ..contextKind = example.isEmpty ? ContextKind.none : ContextKind.ai;
}
