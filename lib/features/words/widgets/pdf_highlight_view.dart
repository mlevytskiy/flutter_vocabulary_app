import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart' show PdfDocument;

import '../../../core/pdf/pdf_highlights.dart';
import '../../../core/pdf/pdf_ligatures.dart';
import '../../../core/pdf/pdf_text_rules.dart';
import '../../../core/services/pdf_words_service.dart' show PdfImportMessages;
import 'pdf_page_view.dart';

/// How the highlight view closed: Back (to the settings dialog) or Get words,
/// each with the highlights as they stand.
sealed class PdfHighlightViewResult {
  const PdfHighlightViewResult(this.highlights);
  final PdfHighlights highlights;
}

final class PdfHighlightBack extends PdfHighlightViewResult {
  const PdfHighlightBack(super.highlights);
}

final class PdfGetWords extends PdfHighlightViewResult {
  const PdfGetWords(super.highlights);
}

/// What the page view in the body gets from the highlight view.
class PdfPageViewHooks {
  const PdfPageViewHooks({
    required this.highlights,
    required this.onHighlightsChanged,
    required this.onTooManyWords,
    required this.onPageChanged,
    this.ligatures = PdfLigatures.none,
  });

  final PdfHighlights highlights;

  /// The PDF's private-use ligatures, written as letters in a highlight's
  /// text and sentence (owner, 2026-11-20).
  final PdfLigatures ligatures;
  final ValueChanged<PdfHighlights> onHighlightsChanged;

  /// A drag held more than 6 words and was cut (AC-04).
  final VoidCallback onTooManyWords;

  /// The page (1-based) now in view.
  final ValueChanged<int> onPageChanged;
}

/// Builds the body: the PDF's pages (a fake one in tests).
typedef PdfPageViewBuilder = Widget Function(BuildContext context, PdfPageViewHooks hooks);

/// The highlight view (words-from-pdf SCR-07): the PDF full screen with the
/// highlights, a counter and Get words. [collectionWords] are the words of
/// the collection, which do not count toward [maximum];
/// [chosenTextLength] is the number of characters on the chosen pages.
/// The body shows [document] in a [PdfPagesView] (the caller keeps owning
/// it), or what [pageView] builds (tests).
/// Resolves with [PdfHighlightBack] on Back (also the system back) or
/// [PdfGetWords].
Future<PdfHighlightViewResult> showPdfHighlightView(
  BuildContext context, {
  required String fileName,
  required int pageCount,
  required int maximum,
  required PdfHighlights initial,
  required Iterable<String> collectionWords,
  required int chosenTextLength,
  PdfDocument? document,
  PdfPageViewBuilder? pageView,
}) async {
  assert(document != null || pageView != null);
  final result = await showDialog<PdfHighlightViewResult>(
    context: context,
    builder: (context) => Dialog.fullscreen(
      child: _PdfHighlightView(
        fileName: fileName,
        pageCount: pageCount,
        maximum: maximum,
        initial: initial,
        collectionWords: collectionWords.toList(),
        chosenTextLength: chosenTextLength,
        pageView: pageView ?? (context, hooks) => PdfPagesView(document: document!, hooks: hooks),
      ),
    ),
  );
  return result ?? PdfHighlightBack(initial);
}

class _PdfHighlightView extends StatefulWidget {
  const _PdfHighlightView({
    required this.fileName,
    required this.pageCount,
    required this.maximum,
    required this.initial,
    required this.collectionWords,
    required this.chosenTextLength,
    required this.pageView,
  });

  final String fileName;
  final int pageCount;
  final int maximum;
  final PdfHighlights initial;
  final List<String> collectionWords;
  final int chosenTextLength;
  final PdfPageViewBuilder pageView;

  @override
  State<_PdfHighlightView> createState() => _PdfHighlightViewState();
}

class _PdfHighlightViewState extends State<_PdfHighlightView> {
  static const _noteTime = Duration(seconds: 2);

  late PdfHighlights _highlights = widget.initial;
  int _page = 1;
  Timer? _noteTimer;

  @override
  void dispose() {
    _noteTimer?.cancel();
    super.dispose();
  }

  void _showSixWordNote() {
    _noteTimer?.cancel();
    setState(() => _noteTimer = Timer(_noteTime, () {
          if (mounted) setState(() => _noteTimer = null);
        }));
  }

  String? get _message {
    if (_noteTimer != null) return 'A highlight holds up to $pdfMaxHighlightWords words';
    // AC-13: nothing to read on the chosen pages, so nothing is sent.
    if (widget.chosenTextLength == 0) return PdfImportMessages.noEnglish;
    if (!isTextWithinLimit(widget.chosenTextLength)) {
      return 'These pages hold too much text — choose fewer pages';
    }
    if (_highlights.tooManyEntries) return 'At most $pdfMaxHighlightEntries highlights per import';
    if (_highlights.hasTooLongEntry) return 'A highlight holds up to $pdfMaxHighlightChars characters';
    if (_highlights.overMaximum(widget.maximum, widget.collectionWords)) {
      return 'Raise the maximum or remove highlights';
    }
    return null;
  }

  void _back() => Navigator.pop(context, PdfHighlightBack(_highlights));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final message = _message;
    final counted = _highlights.countedFor(widget.collectionWords);
    return PopScope<PdfHighlightViewResult>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(icon: const Icon(Icons.arrow_back), tooltip: 'Back', onPressed: _back),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.fileName, maxLines: 1, overflow: TextOverflow.ellipsis),
              Text('${widget.pageCount} pages · page $_page', style: theme.textTheme.bodySmall),
            ],
          ),
        ),
        body: widget.pageView(
          context,
          PdfPageViewHooks(
            highlights: _highlights,
            onHighlightsChanged: (h) => setState(() => _highlights = h),
            onTooManyWords: _showSixWordNote,
            onPageChanged: (p) {
              if (p != _page) setState(() => _page = p);
            },
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('$counted highlighted · up to ${widget.maximum} words'),
                      if (message != null)
                        Text(message, style: TextStyle(color: theme.colorScheme.error)),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton(
                  onPressed: message == null ? () => Navigator.pop(context, PdfGetWords(_highlights)) : null,
                  child: const Text('Get words'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
