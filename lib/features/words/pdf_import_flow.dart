import 'dart:async';
import 'dart:io' show File;
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdfrx/pdfrx.dart' show pdfrxFlutterInitialize;

import '../../core/link/link_rules.dart';
import '../../core/models/session_source.dart';
import '../../core/models/subtitle_import_options.dart';
import '../../core/models/vocab_word.dart';
import '../../core/models/word_origin.dart';
import '../../core/models/word_pair.dart';
import '../../core/pdf/pdf_document_reader.dart';
import '../../core/pdf/pdf_highlights.dart';
import '../../core/pdf/pdf_ligatures.dart';
import '../../core/pdf/pdf_text_rules.dart';
import '../../core/providers.dart';
import '../../core/services/pdf_words_service.dart';
import 'subtitle_import_flow.dart' show SubtitleFilmRow;
import 'widgets/pdf_highlight_view.dart';
import 'widgets/pdf_page_view.dart';
import 'widgets/pdf_progress_dialog.dart';
import 'widgets/pdf_settings_dialog.dart';
import 'widgets/vocab_result_dialog.dart';
import 'words_notifier.dart';

/// The largest PDF accepted (spec AC-13, §6).
const pdfMaxFileBytes = 50 * 1024 * 1024;

/// What the PDF import needs from an opened PDF: its pages' text, the
/// first-page picture and the pages to highlight on. A fake in tests.
abstract interface class PdfImportFile {
  int get pageCount;

  /// Page [page]'s raw text (1-based); null when it cannot be read.
  Future<String?> pageText(int page);

  Future<Uint8List?> firstPageJpeg();

  /// The highlight view's body.
  Widget pages(BuildContext context, PdfPageViewHooks hooks);

  void dispose();
}

/// Opens the chosen bytes: a usable [PdfImportFile], or the [PdfOpenResult]
/// that says why not.
typedef PdfFileOpener = Future<({PdfImportFile? file, PdfOpenResult? failure})> Function(
    Uint8List bytes, String fileName);

/// Where Done put the words: under a new PDF source with the new first-page
/// picture, under an existing one that keeps its own, or nowhere (the start
/// collection was erased, AC-20).
enum PdfAdded { newPicture, oldPicture, nothing }

/// One PDF import (words-from-pdf sad §6), from the speed dial to Done: the
/// file chooser, the size and open checks (AC-13), the settings dialog with
/// the saved prefs and the highlight view — Back goes from the view to the
/// settings with both kept (AC-24); the highlights live only in this import
/// and are never saved on the phone (AC-18) — then the progress dialog while [PdfWordsService]
/// picks (Cancel abandons it, AC-24), then the results dialog. Only Done with
/// kept words changes a collection: through [addWords], or [addWordsTo] when
/// another collection was opened since Get words (AC-20); each row gets the
/// PDF origin and its sentence ([pdfRow]); the first-page picture is kept
/// for the source, and a link to the picked file ([pdfFileUrl]) — never a
/// copy — so Notes can open it later (owner, 2026-11-20, AC-27). Every other
/// ending leaves the collection as it was.
Future<void> runPdfImport({
  required BuildContext context,
  required WidgetRef ref,
  required String? Function() currentCollectionId,
  required List<String> Function() collectionWords,
  required PdfAdded Function(
          List<VocabWord> words, String pdfName, String pictureFileName, SubtitleFilmRow pdfRow, String? fileUrl)
      addWords,
  Future<PdfAdded> Function(String collectionId, List<VocabWord> words, String pdfName, String pictureFileName,
          SubtitleFilmRow pdfRow, String? fileUrl)?
      addWordsTo,
  Future<XFile?> Function()? pickFile,
  PdfFileOpener? openPdf,
}) async {
  final file = await (pickFile ?? _pickPdf)();
  if (file == null || !context.mounted) return;
  void say(String message) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));

  final size = await file.length();
  if (!context.mounted) return;
  if (size > pdfMaxFileBytes) return say(PdfImportMessages.tooLarge);

  final bytes = await file.readAsBytes();
  if (!context.mounted) return;
  await _openAndRun(
    context: context,
    ref: ref,
    bytes: bytes,
    fileName: file.name,
    fileUrl: pdfFileUrl(file.path),
    currentCollectionId: currentCollectionId,
    collectionWords: collectionWords,
    addWords: addWords,
    addWordsTo: addWordsTo,
    openPdf: openPdf,
    say: say,
  );
}

/// The PDF import from a PDF a link sent (words-from-link L10, AC-02, AC-03):
/// the [bytes] already downloaded, the file [name] and the [linkUrl] the
/// source keeps (ADR-0006). It starts at the same open checks and settings
/// dialog as [runPdfImport] and ends with the same progress → results → Done;
/// at Done [addWords] / [addWordsTo] get [linkUrl] in the place of the file
/// link, so the words go under a PDF source joined by [linkSourceKey]
/// ([putPdfImportSource], [addPdfImportWordsTo]). The bytes are kept only for
/// this import.
Future<void> runPdfImportFromBytes({
  required BuildContext context,
  required WidgetRef ref,
  required Uint8List bytes,
  required String name,
  required String linkUrl,
  required String? Function() currentCollectionId,
  required List<String> Function() collectionWords,
  required PdfAdded Function(
          List<VocabWord> words, String pdfName, String pictureFileName, SubtitleFilmRow pdfRow, String? fileUrl)
      addWords,
  Future<PdfAdded> Function(String collectionId, List<VocabWord> words, String pdfName, String pictureFileName,
          SubtitleFilmRow pdfRow, String? fileUrl)?
      addWordsTo,
  PdfFileOpener? openPdf,
}) async {
  void say(String message) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  if (bytes.length > pdfMaxFileBytes) return say(PdfImportMessages.tooLarge);
  await _openAndRun(
    context: context,
    ref: ref,
    bytes: bytes,
    fileName: name,
    fileUrl: linkUrl,
    currentCollectionId: currentCollectionId,
    collectionWords: collectionWords,
    addWords: addWords,
    addWordsTo: addWordsTo,
    openPdf: openPdf,
    say: say,
  );
}

/// The open checks (AC-13: password, damaged, no text), then [_run].
Future<void> _openAndRun({
  required BuildContext context,
  required WidgetRef ref,
  required Uint8List bytes,
  required String fileName,
  required String? fileUrl,
  required String? Function() currentCollectionId,
  required List<String> Function() collectionWords,
  required PdfAdded Function(List<VocabWord>, String, String, SubtitleFilmRow, String?) addWords,
  required Future<PdfAdded> Function(String, List<VocabWord>, String, String, SubtitleFilmRow, String?)? addWordsTo,
  required PdfFileOpener? openPdf,
  required void Function(String) say,
}) async {
  final opened = await (openPdf ?? _openWithPdfrx)(bytes, fileName);
  if (!context.mounted) {
    opened.file?.dispose();
    return;
  }
  final pdf = opened.file;
  if (pdf == null) {
    return say(switch (opened.failure) {
      PdfPasswordProtected() => PdfImportMessages.passwordProtected,
      PdfNoText() => PdfImportMessages.noText,
      _ => PdfImportMessages.cannotOpen,
    });
  }

  try {
    await _run(
      context: context,
      ref: ref,
      pdf: pdf,
      fileName: fileName,
      fileUrl: fileUrl,
      currentCollectionId: currentCollectionId,
      collectionWords: collectionWords,
      addWords: addWords,
      addWordsTo: addWordsTo,
      say: say,
    );
  } finally {
    pdf.dispose();
  }
}

Future<void> _run({
  required BuildContext context,
  required WidgetRef ref,
  required PdfImportFile pdf,
  required String fileName,
  required String? fileUrl,
  required String? Function() currentCollectionId,
  required List<String> Function() collectionWords,
  required PdfAdded Function(List<VocabWord>, String, String, SubtitleFilmRow, String?) addWords,
  required Future<PdfAdded> Function(String, List<VocabWord>, String, String, SubtitleFilmRow, String?)? addWordsTo,
  required void Function(String) say,
}) async {
  final pdfName = pdfNameOf(fileName);
  final prefsNotifier = ref.read(pdfImportPrefsProvider.notifier);
  await prefsNotifier.loaded;
  // The coach card shows once, on the first view of this import, while due.
  final coach = ref.read(highlightCoachSeenProvider.notifier);
  await coach.loaded;
  var showCoach = coach.due;
  if (!context.mounted) return;
  // Only for this import (owner, 2026-11-20, AC-18): never saved on the phone.
  var highlights = PdfHighlights.empty;
  // This PDF's private-use ligatures ("ff", "tt"…), from all its pages, so
  // highlights and the sent text read the same letters (owner, 2026-11-20).
  final ligatures = await _ligaturesOf(pdf);
  if (!context.mounted) return;

  // Settings ↔ highlight view, until Get words (AC-24: Back keeps both).
  PdfImportSettings? settings;
  String text;
  while (true) {
    settings = await showPdfSettingsDialog(
      context,
      fileName: pdfName,
      pageCount: pdf.pageCount,
      initial: ref.read(pdfImportPrefsProvider),
      previous: settings,
    );
    if (settings == null || !context.mounted) return;
    text = await _chosenText(pdf, settings.pageFrom, settings.pageTo, ligatures);
    if (!context.mounted) return;
    if (showCoach) unawaited(coach.recordShown());
    final view = await showPdfHighlightView(
      context,
      showCoach: showCoach,
      fileName: pdfName,
      pageCount: pdf.pageCount,
      maximum: settings.maximum,
      initial: highlights,
      collectionWords: collectionWords(),
      chosenTextLength: text.length,
      pageView: (context, hooks) => pdf.pages(
        context,
        PdfPageViewHooks(
          highlights: hooks.highlights,
          onHighlightsChanged: (h) {
            hooks.onHighlightsChanged(h);
            highlights = h;
          },
          onTooManyWords: hooks.onTooManyWords,
          onPageChanged: hooks.onPageChanged,
          ligatures: ligatures,
        ),
      ),
    );
    showCoach = false;
    highlights = view.highlights;
    if (!context.mounted) return;
    if (view is PdfGetWords) break;
  }

  final picked = await pickPdfWords(
    context: context,
    ref: ref,
    settings: settings,
    text: text,
    highlights: highlights,
    sourceName: pdfName,
    currentCollectionId: currentCollectionId,
    collectionWords: collectionWords,
    say: say,
  );
  if (picked == null || !context.mounted) return;
  final (:kept, :startedIn) = picked;

  final photos = ref.read(sourcePhotoStoreProvider);
  final jpeg = await pdf.firstPageJpeg();
  final picture = jpeg == null ? null : await photos.keep(jpeg);
  if (!context.mounted) {
    if (picture != null) await photos.delete(picture);
    return;
  }
  final fresh = freshPdfWords(kept, collectionWords());
  if (fresh == null) return;
  final (:words, :contexts, :forms) = fresh;
  WordPair row(WordPair r) => pdfRow(r, pdfName: pdfName, contexts: contexts, forms: forms);
  final pictureFileName = picture?.fileName ?? '';

  final PdfAdded added;
  if (startedIn != null && currentCollectionId() != startedIn) {
    // Another collection was opened since Get words (AC-20, ADR-0006).
    added = await addWordsTo?.call(startedIn, words, pdfName, pictureFileName, row, fileUrl) ?? PdfAdded.nothing;
  } else {
    added = addWords(words, pdfName, pictureFileName, row, fileUrl);
  }
  if (added != PdfAdded.newPicture && picture != null) await photos.delete(picture);
}

/// The shared tail of a PDF or web-page import from Get words (words-from-pdf
/// sad §6; words-from-link L12): the used settings are recorded, [text] and
/// every highlight go to [PdfWordsService] behind the progress dialog
/// (Cancel abandons it), a failure says its message, then the results dialog
/// named [sourceName]. Returns the kept words and the collection Get words
/// started in; null when nothing is to be added (AC-19).
Future<({List<PdfResultWord> kept, String? startedIn})?> pickPdfWords({
  required BuildContext context,
  required WidgetRef ref,
  required PdfImportSettings settings,
  required String text,
  required PdfHighlights highlights,
  required String sourceName,
  required String? Function() currentCollectionId,
  required List<String> Function() collectionWords,
  required void Function(String) say,
  String progressTitle = pdfProgressTitle,
}) async {
  await ref.read(pdfImportPrefsProvider.notifier).recordUsed(settings.maximum, settings.level, settings.rules);
  if (!context.mounted) return null;
  final startedIn = currentCollectionId();
  final stopwatch = Stopwatch()..start();
  final request = ref
      .read(pdfWordsServiceProvider)
      .pickWords(
        text: text,
        // Every highlight, the ones outside the chosen pages too (AC-12b).
        highlights: [for (final e in highlights.entries) (text: e.text, sentence: e.sentence)],
        rules: settings.rules,
        // The Worker accepts the level in lower case only ("b2").
        level: settings.level.name,
        maximum: settings.maximum,
        collectionWords: pdfCollectionWordsToSend(collectionWords(), highlights: highlights, text: text),
      )
      .whenComplete(stopwatch.stop);

  final outcome = await showPdfProgressDialog(context, words: request, title: progressTitle);
  if (!context.mounted) return null;
  final PdfWordsResult result;
  switch (outcome) {
    case PdfProgressCancelled():
      debugPrint('PDF: cancelled');
      return null;
    case PdfProgressFailed(:final error):
      debugPrint('PDF: $error');
      say(switch (error) {
        PdfWordsException(error: PdfWordsError.noEnglish) => PdfImportMessages.noEnglish,
        PdfWordsException(error: PdfWordsError.tooManyImports) => PdfImportMessages.tooManyImports,
        PdfWordsException(error: PdfWordsError.tooLong) => PdfImportMessages.tooLong,
        PdfWordsException(error: PdfWordsError.timedOut) => PdfImportMessages.timedOut,
        PdfWordsException(error: PdfWordsError.tooMuchText) => PdfImportMessages.tooMuchText,
        PdfWordsException(error: PdfWordsError.noConnection) => PdfImportMessages.noConnection,
        _ => PdfImportMessages.notPicked,
      });
      return null;
    case PdfProgressDone(result: final done):
      result = done;
  }

  final kept = await showPdfResultDialog(
    context,
    words: [
      for (final w in result.words)
        PdfResultWord(
          word: w.word,
          translation: w.translation,
          definition: w.definition,
          context: w.context,
          form: w.form,
          highlight: w.highlight,
          inCollection: w.inCollection,
        ),
    ],
    pdfName: sourceName,
    infoLine: pdfInfoLine(
      model: SubtitleModel.byId(result.model) ?? SubtitleModel.sonnet5,
      elapsed: stopwatch.elapsed,
      inputTokens: result.inputTokens,
      outputTokens: result.outputTokens,
    ),
  );
  if (kept == null || kept.isEmpty || !context.mounted) return null;
  return (kept: kept, startedIn: startedIn);
}

/// The [kept] words the collection does not hold yet (AC-21) as rows to add,
/// with each one's sentence and the word's form there (when known), keyed by
/// the lower-case word; null when none.
({List<VocabWord> words, Map<String, String> contexts, Map<String, String> forms})? freshPdfWords(
    List<PdfResultWord> kept, List<String> collectionWords) {
  // AC-21: a word the collection already holds is never added twice.
  final held = {for (final w in collectionWords) w.trim().toLowerCase()};
  final fresh = [for (final w in kept) if (!held.contains(w.word.trim().toLowerCase())) w];
  if (fresh.isEmpty) return null;
  final words = [
    for (final w in fresh)
      VocabWord(
        word: w.word,
        translation: w.translation.isEmpty ? null : w.translation,
        description: w.definition.isEmpty ? null : w.definition,
        context: w.context.isEmpty ? null : w.context,
      ),
  ];
  final contexts = {for (final w in fresh) w.word.trim().toLowerCase(): w.context};
  final forms = {
    for (final w in fresh)
      if (w.form case final f? when f.trim().isNotEmpty) w.word.trim().toLowerCase(): f,
  };
  return (words: words, contexts: contexts, forms: forms);
}

/// The private-use ligatures of every page of [pdf] ([resolvePdfLigatures]).
Future<PdfLigatures> _ligaturesOf(PdfImportFile pdf) async {
  final texts = <String>[];
  for (var p = 1; p <= pdf.pageCount; p++) {
    final raw = await pdf.pageText(p);
    if (raw != null) texts.add(raw);
  }
  return resolvePdfLigatures(texts, pdfLigatureDictionary);
}

/// The clean text of pages [from]–[to], a blank line between pages.
Future<String> _chosenText(PdfImportFile pdf, int from, int to, PdfLigatures ligatures) async {
  final pages = <String>[];
  for (var p = from; p <= to; p++) {
    final raw = await pdf.pageText(p);
    final clean = raw == null ? '' : cleanText(raw, ligatures: ligatures);
    if (clean.isNotEmpty) pages.add(clean);
  }
  return pages.join('\n\n');
}

/// The most collection words one import sends (contracts/openapi.yaml).
const pdfMaxCollectionWords = 500;

/// The collection words worth sending with an import (AC-21): those among
/// [highlights] or on the chosen pages' [text] (a phrase as a run of its
/// words), compared trimmed and case-insensitive; trimmed, at most
/// [pdfMaxCollectionWords] of at most 500 characters each.
List<String> pdfCollectionWordsToSend(
  Iterable<String> collection, {
  required PdfHighlights highlights,
  required String text,
}) {
  List<String> tokensOf(String s) => [for (final m in _token.allMatches(s.toLowerCase())) m[0]!];
  final textTokens = tokensOf(text);
  final textWords = textTokens.toSet();
  final textLine = ' ${textTokens.join(' ')} ';
  final highlighted = {for (final e in highlights.entries) e.key};
  final out = <String>[];
  for (final raw in collection) {
    final word = raw.trim();
    if (word.isEmpty || word.length > 500) continue;
    final parts = tokensOf(word);
    final onPages = parts.length == 1
        ? textWords.contains(parts.single)
        : parts.isNotEmpty && textLine.contains(' ${parts.join(' ')} ');
    if (!highlighted.contains(word.toLowerCase()) && !onPages) continue;
    out.add(word);
    if (out.length == pdfMaxCollectionWords) break;
  }
  return out;
}

final _token = RegExp(r"[\p{L}\p{N}]+(?:['’-][\p{L}\p{N}]+)*", unicode: true);

/// The link a PDF source keeps to the picked file at [path] (owner,
/// 2026-11-20, AC-27): `file://` and the absolute path, or null when the
/// chooser gave no path. Only the link is kept; the file is never copied.
String? pdfFileUrl(String path) {
  if (path.isEmpty) return null;
  return Uri.file(File(path).absolute.path).toString();
}

/// Whether [url] is a web (http or https) address: the link a PDF found by
/// link keeps (words-from-link ADR-0006), not a picked file's `file://` link.
bool isPdfLinkUrl(String? url) {
  final u = url?.trim().toLowerCase();
  return u != null && (u.startsWith('http://') || u.startsWith('https://'));
}

/// Whether [sources] already hold the source a PDF import's Done with [name]
/// and [url] goes under, so it keeps its own picture: for a link PDF a link
/// or link-PDF source with the same [linkSourceKey] (words-from-link AC-13,
/// ADR-0006), for a picked file a PDF source of that name without a web
/// address (words-from-pdf AC-07).
bool hasPdfImportSource(List<SessionSource>? sources, String name, String? url) {
  if (sources == null) return false;
  if (isPdfLinkUrl(url)) {
    final key = linkSourceKey(url!);
    return sources.any((s) =>
        (s.kind == SourceKind.link || (s.kind == SourceKind.pdf && isPdfLinkUrl(s.url))) &&
        linkSourceKey(s.url!) == key);
  }
  return sources.any((s) => s.kind == SourceKind.pdf && s.name == name && !isPdfLinkUrl(s.url));
}

/// The source id a PDF import's Done puts its words under in the open
/// collection: a link PDF joins by address ([WordsNotifier.upsertLinkSource]),
/// a picked file by name ([WordsNotifier.upsertPdfSource]).
String putPdfImportSource(WordsNotifier notifier, String name, String pictureFileName, String? url) =>
    isPdfLinkUrl(url)
        ? notifier.upsertLinkSource(SourceKind.pdf, name, url!, pictureFileName: pictureFileName)
        : notifier.upsertPdfSource(name, pictureFileName: pictureFileName, fileUrl: url);

/// [putPdfImportSource] for a late Done into [collectionId] (AC-20).
Future<bool> addPdfImportWordsTo(WordsNotifier notifier, String collectionId, List<WordPair> rows, String name,
        String pictureFileName, String? url) =>
    isPdfLinkUrl(url)
        ? notifier.addWordsTo(collectionId, rows,
            link: (kind: SourceKind.pdf, name: name, url: url!, pictureFileName: pictureFileName))
        : notifier.addWordsTo(collectionId, rows, pdf: (name: name, pictureFileName: pictureFileName), pdfFileUrl: url);

/// The PDF's name as the learner sees it: the file name without ".pdf".
String pdfNameOf(String fileName) {
  final bare = fileName.replaceFirst(RegExp(r'\.pdf$', caseSensitive: false), '').trim();
  return bare.isEmpty ? fileName : bare;
}

/// [row] with the PDF origin named [pdfName] and, as its `source` context,
/// the sentence the word came from in [contexts] with the word's form there
/// from [forms] (both keyed by the lower-case word); returns the same row.
WordPair pdfRow(WordPair row,
    {required String pdfName, required Map<String, String> contexts, Map<String, String> forms = const {}}) {
  final key = row.word.trim().toLowerCase();
  final sentence = (contexts[key] ?? '').trim();
  return row
    ..origin = (WordOrigin()
      ..typeOfSource = SourceType.pdf
      ..movieName = pdfName)
    ..context = sentence
    ..contextForm = sentence.isEmpty ? null : forms[key]
    ..contextKind = sentence.isEmpty ? ContextKind.none : ContextKind.source;
}

Future<XFile?> _pickPdf() => openFile(acceptedTypeGroups: const [
      XTypeGroup(
        label: 'PDF',
        extensions: ['pdf'],
        mimeTypes: ['application/pdf'],
        uniformTypeIdentifiers: ['com.adobe.pdf'],
      ),
    ]);

Future<({PdfImportFile? file, PdfOpenResult? failure})> _openWithPdfrx(Uint8List bytes, String fileName) async {
  await pdfrxFlutterInitialize();
  final result = await PdfDocumentReader().open(bytes, sourceName: fileName);
  return switch (result) {
    PdfOpened() => (file: _PdfrxFile(result), failure: null),
    _ => (file: null, failure: result),
  };
}

class _PdfrxFile implements PdfImportFile {
  _PdfrxFile(this._opened);
  final PdfOpened _opened;

  @override
  int get pageCount => _opened.pageCount;

  @override
  Future<String?> pageText(int page) async => (await _opened.pageText(page))?.fullText;

  @override
  Future<Uint8List?> firstPageJpeg() => _opened.firstPageJpeg();

  @override
  Widget pages(BuildContext context, PdfPageViewHooks hooks) => PdfPagesView(document: _opened.document, hooks: hooks);

  @override
  void dispose() => _opened.dispose();
}
