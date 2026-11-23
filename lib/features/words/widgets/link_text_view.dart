import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../../core/pdf/pdf_highlights.dart';
import '../../../core/pdf/pdf_hit_test.dart' show dragRange, dragSpan;
import '../../../core/pdf/pdf_text_rules.dart';
import '../../../core/theme/app_decor.dart';
import 'highlight_coach.dart';
import 'pdf_highlight_view.dart';
import 'pdf_settings_dialog.dart' show PdfImportSettings;

/// The text highlight view (words-from-link SCR-05): a web page's
/// [paragraphs] full screen, highlighted the PDF way with a paragraph in the
/// place of a page. Shows the paragraphs [settings].pageFrom to pageTo
/// (1-based); a highlight's page is its paragraph's number. [headings] holds
/// the numbers of the heading paragraphs. [collectionWords] do not count
/// toward the maximum. Resolves with [PdfHighlightBack] on Back (also the
/// system back) or [PdfGetWords]. With [showCoach] the [HighlightCoach] card
/// covers the view until Got it.
Future<PdfHighlightViewResult> showLinkTextView(
  BuildContext context, {
  required String title,
  required String host,
  required List<String> paragraphs,
  Set<int> headings = const {},
  required PdfImportSettings settings,
  required PdfHighlights initial,
  required Iterable<String> collectionWords,
  bool showCoach = false,
}) async {
  final result = await showDialog<PdfHighlightViewResult>(
    context: context,
    builder: (context) => Dialog.fullscreen(
      child: _LinkTextView(
        title: title,
        host: host,
        paragraphs: paragraphs,
        headings: headings,
        from: settings.pageFrom,
        to: settings.pageTo,
        maximum: settings.maximum,
        initial: initial,
        collectionWords: collectionWords.toList(),
        showCoach: showCoach,
      ),
    ),
  );
  return result ?? PdfHighlightBack(initial);
}

class _LinkTextView extends StatefulWidget {
  const _LinkTextView({
    required this.title,
    required this.host,
    required this.paragraphs,
    required this.headings,
    required this.from,
    required this.to,
    required this.maximum,
    required this.initial,
    required this.collectionWords,
    required this.showCoach,
  });

  final String title;
  final String host;
  final List<String> paragraphs;
  final Set<int> headings;
  final int from;
  final int to;
  final int maximum;
  final PdfHighlights initial;
  final List<String> collectionWords;
  final bool showCoach;

  @override
  State<_LinkTextView> createState() => _LinkTextViewState();
}

class _LinkTextViewState extends State<_LinkTextView> {
  static const _noteTime = Duration(seconds: 2);

  late PdfHighlights _highlights = widget.initial;
  late bool _coach = widget.showCoach;
  Timer? _noteTimer;

  late final int _chosenTextLength = () {
    var n = 0;
    for (var i = widget.from; i <= widget.to; i++) {
      n += widget.paragraphs[i - 1].length;
    }
    return n;
  }();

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

  void _back() => Navigator.pop(context, PdfHighlightBack(_highlights));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final message = pdfHighlightMessage(
      sixWordNote: _noteTimer != null,
      chosenTextLength: _chosenTextLength,
      highlights: _highlights,
      maximum: widget.maximum,
      collectionWords: widget.collectionWords,
    );
    final count = widget.to - widget.from + 1;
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
                Text(widget.title,
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(widget.host, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          body: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: count < 0 ? 0 : count,
            itemBuilder: (context, i) {
              final n = widget.from + i;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: _LinkParagraph(
                  number: n,
                  text: widget.paragraphs[n - 1],
                  style: widget.headings.contains(n)
                      ? theme.textTheme.titleMedium
                      : theme.textTheme.bodyMedium,
                  highlights: _highlights,
                  onHighlightsChanged: (h) => setState(() => _highlights = h),
                  onTooManyWords: _showSixWordNote,
                ),
              );
            },
          ),
          bottomNavigationBar: PdfHighlightBottomBar(
            counted: _highlights.countedFor(widget.collectionWords),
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

/// One paragraph: a tap on a word highlights or removes it (a word next to
/// a highlight joins it), a long press and drag highlights up to 6 words of
/// this paragraph. Word positions come from the laid-out text.
class _LinkParagraph extends StatefulWidget {
  const _LinkParagraph({
    required this.number,
    required this.text,
    required this.style,
    required this.highlights,
    required this.onHighlightsChanged,
    required this.onTooManyWords,
  });

  final int number;
  final String text;
  final TextStyle? style;
  final PdfHighlights highlights;
  final ValueChanged<PdfHighlights> onHighlightsChanged;
  final VoidCallback onTooManyWords;

  @override
  State<_LinkParagraph> createState() => _LinkParagraphState();
}

class _LinkParagraphState extends State<_LinkParagraph> {
  final _textKey = GlobalKey();

  // The long-press drag: its first and last character.
  int? _dragStart;
  int? _dragEnd;

  RenderParagraph? get _render =>
      _textKey.currentContext?.findRenderObject() as RenderParagraph?;

  /// The character under [local] (the paragraph's own coordinates), or null
  /// off the text.
  int? _charAt(Offset local) {
    final p = _render;
    if (p == null || !(Offset.zero & p.size).contains(local)) return null;
    final at = p.getPositionForOffset(local).offset;
    for (final i in [at, at - 1]) {
      if (i < 0 || i >= widget.text.length) continue;
      final boxes = p.getBoxesForSelection(
          TextSelection(baseOffset: i, extentOffset: i + 1));
      if (boxes.any((b) => b.toRect().contains(local))) return i;
    }
    return null;
  }

  void _tap(TapUpDetails d) {
    final i = _charAt(d.localPosition);
    if (i == null) return;
    final word = wordAt(widget.text, i);
    if (word == null) return;
    final (s, e) = word;
    final tapped =
        widget.highlights.tapOnPage(widget.number, s, e, widget.text);
    if (tapped.tooManyWords) widget.onTooManyWords();
    widget.onHighlightsChanged(tapped.highlights);
  }

  void _startDrag(LongPressStartDetails d) {
    final i = _charAt(d.localPosition);
    if (i == null) return;
    setState(() => _dragStart = _dragEnd = i);
  }

  void _moveDrag(LongPressMoveUpdateDetails d) {
    if (_dragStart == null) return;
    final i =
        _charAt(d.localPosition); // off this paragraph: stays where it was
    if (i != null && i != _dragEnd) setState(() => _dragEnd = i);
  }

  ({int start, int end, bool trimmed})? get _dragSpan {
    final s = _dragStart, e = _dragEnd;
    if (s == null || e == null) return null;
    final r = dragRange(widget.number, s, widget.number, e)!;
    return dragSpan(widget.text, r.$1, r.$2);
  }

  void _endDrag([LongPressEndDetails? _]) {
    final span = _dragSpan;
    setState(() => _dragStart = _dragEnd = null);
    if (span == null) return;
    if (span.trimmed) widget.onTooManyWords();
    final text = widget.text;
    widget.onHighlightsChanged(widget.highlights.drag(
        widget.number,
        span.start,
        span.end,
        cleanText(text.substring(span.start, span.end)),
        sentenceAround(text, span.start, span.end)));
  }

  @override
  Widget build(BuildContext context) {
    final ranges = <(int, int)>[
      for (final e in widget.highlights.entries)
        for (final p in e.places)
          if (p.page == widget.number) (p.start, p.end),
      if (_dragSpan case final s?) (s.start, s.end),
    ];
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: _tap,
      onLongPressStart: _startDrag,
      onLongPressMoveUpdate: _moveDrag,
      onLongPressEnd: _endDrag,
      onLongPressCancel: () => setState(() => _dragStart = _dragEnd = null),
      child: CustomPaint(
        painter: _HighlightPainter(
          paragraph: () => _render,
          ranges: ranges,
          colour: AppDecor.of(context).pdfHighlight,
        ),
        child: KeyedSubtree(
          key: ValueKey('link-paragraph-${widget.number}'),
          child: Text(widget.text, key: _textKey, style: widget.style),
        ),
      ),
    );
  }
}

/// Paints the highlights under the paragraph's text, one rounded box per line.
class _HighlightPainter extends CustomPainter {
  _HighlightPainter(
      {required this.paragraph, required this.ranges, required this.colour});

  static const _radius = Radius.circular(3);

  final RenderParagraph? Function() paragraph;
  final List<(int, int)> ranges;
  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    final p = paragraph();
    if (p == null || ranges.isEmpty) return;
    final paint = Paint()..color = colour;
    for (final (s, e) in ranges) {
      for (final b in p.getBoxesForSelection(
          TextSelection(baseOffset: s, extentOffset: e))) {
        canvas.drawRRect(RRect.fromRectAndRadius(b.toRect(), _radius), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_HighlightPainter old) =>
      old.colour != colour ||
      old.ranges.length != ranges.length ||
      !_same(old.ranges, ranges);

  static bool _same(List<(int, int)> a, List<(int, int)> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
