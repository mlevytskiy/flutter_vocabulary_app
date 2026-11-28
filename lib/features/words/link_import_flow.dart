import 'dart:async';

import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/link/link_fetcher.dart';
import '../../core/link/link_import_messages.dart';
import '../../core/link/link_page_reader.dart';
import '../../core/models/session_source.dart';
import '../../core/models/vocab_word.dart';
import '../../core/models/word_origin.dart';
import '../../core/models/word_pair.dart';
import '../../core/pdf/pdf_highlights.dart';
import '../../core/pdf/pdf_text_rules.dart';
import '../../core/providers.dart';
import '../../core/table/table_columns.dart';
import '../../core/table/table_csv.dart';
import '../../core/table/table_text.dart';
import 'pdf_import_flow.dart';
import 'subtitle_import_flow.dart' show SubtitleFilmRow;
import 'widgets/link_dialog.dart';
import 'widgets/link_opening_dialog.dart';
import 'widgets/link_text_view.dart';
import 'widgets/pdf_progress_dialog.dart' show pdfProgressPageTitle;
import 'widgets/pdf_highlight_view.dart';
import 'widgets/pdf_settings_dialog.dart';
import 'widgets/table_columns_dialog.dart';
import 'widgets/vocab_result_dialog.dart' show PdfResultWord, showTableResultDialog;
import 'words_notifier.dart';

/// The web-page source a page import's Done puts its words under
/// (words-from-link AC-13, ADR-0006): the cleaned page title or the host,
/// the final address and the page's text (kept on the phone only, AC-12).
typedef LinkPageSource = ({String name, String url, String fullText});

/// The table source a table import's Done puts its rows under
/// (words-from-table AC-09): a link source named after the sheet, with the
/// address [LinkTable.keepUrl], joined by [linkSourceKey].
typedef LinkTableSource = ({String name, String url});

/// One link import (words-from-link sad §6, L12), from the speed dial to
/// Done: the link dialog (prefilled from the clipboard, AC-01; a non-public
/// address refused, AC-05), "Opening link…" while [LinkFetcher.probe] runs
/// and, for a page, [LinkPageReader.read] (both from their providers; tests
/// override them) with the reader's page inside the
/// dialog (Cancel stops both silently, AC-11). A PDF goes on in the PDF
/// import from its bytes ([runPdfImportFromBytes], AC-02, AC-03). A page
/// goes to the web settings ↔ text view loop (Back keeps the settings and
/// the highlights), then Get words sends the chosen paragraphs through the
/// PDF import's shared progress → results ([pickPdfWords]); Done adds rows
/// with the link origin and their sentences through [addPageWords], or
/// [addPageWordsTo] when another collection was opened since Get words.
/// A table (words-from-table) is read on the phone, then the "Words from
/// table" dialog, the results and Done through [addTableWords] (or
/// [addTableWordsTo] when another collection was opened meanwhile); no AI.
/// Every failure says its [LinkImportMessages] text; nothing counts toward
/// the allowance before Get words (AC-15).
Future<void> runLinkImport({
  required BuildContext context,
  required WidgetRef ref,
  required String? Function() currentCollectionId,
  required List<String> Function() collectionWords,
  required PdfAdded Function(
          List<VocabWord> words, String pdfName, String pictureFileName, SubtitleFilmRow pdfRow, String? fileUrl)
      addPdfWords,
  Future<PdfAdded> Function(String collectionId, List<VocabWord> words, String pdfName, String pictureFileName,
          SubtitleFilmRow pdfRow, String? fileUrl)?
      addPdfWordsTo,
  required void Function(List<VocabWord> words, LinkPageSource source, SubtitleFilmRow row) addPageWords,
  Future<void> Function(String collectionId, List<VocabWord> words, LinkPageSource source, SubtitleFilmRow row)?
      addPageWordsTo,
  void Function(List<VocabWord> words, LinkTableSource source, SubtitleFilmRow row)? addTableWords,
  Future<void> Function(String collectionId, List<VocabWord> words, LinkTableSource source, SubtitleFilmRow row)?
      addTableWordsTo,
  Future<String?> Function()? readClipboard,
  PdfFileOpener? openPdf,
}) async {
  void say(String message) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));

  final clip = await (readClipboard ?? _readClipboard)();
  if (!context.mounted) return;
  final link = await showLinkDialog(context, clipboardText: clip);
  if (link == null || !context.mounted) return;

  final probeWith = ref.read(linkFetcherProvider);
  final pageReader = ref.read(linkPageReaderProvider);
  final cancel = CancelToken();

  Future<_Opened> open() async {
    final probe = await probeWith.probe(link, cancel: cancel);
    switch (probe) {
      case LinkFailure(:final kind):
        return _Failed(_probeMessage(kind));
      case LinkPdf():
        return _Pdf(probe);
      case LinkTable():
        return _Table(probe);
      case LinkPage(:final finalUrl, :final remaining):
        if (cancel.isCancelled) return const _Failed(null);
        final read = await pageReader.read(finalUrl, budget: remaining, cancel: cancel.whenCancelled);
        return switch (read) {
          // The page's own final address (location.href) when known (AC-13).
          LinkPageText(:final url) => _Page(read, url ?? finalUrl),
          LinkPageFailure(:final reason) => _Failed(_readMessage(reason)),
        };
    }
  }

  final outcome = await showLinkOpeningDialog<_Opened>(
    context,
    work: open(),
    onCancel: cancel.cancel,
    hidden: LinkPageReaderHost(reader: pageReader),
  );
  if (!context.mounted) return;
  final opened = switch (outcome) {
    LinkOpened(:final value) => value,
    LinkOpenFailed() => const _Failed(LinkImportMessages.cannotOpen),
    LinkOpenCancelled() => null,
  };
  switch (opened) {
    case null:
      return; // AC-11: back on the Words screen, nothing said.
    case _Failed(:final message):
      if (message != null) say(message);
      return;
    case _Pdf(:final pdf):
      return runPdfImportFromBytes(
        context: context,
        ref: ref,
        bytes: pdf.bytes,
        name: pdf.name,
        linkUrl: pdf.keepUrl,
        currentCollectionId: currentCollectionId,
        collectionWords: collectionWords,
        addWords: addPdfWords,
        addWordsTo: addPdfWordsTo,
        openPdf: openPdf,
      );
    case _Table(:final table):
      return _runTable(
        context: context,
        table: table,
        currentCollectionId: currentCollectionId,
        collectionWords: collectionWords,
        addTableWords: addTableWords,
        addTableWordsTo: addTableWordsTo,
        say: say,
      );
    case _Page(:final page, :final url):
      return _runPage(
        context: context,
        ref: ref,
        page: page,
        url: url,
        currentCollectionId: currentCollectionId,
        collectionWords: collectionWords,
        addPageWords: addPageWords,
        addPageWordsTo: addPageWordsTo,
        say: say,
      );
  }
}

Future<void> _runPage({
  required BuildContext context,
  required WidgetRef ref,
  required LinkPageText page,
  required Uri url,
  required String? Function() currentCollectionId,
  required List<String> Function() collectionWords,
  required void Function(List<VocabWord>, LinkPageSource, SubtitleFilmRow) addPageWords,
  required Future<void> Function(String, List<VocabWord>, LinkPageSource, SubtitleFilmRow)? addPageWordsTo,
  required void Function(String) say,
}) async {
  final prefsNotifier = ref.read(pdfImportPrefsProvider.notifier);
  await prefsNotifier.loaded;
  // The coach card shows once, on the first view of this import, while due.
  final coach = ref.read(highlightCoachSeenProvider.notifier);
  await coach.loaded;
  var showCoach = coach.due;
  if (!context.mounted) return;
  final title = page.title.trim();
  final name = title.isEmpty ? url.host : title;
  // Only for this import (words-from-pdf AC-18): never saved on the phone.
  var highlights = PdfHighlights.empty;

  // Settings ↔ text view, until Get words (Back keeps both).
  PdfImportSettings? settings;
  while (true) {
    settings = await showWebPageSettingsDialog(
      context,
      pageTitle: name,
      paragraphs: page.paragraphs,
      initial: ref.read(pdfImportPrefsProvider),
      previous: settings,
    );
    if (settings == null || !context.mounted) return;
    if (showCoach) unawaited(coach.recordShown());
    final view = await showLinkTextView(
      context,
      showCoach: showCoach,
      title: name,
      host: url.host,
      paragraphs: page.paragraphs,
      headings: page.headings,
      settings: settings,
      initial: highlights,
      collectionWords: collectionWords(),
    );
    showCoach = false;
    highlights = view.highlights;
    if (!context.mounted) return;
    if (view is PdfGetWords) break;
  }

  final text = linkChosenText(page.paragraphs, settings.pageFrom, settings.pageTo);
  final picked = await pickPdfWords(
    context: context,
    ref: ref,
    settings: settings,
    text: text,
    highlights: highlights,
    sourceName: name,
    currentCollectionId: currentCollectionId,
    collectionWords: collectionWords,
    say: say,
    progressTitle: pdfProgressPageTitle,
  );
  if (picked == null || !context.mounted) return;
  final fresh = freshPdfWords(picked.kept, collectionWords());
  if (fresh == null) return;
  final (:words, :contexts, :forms) = fresh;
  final LinkPageSource source = (name: name, url: url.toString(), fullText: text);
  WordPair row(WordPair r) => linkRow(r, pageName: name, contexts: contexts, forms: forms);

  final startedIn = picked.startedIn;
  if (startedIn != null && currentCollectionId() != startedIn) {
    // Another collection was opened since Get words (words-from-pdf AC-20).
    await addPageWordsTo?.call(startedIn, words, source, row);
  } else {
    addPageWords(words, source, row);
  }
}

/// A table import (words-from-table sad §6): the CSV is read (no rows, or
/// only a header, says so, AC-07), the "Words from table" dialog maps the columns, the rows
/// with a word go to the results dialog (AC-03, AC-04) and Done adds the
/// kept ones the collection does not hold, each row with the link origin
/// named after the sheet and its context from the source.
Future<void> _runTable({
  required BuildContext context,
  required LinkTable table,
  required String? Function() currentCollectionId,
  required List<String> Function() collectionWords,
  required void Function(List<VocabWord>, LinkTableSource, SubtitleFilmRow)? addTableWords,
  required Future<void> Function(String, List<VocabWord>, LinkTableSource, SubtitleFilmRow)? addTableWordsTo,
  required void Function(String) say,
}) async {
  final startedIn = currentCollectionId();
  // A table over 64 KB (up to 5 MB) is read in an isolate (compute), off the
  // UI thread; a smaller one reads faster than an isolate starts.
  final download = (bytes: table.bytes, charset: table.charset);
  final data = table.bytes.length < linkTableIsolateBytes
      ? readLinkTable(download)
      : await compute(readLinkTable, download);
  if (!context.mounted) return;
  // A header alone has no rows to read either.
  if (data.rows.isEmpty || (data.rows.length == 1 && guessHeader(data))) {
    say(LinkImportMessages.noRows);
    return;
  }
  final mapping = await showTableColumnsDialog(context, name: table.name, data: data);
  if (mapping == null || !context.mounted) return;
  final rows = tableCandidates(data, mapping.columns, mapping.header, collectionWords());
  final dataRows = data.rows.length - (mapping.header ? 1 : 0);
  final kept = await showTableResultDialog(
    context,
    rows,
    sheetName: table.name,
    truncated: data.truncated || dataRows > maxTableRows - 1,
  );
  if (kept == null || kept.isEmpty || !context.mounted) return;
  final fresh = freshPdfWords([
    for (final w in kept)
      PdfResultWord(
        word: w.word,
        translation: w.translation ?? '',
        definition: w.description ?? '',
        context: w.context ?? '',
      ),
  ], collectionWords());
  if (fresh == null) return;
  final (:words, :contexts, forms: _) = fresh;
  final LinkTableSource source = (name: table.name, url: table.keepUrl);
  WordPair row(WordPair r) => linkRow(r, pageName: table.name, contexts: contexts);
  if (startedIn != null && currentCollectionId() != startedIn) {
    await addTableWordsTo?.call(startedIn, words, source, row);
  } else {
    addTableWords?.call(words, source, row);
  }
}

/// From this many bytes a table is read in an isolate.
const linkTableIsolateBytes = 64 * 1024;

/// A table download's bytes, decoded by its charset (else guessed,
/// [decodeTableBytes]), read as a table; top level so [compute] can run it
/// in an isolate.
TableData readLinkTable(({Uint8List bytes, String? charset}) download) =>
    readCsvTable(decodeTableBytes(download.bytes, download.charset));

/// The clean text of paragraphs [from]–[to] (1-based), a blank line between
/// paragraphs, as a PDF's pages.
String linkChosenText(List<String> paragraphs, int from, int to) => [
      for (var i = from; i <= to && i <= paragraphs.length; i++)
        if (cleanText(paragraphs[i - 1]).isNotEmpty) cleanText(paragraphs[i - 1]),
    ].join('\n\n');

/// [row] with the link origin named [pageName] and, as its `source`
/// context, the sentence the word came from in [contexts] (keyed by the
/// lower-case word); returns the same row.
WordPair linkRow(WordPair row,
    {required String pageName, required Map<String, String> contexts, Map<String, String> forms = const {}}) {
  final key = row.word.trim().toLowerCase();
  final sentence = (contexts[key] ?? '').trim();
  return row
    ..origin = (WordOrigin()
      ..typeOfSource = SourceType.link
      ..movieName = pageName)
    ..context = sentence
    ..contextForm = sentence.isEmpty ? null : forms[key]
    ..contextKind = sentence.isEmpty ? ContextKind.none : ContextKind.source;
}

/// The source id a page import's Done puts its words under in the open
/// collection: a web-page source joined by [linkSourceKey] (AC-13).
String putLinkPageSource(WordsNotifier notifier, LinkPageSource page) =>
    notifier.upsertLinkSource(SourceKind.link, page.name, page.url, fullText: page.fullText);

/// [putLinkPageSource] for a late Done into [collectionId].
Future<bool> addLinkPageWordsTo(
        WordsNotifier notifier, String collectionId, List<WordPair> rows, LinkPageSource page) =>
    notifier.addWordsTo(collectionId, rows,
        link: (kind: SourceKind.link, name: page.name, url: page.url, pictureFileName: null),
        linkFullText: page.fullText);

/// The source id a table import's Done puts its rows under in the open
/// collection: a link source joined by [linkSourceKey] (words-from-table
/// AC-09), no page text.
String putLinkTableSource(WordsNotifier notifier, LinkTableSource table) =>
    notifier.upsertLinkSource(SourceKind.link, table.name, table.url);

/// [putLinkTableSource] for a late Done into [collectionId].
Future<bool> addLinkTableWordsTo(
        WordsNotifier notifier, String collectionId, List<WordPair> rows, LinkTableSource table) =>
    notifier.addWordsTo(collectionId, rows,
        link: (kind: SourceKind.link, name: table.name, url: table.url, pictureFileName: null));

String? _probeMessage(LinkFailureKind kind) => switch (kind) {
      LinkFailureKind.unsafe => LinkImportMessages.notWebLink,
      LinkFailureKind.cannotOpen => LinkImportMessages.cannotOpen,
      LinkFailureKind.notShared => LinkImportMessages.notShared,
      LinkFailureKind.notPdfDrive => LinkImportMessages.notPdfDrive,
      LinkFailureKind.driveBlocked => LinkImportMessages.driveBlocked,
      LinkFailureKind.tooLarge => LinkImportMessages.tooLarge,
      LinkFailureKind.timedOut => LinkImportMessages.timedOut,
      LinkFailureKind.cancelled => null,
      LinkFailureKind.excel => LinkImportMessages.excel,
      LinkFailureKind.sheetNotShared => LinkImportMessages.sheetNotShared,
      LinkFailureKind.tableTooLarge => LinkImportMessages.tableTooLarge,
    };

String? _readMessage(LinkPageFailureReason reason) => switch (reason) {
      LinkPageFailureReason.unsafe => LinkImportMessages.notWebLink,
      LinkPageFailureReason.cannotOpen => LinkImportMessages.cannotOpen,
      LinkPageFailureReason.wall => LinkImportMessages.wall,
      LinkPageFailureReason.noText => LinkImportMessages.noText,
      LinkPageFailureReason.timedOut => LinkImportMessages.timedOut,
      LinkPageFailureReason.cancelled => null,
    };

Future<String?> _readClipboard() async {
  try {
    return (await Clipboard.getData(Clipboard.kTextPlain))?.text;
  } catch (_) {
    return null;
  }
}

/// What "Opening link…" found.
sealed class _Opened {
  const _Opened();
}

final class _Pdf extends _Opened {
  const _Pdf(this.pdf);
  final LinkPdf pdf;
}

final class _Table extends _Opened {
  const _Table(this.table);
  final LinkTable table;
}

final class _Page extends _Opened {
  const _Page(this.page, this.url);
  final LinkPageText page;
  final Uri url;
}

/// A failure with its message; null when cancelled (nothing said).
final class _Failed extends _Opened {
  const _Failed(this.message);
  final String? message;
}
