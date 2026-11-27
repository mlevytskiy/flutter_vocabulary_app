import 'package:flutter/material.dart';

import 'gap_read_plan.dart';
import 'paper_cover.dart';

/// One read card (gap-read, owner 2026-11-25): "Read the sentence" and the
/// whole sentence, part of it under the squirrel's sheet; [forgotten]
/// ("Please show full sentence", or the sheet dragged off: [onDragAway])
/// sends the squirrel away and shows it all. "Show translation" puts the
/// sentence's Ukrainian [translation] under it (squirrel drag, owner
/// 2026-11-27), drawn above the sheet so the sheet never hides it.
class ReadCardView extends StatelessWidget {
  const ReadCardView({
    super.key,
    required this.card,
    this.forgotten = false,
    this.areaKey,
    this.onDragAway,
    this.translation,
    this.translating = false,
    this.translationFailed = false,
  });

  final ReadCard card;
  final bool forgotten;
  final VoidCallback? onDragAway;

  /// The sentence's translation, once there; meanwhile [translating] shows a
  /// small spinner, and [translationFailed] a muted line.
  final String? translation;
  final bool translating;
  final bool translationFailed;

  /// The space the squirrel and its sheet must stay in ([PaperCover.areaKey]).
  final GlobalKey? areaKey;

  static const message = 'Read the sentence';
  static const sentenceKey = Key('gap-read-sentence');
  static const translationKey = Key('gap-read-read-translation');
  static const translatingKey = Key('gap-read-read-translating');
  static const failedText = 'Translation is not available';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: theme.colorScheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            const SizedBox(height: 14),
            PaperCover(
              card: card,
              hidden: forgotten,
              areaKey: areaKey,
              onDragAway: onDragAway,
              child: Text(
                card.sentence,
                key: sentenceKey,
                style: theme.textTheme.bodyLarge?.copyWith(fontSize: 22, height: 1.45),
              ),
            ),
            if (translation case final uk?)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: AboveCover(
                  child: Text(
                    uk,
                    key: translationKey,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              )
            else if (translating)
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child: AboveCover(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: SizedBox.square(
                      key: translatingKey,
                      dimension: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                ),
              )
            else if (translationFailed)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: AboveCover(
                  child: Text(
                    failedText,
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// [child] in its place, drawn on top of the squirrel's sheet (an
/// [OverlayPortal] shown after the sheet's, following its place), on the
/// card's colour so it stays readable while the sheet is over it.
class AboveCover extends StatefulWidget {
  const AboveCover({super.key, required this.child});

  final Widget child;

  @override
  State<AboveCover> createState() => _AboveCoverState();
}

class _AboveCoverState extends State<AboveCover> {
  final _link = LayerLink();
  final _portal = OverlayPortalController();
  Size? _size;

  @override
  void initState() {
    super.initState();
    _portal.show();
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final box = context.findRenderObject() as RenderBox?;
      if (box != null && box.hasSize && box.size != _size) setState(() => _size = box.size);
    });
    final color = Theme.of(context).colorScheme.surfaceContainerLowest;
    return CompositedTransformTarget(
      link: _link,
      child: OverlayPortal(
        controller: _portal,
        overlayChildBuilder: (context) {
          final size = _size;
          if (size == null) return const SizedBox.shrink();
          return Positioned(
            left: 0,
            top: 0,
            width: size.width,
            height: size.height,
            child: CompositedTransformFollower(
              link: _link,
              showWhenUnlinked: false,
              child: IgnorePointer(child: ColoredBox(color: color, child: widget.child)),
            ),
          );
        },
        // Holds the place; the overlay copy is the one seen.
        child: Visibility.maintain(visible: false, child: widget.child),
      ),
    );
  }
}
