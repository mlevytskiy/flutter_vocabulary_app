import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/models/subtitle_import_options.dart';
import '../../../core/models/vocab_word.dart';
import 'subtitle_poster.dart';
import '../../../core/services/quizlet_cards.dart';
import '../../../core/table/table_columns.dart';

String _formatDuration(Duration d) {
  final seconds = d.inMilliseconds / 1000;
  return '${seconds.toStringAsFixed(2)}s';
}

/// Shows the photo-analysis result dialog: timing info, the list of found
/// words (each removable before accepting), and a Done button. Resolves
/// with whatever words are left un-removed when the user taps Done, or
/// `null`/an empty list if none should be added -- the caller decides what
/// to do with that (see `_addWordsFromPhoto` at the words_screen.dart
/// call site).
Future<List<VocabWord>?> showVocabResultDialog(
  BuildContext context,
  List<VocabWord> words, {
  required Duration compressDuration,
  required Duration requestDuration,
  Duration? aiDuration,
}) {
  final timingLines = <String>[
    'Compressing photo: ${_formatDuration(compressDuration)}',
    'Sending & receiving response: ${_formatDuration(requestDuration)}',
    if (aiDuration != null)
      '  └ AI processing on server: ${_formatDuration(aiDuration)}',
  ];
  return _showResultDialog(
    context,
    words,
    headerText: timingLines.join('\n'),
    emptyMessage: 'No vocabulary words found in this photo.',
  );
}

/// The model · time · approximate cost line of a subtitle import (AC-21).
String subtitleInfoLine({
  required SubtitleModel model,
  required Duration elapsed,
  required int inputTokens,
  required int outputTokens,
}) {
  final cost =
      model.costUsd(inputTokens: inputTokens, outputTokens: outputTokens);
  final costText =
      cost < 0.001 ? '< \$0.001' : '≈ \$${cost.toStringAsFixed(3)}';
  return '${model.label} · ${_formatDuration(elapsed)} · $costText';
}

/// The translator · time line of a subtitle import translated on the phone.
String subtitleGoogleInfoLine(Duration elapsed) =>
    'Google Translate · ${_formatDuration(elapsed)}';

/// The same dialog after a subtitle import (words-from-subtitles): the
/// [infoLine] from [subtitleInfoLine] in place of the photo timing lines, and
/// its own message when no word qualified (AC-20).
Future<List<VocabWord>?> showSubtitleResultDialog(
  BuildContext context,
  List<VocabWord> words, {
  required String infoLine,
  String? title,
  String? imageUrl,
}) =>
    _showResultDialog(
      context,
      words,
      headerText: infoLine,
      setName: title,
      imageUrl: imageUrl,
      emptyMessage: 'No new words above your level in these subtitles.',
    );

/// The skipped-cards line of a Quizlet import (AC-09, AC-10).
String quizletSkippedLine(int skipped) =>
    '$skipped ${skipped == 1 ? 'card' : 'cards'} skipped: already in the collection, repeated or without text';

/// The same dialog after a Quizlet import: the set's [setName] on top, then
/// the "Read X of Y cards" line only when fewer cards were found than the set
/// states (AC-08), the skipped-cards line only when some were skipped, and
/// "No new words in this set." when nothing is left (AC-04b).
Future<List<VocabWord>?> showQuizletResultDialog(
  BuildContext context,
  QuizletProposal proposal, {
  required String setName,
}) =>
    _showResultDialog(
      context,
      proposal.words,
      headerText: [
        if (proposal.readLine != null) proposal.readLine!,
        if (proposal.skipped > 0) quizletSkippedLine(proposal.skipped),
      ].join('\n'),
      emptyMessage: 'No new words in this set.',
      setName: setName,
    );

/// The skipped-rows line of a table import (words-from-table AC-04, AC-05).
String tableSkippedLine(int skipped) =>
    '$skipped ${skipped == 1 ? 'row' : 'rows'} skipped: already in the collection, repeated, without a word or in another language';

/// The same dialog after a table import (words-from-table AC-03, AC-04,
/// AC-07): the [sheetName] on top, "Only the first 1 000 rows are read" when
/// the table was [truncated], the skipped-rows line only when rows were
/// skipped, and "No new words in this table." when nothing is left. Each row
/// shows the translation, definition and context the table gave; a context
/// is marked from the source.
Future<List<VocabWord>?> showTableResultDialog(
  BuildContext context,
  TableCandidates rows, {
  required String sheetName,
  required bool truncated,
}) {
  final skipped = rows.skipped + rows.skippedOtherLanguage;
  return _showResultDialog(
    context,
    [
      for (final r in rows.candidates)
        VocabWord(
          word: r.word,
          translation: r.translation.isEmpty ? null : r.translation,
          description: r.definition.isEmpty ? null : r.definition,
          context: r.context.isEmpty ? null : r.context,
          contextSource: r.context.isEmpty ? null : 'source',
        ),
    ],
    headerText: [
      if (truncated) 'Only the first 1 000 rows are read',
      if (skipped > 0) tableSkippedLine(skipped),
    ].join('\n'),
    emptyMessage: 'No new words in this table.',
    setName: sheetName,
  );
}

/// One word of the PDF results dialog (words-from-pdf AC-06, AC-21): a word
/// the learner highlighted ([highlight]) or one the AI picked. A highlight the
/// collection already holds ([inCollection]) stays listed, marked, and is
/// never added again.
class PdfResultWord {
  final String word;
  final String translation;
  final String definition;
  final String context;

  /// The word as [context] writes it, when known (gap-read word forms).
  final String? form;
  final bool highlight;
  final bool inCollection;

  const PdfResultWord({
    required this.word,
    this.translation = '',
    this.definition = '',
    this.context = '',
    this.form,
    this.highlight = false,
    this.inCollection = false,
  });

  VocabWord _toVocab() => VocabWord(
        word: word,
        translation: translation.isEmpty ? null : translation,
        description: definition.isEmpty ? null : definition,
        context: context.isEmpty ? null : context,
      );
}

/// The model · time · approximate cost line of a PDF import (AC-06), built as
/// the subtitle line is: the Sonnet 5 price is in [SubtitleModel]'s table.
String pdfInfoLine({
  required SubtitleModel model,
  required Duration elapsed,
  required int inputTokens,
  required int outputTokens,
}) =>
    subtitleInfoLine(
        model: model,
        elapsed: elapsed,
        inputTokens: inputTokens,
        outputTokens: outputTokens);

/// The same dialog after a PDF import: the [pdfName] on top, no poster, the
/// [infoLine] from [pdfInfoLine] under it. The [words] show in the order
/// given (highlights first, then the AI's). A highlight already in the
/// collection shows an "in collection" label and no remove control. Resolves
/// with the kept words that are not in the collection (AC-07), or `null` when
/// the dialog is closed without Done (AC-19).
Future<List<PdfResultWord>?> showPdfResultDialog(
  BuildContext context, {
  required List<PdfResultWord> words,
  required String pdfName,
  required String infoLine,
}) async {
  final vocab = {for (final w in words) w._toVocab(): w};
  final kept = await _showResultDialog(
    context,
    vocab.keys.toList(),
    headerText: infoLine,
    setName: pdfName,
    emptyMessage: 'No new words on these pages.',
    inCollection: {
      for (final e in vocab.entries)
        if (e.value.inCollection) e.key
    },
  );
  if (kept == null) return null;
  return [
    for (final v in kept)
      if (!vocab[v]!.inCollection) vocab[v]!
  ];
}

Future<List<VocabWord>?> _showResultDialog(
  BuildContext context,
  List<VocabWord> words, {
  required String headerText,
  required String emptyMessage,
  String? setName,
  String? imageUrl,
  Set<VocabWord> inCollection = const {},
}) {
  // Words the user hasn't crossed out; whatever is left here when the
  // dialog is closed gets added to the main screen.
  final remainingWords = List<VocabWord>.of(words);

  return showDialog<List<VocabWord>>(
    context: context,
    builder: (context) {
      return StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Vocabulary Found'),
            content: SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (imageUrl != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        children: [
                          SubtitlePoster(imageUrl),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (setName != null)
                                  Text(setName,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold)),
                                if (headerText.isNotEmpty)
                                  Text(headerText,
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: AppDecor.of(context).subtle)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    )
                  else ...[
                    if (setName != null) ...[
                      Text(setName,
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      SizedBox(height: headerText.isEmpty ? 12 : 4),
                    ],
                    if (headerText.isNotEmpty) ...[
                      Text(
                        headerText,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppDecor.of(context).subtle,
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ],
                  Flexible(
                    child: remainingWords.isEmpty
                        ? Text(emptyMessage)
                        : ListView.separated(
                            shrinkWrap: true,
                            itemCount: remainingWords.length +
                                (inCollection.isNotEmpty &&
                                        remainingWords
                                            .every(inCollection.contains)
                                    ? 1
                                    : 0),
                            separatorBuilder: (_, __) => const Divider(),
                            itemBuilder: (context, index) {
                              if (index == remainingWords.length)
                                return Text(emptyMessage);
                              final w = remainingWords[index];
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.only(top: 12),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          if (inCollection.contains(w))
                                            Text.rich(TextSpan(children: [
                                              TextSpan(
                                                text: w.word,
                                                style: const TextStyle(
                                                    fontWeight:
                                                        FontWeight.bold),
                                              ),
                                              TextSpan(
                                                text: '  in collection',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .onSurfaceVariant,
                                                ),
                                              ),
                                            ]))
                                          else
                                            Text(
                                              w.word,
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.bold),
                                            ),
                                          if (w.translation != null)
                                            Text(
                                                'Translation: ${w.translation}'),
                                          if (w.description != null)
                                            Text(
                                                'Definition: ${w.description}'),
                                          if (w.context != null)
                                            Text(
                                              'Context: ${w.context}',
                                              style: const TextStyle(
                                                  fontStyle: FontStyle.italic),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  if (!inCollection.contains(w))
                                    IconButton(
                                      icon: Icon(Icons.close,
                                          color:
                                              AppDecor.of(context).strongIcon),
                                      tooltip: 'Skip this word',
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () {
                                        setDialogState(() {
                                          remainingWords.removeAt(index);
                                        });
                                      },
                                    ),
                                ],
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, remainingWords),
                child: const Text('Done'),
              ),
            ],
          );
        },
      );
    },
  );
}
