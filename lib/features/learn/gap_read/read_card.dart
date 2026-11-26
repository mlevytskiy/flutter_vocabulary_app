import 'package:flutter/material.dart';

import 'gap_read_plan.dart';
import 'paper_cover.dart';

/// One read card (gap-read, owner 2026-11-25): "Read the sentence" and the
/// whole sentence, part of it under the squirrel's sheet; [forgotten]
/// ("I don't remember") sends the squirrel away and shows it all.
class ReadCardView extends StatelessWidget {
  const ReadCardView({super.key, required this.card, this.forgotten = false, this.areaKey});

  final ReadCard card;
  final bool forgotten;

  /// The space the squirrel and its sheet must stay in ([PaperCover.areaKey]).
  final GlobalKey? areaKey;

  static const message = 'Read the sentence';
  static const sentenceKey = Key('gap-read-sentence');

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
