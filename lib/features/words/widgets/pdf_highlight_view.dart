import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart' show PdfDocument;

import '../../../core/pdf/pdf_highlights.dart';
import '../../../core/pdf/pdf_ligatures.dart';
import '../../../core/pdf/pdf_text_rules.dart';
import '../../../core/services/pdf_words_service.dart' show PdfImportMessages;
import 'highlight_coach.dart';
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
typedef PdfPageViewBuilder = Widget Function(
    BuildContext context, PdfPageViewHooks hooks);

/// The highlight view (words-from-pdf SCR-07): the PDF full screen with the
/// highlights, a counter and Get words. [collectionWords] are the words of
/// the collection, which do not count toward [maximum];
/// [chosenTextLength] is the number of characters on the chosen pages.
/// The body shows [document] in a [PdfPagesView] (the caller keeps owning
/// it), or what [pageView] builds (tests).
/// With [showCoach] the [HighlightCoach] card covers the view until Got it.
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
  bool showCoach = false,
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
        showCoach: showCoach,
        pageView: pageView ??
            (context, hooks) => PdfPagesView(document: document!, hooks: hooks),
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
    required this.showCoach,
  });

  final String fileName;
  final int pageCount;
  final int maximum;
  final PdfHighlights initial;
  final List<String> collectionWords;
  final int chosenTextLength;
  final PdfPageViewBuilder pageView;
  final bool showCoach;

  @override
  State<_PdfHighlightView> createState() => _PdfHighlightViewState();
}

class _PdfHighlightViewState extends State<_PdfHighlightView> {
  static const _noteTime = Duration(seconds: 2);

  late PdfHighlights _highlights = widget.initial;
  late bool _coach = widget.showCoach;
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

  String? get _message => pdfHighlightMessage(
        sixWordNote: _noteTimer != null,
        chosenTextLength: widget.chosenTextLength,
        highlights: _highlights,
        maximum: widget.maximum,
        collectionWords: widget.collectionWords,
      );

  void _back() => Navigator.pop(context, PdfHighlightBack(_highlights));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final message = _message;
    final counted = _highlights.countedFor(widget.collectionWords);
    return PopScope<PdfHighlightViewResult>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _coach ? setState(() => _coach = false) : _back();
      },
      child: Stack(children: [
        Scaffold(
          appBar: AppBar(
            leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                tooltip: 'Back',
                onPressed: _back),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.fileName,
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                Text('${widget.pageCount} pages · page $_page',
                    style: theme.textTheme.bodySmall),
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
          bottomNavigationBar: PdfHighlightBottomBar(
            counted: counted,
            maximum: widget.maximum,
            message: message,
            onGetWords: () => Navigator.pop(context, PdfGetWords(_highlights)),
          ),
        ),
        if (_coach)
          Positioned.fill(
            child:
                HighlightCoach(onDismiss: () => setState(() => _coach = false)),
          ),
      ]),
    );
  }
}

/// The message under the counter, or null when Get words may go: the
/// six-word note while [sixWordNote], then the text and highlight limits
/// (words-from-pdf SCR-07; the web-page text view shows the same).
String? pdfHighlightMessage({
  required bool sixWordNote,
  required int chosenTextLength,
  required PdfHighlights highlights,
  required int maximum,
  required Iterable<String> collectionWords,
}) {
  if (sixWordNote) return 'A highlight holds up to $pdfMaxHighlightWords words';
  // AC-13: nothing to read on the chosen pages, so nothing is sent.
  if (chosenTextLength == 0) return PdfImportMessages.noEnglish;
  if (!isTextWithinLimit(chosenTextLength)) {
    return 'These pages hold too much text — choose fewer pages';
  }
  if (highlights.tooManyEntries)
    return 'At most $pdfMaxHighlightEntries highlights per import';
  if (highlights.hasTooLongEntry)
    return 'A highlight holds up to $pdfMaxHighlightChars characters';
  if (highlights.overMaximum(maximum, collectionWords)) {
    return 'Raise the maximum or remove highlights';
  }
  return null;
}

/// The highlight view's bottom bar: the counter, the message in the error
/// colour, and Get words (off while there is a message).
class PdfHighlightBottomBar extends StatelessWidget {
  const PdfHighlightBottomBar({
    super.key,
    required this.counted,
    required this.maximum,
    required this.message,
    required this.onGetWords,
  });

  final int counted;
  final int maximum;
  final String? message;
  final VoidCallback onGetWords;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final message = this.message;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$counted highlighted · up to $maximum words'),
                  if (message != null)
                    Text(message,
                        style: TextStyle(color: theme.colorScheme.error)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            FilledButton(
              onPressed: message == null ? onGetWords : null,
              child: const Text('Get words'),
            ),
          ],
        ),
      ),
    );
  }
}
