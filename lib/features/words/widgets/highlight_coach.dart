import 'package:flutter/material.dart';

import '../../../core/theme/app_decor.dart';

/// The highlight coach card (owner, 2026-11-23, variant C of the board
/// https://claude.ai/artifact/Waz5eTm9YnYVSu93FhRRLg): over the PDF or
/// web-page highlight view on the first imports, a scrim with a card at the
/// bottom saying what marking is for — tap a word, hold and drag for a
/// phrase, the AI adds the rest — with two small looping samples and Got it.
/// The samples stand still when the phone asks for less motion.
class HighlightCoach extends StatefulWidget {
  const HighlightCoach({super.key, required this.onDismiss});

  final VoidCallback onDismiss;

  static const title = 'Mark the words you must learn';
  static const subtitle = '(it is optional)';

  @override
  State<HighlightCoach> createState() => _HighlightCoachState();
}

class _HighlightCoachState extends State<HighlightCoach>
    with SingleTickerProviderStateMixin {
  late final _loop = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _loop
        ..stop()
        ..value = 0.8;
    } else if (!_loop.isAnimating) {
      _loop.repeat();
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final decor = AppDecor.of(context);
    final scheme = theme.colorScheme;
    return Material(
      color: scheme.scrim.withValues(alpha: 0.62),
      child: SafeArea(
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Material(
              color: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(20),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(HighlightCoach.title,
                        style: theme.textTheme.titleLarge),
                    Text(HighlightCoach.subtitle,
                        style: theme.textTheme.titleSmall
                            ?.copyWith(color: scheme.onSurfaceVariant)),
                    const SizedBox(height: 12),
                    _row(
                      context,
                      _Sample(
                          word: 'layover',
                          loop: _loop,
                          colour: decor.pdfHighlight,
                          drag: false),
                      'Tap a word to highlight it',
                    ),
                    _row(
                      context,
                      _Sample(
                          word: 'check in',
                          loop: _loop,
                          colour: decor.pdfHighlight,
                          drag: true),
                      'Hold and drag for a phrase',
                    ),
                    _row(
                      context,
                      SizedBox(
                        width: _Sample.width,
                        child: Icon(Icons.auto_awesome,
                            color: decor.aiAccent, size: 20),
                      ),
                      'The AI adds more words until it reaches your maximum. Skip marking if you like.',
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton(
                        onPressed: widget.onDismiss,
                        child: const Text('Got it'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(BuildContext context, Widget sample, String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          sample,
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ]),
      );
}

/// A word on a white slip, highlighted by a tap (on, then off) or by a drag
/// (the highlight growing left to right), in a loop.
class _Sample extends StatelessWidget {
  const _Sample({
    required this.word,
    required this.loop,
    required this.colour,
    required this.drag,
  });

  static const width = 76.0;

  final String word;
  final Animation<double> loop;
  final Color colour;
  final bool drag;

  double _fill(double t) {
    if (!drag) return t >= 0.38 && t < 0.85 ? 1 : 0;
    if (t < 0.2) return 0;
    if (t < 0.7) return (t - 0.2) / 0.5;
    return t < 0.9 ? 1 : 0;
  }

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall;
    return Container(
      width: width,
      height: 26,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppDecor.of(context).paper,
        borderRadius: BorderRadius.circular(4),
      ),
      child: AnimatedBuilder(
        animation: loop,
        builder: (context, child) {
          final f = _fill(loop.value);
          return CustomPaint(
            painter: _FillPainter(colour, f),
            child: child,
          );
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Text(word, style: style),
        ),
      ),
    );
  }
}

class _FillPainter extends CustomPainter {
  _FillPainter(this.colour, this.fill);
  final Color colour;
  final double fill;

  @override
  void paint(Canvas canvas, Size size) {
    if (fill <= 0) return;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Offset.zero & Size(size.width * fill, size.height),
          const Radius.circular(2)),
      Paint()..color = colour,
    );
  }

  @override
  bool shouldRepaint(_FillPainter old) =>
      old.fill != fill || old.colour != colour;
}
