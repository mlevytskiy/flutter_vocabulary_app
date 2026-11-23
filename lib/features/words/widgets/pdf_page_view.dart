import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../core/pdf/pdf_hit_test.dart';
import '../../../core/pdf/pdf_text_rules.dart';
import '../../../core/theme/app_decor.dart';
import 'pdf_highlight_view.dart';

/// The highlight view's body (words-from-pdf SCR-07, ADR-0003): the pdfrx
/// viewer with its text selection off. A tap highlights or removes the word
/// under it, and a word tapped right next to a highlight on the same line
/// joins it into a phrase; a long press and a drag highlight up to 6 words on
/// one page.
/// Highlights are painted under the text in [AppDecor.pdfHighlight]; the PDF
/// itself is never changed.
class PdfPagesView extends StatefulWidget {
  const PdfPagesView(
      {super.key,
      required this.document,
      required this.hooks,
      this.controller});

  /// Owned by the caller: the viewer does not dispose it.
  final PdfDocument document;
  final PdfPageViewHooks hooks;

  /// For tests, to map page points to the screen.
  @visibleForTesting
  final PdfViewerController? controller;

  @override
  State<PdfPagesView> createState() => _PdfPagesViewState();
}

class _PdfPagesViewState extends State<PdfPagesView> {
  static const _radius = Radius.circular(3);

  late final _controller = widget.controller ?? PdfViewerController();
  late final _documentRef =
      PdfDocumentRefDirect(widget.document, autoDispose: false);
  final _texts = <int, PdfPageText>{};
  final _loading = <int, Future<PdfPageText?>>{};
  bool _ready = false;

  // The long-press drag: its page and the first and last character.
  int? _dragPage;
  int? _dragStart;
  int? _dragEnd;
  bool _dragUp = false;

  Future<PdfPageText?> _text(PdfPage page) =>
      _loading[page.pageNumber] ??= () async {
        try {
          final t = await page.loadStructuredText(ensureLoaded: true);
          _texts[page.pageNumber] = t;
          return t;
        } catch (e) {
          debugPrint('VOCAB: PDF page ${page.pageNumber} text failed ($e)');
          return null;
        }
      }();

  PdfPageHitTestResult? _hitDocument(Offset documentPosition) =>
      _controller.getPdfPageHitTestResult(documentPosition,
          useDocumentLayoutCoordinates: true);

  bool _onGeneralTap(BuildContext context, PdfViewerController controller,
      PdfViewerGeneralTapHandlerDetails d) {
    switch (d.type) {
      case PdfViewerGeneralTapType.tap:
        final hit = _hitDocument(d.documentPosition);
        if (hit == null) return false;
        unawaited(_tapAt(hit));
        return true;
      case PdfViewerGeneralTapType.longPress:
        final hit = _hitDocument(d.documentPosition);
        if (hit == null) return false;
        unawaited(_startDrag(hit));
        return true;
      default:
        return false; // double tap zooms as before
    }
  }

  Future<void> _tapAt(PdfPageHitTestResult hit) async {
    final text = await _text(hit.page);
    if (text == null || !mounted) return;
    final i = charIndexAt(text.charRects, hit.offset);
    if (i == null) return;
    final word = wordAt(text.fullText, i);
    if (word == null) return;
    final (s, e) = word;
    final hooks = widget.hooks;
    // A word next to a highlight on the same line joins it (owner, 2026-11-20).
    final tapped = hooks.highlights.tapOnPage(
        hit.page.pageNumber, s, e, text.fullText,
        ligatures: hooks.ligatures);
    if (tapped.tooManyWords) hooks.onTooManyWords();
    hooks.onHighlightsChanged(tapped.highlights);
  }

  Future<void> _startDrag(PdfPageHitTestResult hit) async {
    _dragUp = false;
    final text = await _text(hit.page);
    if (text == null || !mounted) return;
    final i = charIndexAt(text.charRects, hit.offset);
    if (i == null) return;
    setState(() {
      _dragPage = hit.page.pageNumber;
      _dragStart = i;
      _dragEnd = i;
    });
    if (_dragUp) _endDrag(); // the finger lifted while the text loaded
  }

  void _onPointerMove(PointerMoveEvent event) {
    final page = _dragPage;
    if (page == null) return;
    final doc = _controller.globalToDocument(event.position);
    if (doc == null) return;
    final hit = _hitDocument(doc);
    final text = _texts[page];
    if (hit == null || hit.page.pageNumber != page || text == null)
      return; // stays on its page
    final i = charIndexAt(text.charRects, hit.offset);
    if (i != null && i != _dragEnd) setState(() => _dragEnd = i);
  }

  void _onPointerUp(PointerEvent _) {
    _dragUp = true;
    if (_dragPage != null) _endDrag();
  }

  void _endDrag() {
    final page = _dragPage!, start = _dragStart!, end = _dragEnd!;
    setState(() => _dragPage = _dragStart = _dragEnd = null);
    final text = _texts[page];
    final range = dragRange(page, start, page, end);
    if (text == null || range == null) return;
    final span = dragSpan(text.fullText, range.$1, range.$2);
    if (span == null) return;
    final hooks = widget.hooks;
    if (span.trimmed) hooks.onTooManyWords();
    hooks.onHighlightsChanged(hooks.highlights.drag(
        page,
        span.start,
        span.end,
        cleanText(text.fullText.substring(span.start, span.end),
            ligatures: hooks.ligatures),
        sentenceAround(text.fullText, span.start, span.end,
            ligatures: hooks.ligatures)));
  }

  /// Paints the highlights and the drag in progress on [page], multiplied
  /// with the page so the text stays dark over them ("under the text").
  void _paintHighlights(
      ui.Canvas canvas, Rect pageRect, PdfPage page, Color colour) {
    final n = page.pageNumber;
    final ranges = <(int, int)>[
      for (final e in widget.hooks.highlights.entries)
        for (final p in e.places)
          if (p.page == n) (p.start, p.end),
    ];
    if (_dragPage == n) {
      final r = dragRange(n, _dragStart!, n, _dragEnd!)!;
      final text = _texts[n];
      final span = text == null ? null : dragSpan(text.fullText, r.$1, r.$2);
      if (span != null) ranges.add((span.start, span.end));
    }
    if (ranges.isEmpty) return;
    final text = _texts[n];
    if (text == null) {
      _text(page).then((_) {
        if (mounted) setState(() {});
      });
      return;
    }
    final paint = Paint()
      ..color = colour
      ..blendMode = BlendMode.multiply;
    for (final (s, e) in ranges) {
      for (final r in lineRects(text.fullText, text.charRects, s, e)) {
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                r.toRectInDocument(page: page, pageRect: pageRect), _radius),
            paint);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colour = AppDecor.of(context).pdfHighlight;
    return Listener(
      onPointerMove: _onPointerMove,
      onPointerUp: _onPointerUp,
      onPointerCancel: _onPointerUp,
      child: Stack(
        children: [
          PdfViewer(
            _documentRef,
            controller: _controller,
            params: PdfViewerParams(
              textSelectionParams: const PdfTextSelectionParams(enabled: false),
              onGeneralTap: _onGeneralTap,
              onPageChanged: (n) {
                if (n != null) widget.hooks.onPageChanged(n);
              },
              onViewerReady: (_, __) {
                if (mounted) setState(() => _ready = true);
              },
              pagePaintCallbacks: [
                (canvas, rect, page) =>
                    _paintHighlights(canvas, rect, page, colour)
              ],
            ),
          ),
          if (!_ready) const Center(child: CircularProgressIndicator()),
        ],
      ),
    );
  }
}
