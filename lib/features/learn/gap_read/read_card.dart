import 'package:flutter/material.dart';

import 'gap_read_plan.dart';
import 'paper_cover.dart';

/// One read card (gap-read, owner 2026-11-25): "Read the sentence" and the
/// whole sentence, part of it under the squirrel's sheet; [forgotten]
/// ("Please show full sentence", or the sheet dragged off: [onDragAway])
/// sends the squirrel away and shows it all. The
/// sentence's Ukrainian translation shows off the card, on the side away
/// from the squirrel ([ReadTranslation], [note]).
class ReadCardView extends StatelessWidget {
  const ReadCardView({
    super.key,
    required this.card,
    this.forgotten = false,
    this.areaKey,
    this.onDragAway,
    this.note,
    this.cardKey,
  });

  final ReadCard card;
  final bool forgotten;
  final VoidCallback? onDragAway;

  /// The space the squirrel and its sheet must stay in ([PaperCover.areaKey]).
  final GlobalKey? areaKey;

  /// Shown off the card, on the side away from the squirrel
  /// ([PaperCover.note]): the [ReadTranslation]. [cardKey] goes on the card.
  final Widget? note;
  final GlobalKey? cardKey;

  static const message = 'Read the sentence';
  static const sentenceKey = Key('gap-read-sentence');
  static const translationKey = Key('gap-read-read-translation');
  static const translatingKey = Key('gap-read-read-translating');
  static const failedText = 'Translation is not available';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      key: cardKey,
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
              note: note,
              cardKey: cardKey,
              child: Text(
                card.sentence,
                key: sentenceKey,
                style: theme.textTheme.bodyLarge?.copyWith(fontSize: 22, height: 1.45),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The read card's translation (squirrel edit translation, owner
/// 2026-11-27), shown by itself: off the card on the side away from the
/// squirrel, past the sheet, so the squirrel never covers it
/// ([PaperCover.note]). The [translation] once there; meanwhile
/// [translating] shows a small spinner, and [failed] a muted line; nothing
/// otherwise.
class ReadTranslation extends StatelessWidget {
  const ReadTranslation({super.key, this.translation, this.translating = false, this.failed = false});

  final String? translation;
  final bool translating;
  final bool failed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final Widget? child = switch (translation) {
      final uk? => Text(
          uk,
          key: ReadCardView.translationKey,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontStyle: FontStyle.italic,
          ),
        ),
      null when translating => const Align(
          alignment: AlignmentDirectional.centerStart,
          child: SizedBox.square(
            key: ReadCardView.translatingKey,
            dimension: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      null when failed => Text(
          ReadCardView.failedText,
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      _ => null,
    };
    return child ?? const SizedBox.shrink();
  }
}
