import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';

import '../../../core/theme/app_decor.dart';
import 'gap_read_notifier.dart';
import 'gap_read_plan.dart';

/// The gap card (gap-read, owner 2026-11-25): every sentence of the plan,
/// thin dividers between them, the practice words as gaps. Before Check a gap
/// is empty (dashed), selected (solid outline) or holds the word put in it;
/// after Check it is right or wrong, a wrong one showing its word struck
/// through and the right word, and every sentence gets its Ukrainian
/// translation under it (owner 2026-11-27; before, only one with a wrong gap).
class GapCard extends StatelessWidget {
  const GapCard({super.key, required this.state, required this.onGap});

  final GapReadState state;
  final ValueChanged<int> onGap;

  static Key gapKey(int id) => ValueKey('gap-read-gap-$id');
  static Key translationKey(int sentence) => ValueKey('gap-read-translation-$sentence');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme.titleMedium?.copyWith(height: 1.9, fontWeight: FontWeight.w400);
    final sentences = state.plan!.sentences;
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: theme.colorScheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, s) in sentences.indexed) ...[
              if (i > 0) Divider(height: 16, color: theme.colorScheme.outlineVariant),
              Text.rich(
                TextSpan(children: [
                  for (final p in s.pieces)
                    switch (p) {
                      TextPiece(:final text) => TextSpan(text: text),
                      GapSlot() => WidgetSpan(
                          alignment: PlaceholderAlignment.middle,
                          child: _Gap(key: gapKey(p.id), gap: p, state: state, onTap: () => onGap(p.id)),
                        ),
                    },
                ]),
                style: text,
              ),
              if (state.translations[s.full] case final uk? when state.checked)
                Padding(
                  key: translationKey(i),
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    uk,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Gap extends StatelessWidget {
  const _Gap({super.key, required this.gap, required this.state, required this.onTap});

  final GapSlot gap;
  final GapReadState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final decor = AppDecor.of(context);
    final word = state.wordIn(gap.id);
    final style = theme.textTheme.titleMedium;
    // Empty gaps are as wide as their answer would be, so the line does not
    // jump when a word goes in.
    final width = (TextPainter(
          text: TextSpan(text: gap.answer, style: style),
          textDirection: TextDirection.ltr,
        )..layout())
            .width +
        24;

    Widget pill({required Color? fill, Color? border, bool dashed = false, required Widget child}) => Container(
          constraints: BoxConstraints(minWidth: width, minHeight: 32),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
          decoration: dashed
              ? null
              : BoxDecoration(
                  color: fill,
                  borderRadius: BorderRadius.circular(16),
                  border: border == null ? null : Border.all(color: border, width: 2),
                ),
          alignment: Alignment.center,
          child: child,
        );

    final Widget body;
    if (word == null) {
      final selected = state.selected == gap.id;
      body = selected
          ? pill(fill: scheme.primaryContainer.withValues(alpha: 0.35), border: scheme.primary, child: const SizedBox())
          : CustomPaint(
              painter: _DashedPill(color: scheme.outline),
              child: pill(fill: null, dashed: true, child: const SizedBox()),
            );
    } else if (!state.checked) {
      body = pill(
        fill: scheme.secondaryContainer,
        child: Text(word, style: style?.copyWith(color: scheme.onSecondaryContainer, fontWeight: FontWeight.w700)),
      );
    } else if (state.isRight(gap)) {
      body = pill(
        fill: decor.learnRight,
        child: Text(word, style: style?.copyWith(color: decor.onLearnRight, fontWeight: FontWeight.w700)),
      );
    } else {
      final on = decor.onLearnWrong;
      body = pill(
        fill: decor.learnWrong,
        child: Text.rich(
          TextSpan(children: [
            TextSpan(
              text: word,
              style: TextStyle(decoration: TextDecoration.lineThrough, decorationColor: on),
            ),
            TextSpan(text: '  ${gap.answer}', style: const TextStyle(fontWeight: FontWeight.w800)),
          ]),
          style: style?.copyWith(color: on, fontWeight: FontWeight.w700),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: body),
    );
  }
}

class _DashedPill extends CustomPainter {
  _DashedPill({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(size.height / 2)).deflate(0.75));
    for (final PathMetric m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 9) {
        canvas.drawPath(m.extractPath(d, d + 5), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedPill old) => old.color != color;
}
