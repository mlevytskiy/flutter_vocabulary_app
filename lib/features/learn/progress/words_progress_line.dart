import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../router/routes.dart';
import '../../collections/collection_icon.dart' show TileProgressLine;
import 'progress_providers.dart';

/// The Words screen's app-bar bottom with the current collection's learning
/// progress line above [below] (learning-progress spec §5, owner 2026-11-26):
/// shown only while [show] (Collections settings' "Show learning progress");
/// a tap opens the collection's progress page.
class WordsProgressBottom extends ConsumerWidget implements PreferredSizeWidget {
  const WordsProgressBottom({
    super.key,
    required this.show,
    required this.collectionId,
    required this.below,
    this.indent = 48,
  });

  final bool show;
  final String? collectionId;
  final PreferredSizeWidget below;

  /// Where the line starts: under the title, past the menu button.
  final double indent;

  static const lineHeight = 14.0;
  static const lineKey = Key('words-progress-line');

  bool get _shown => show && collectionId != null;

  @override
  Size get preferredSize => Size.fromHeight(below.preferredSize.height + (_shown ? lineHeight : 0));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = collectionId;
    if (!_shown || id == null) return below;
    final share = ref.watch(collectionProgressOfProvider(id))?.share ?? 0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          key: lineKey,
          behavior: HitTestBehavior.opaque,
          onTap: () => CollectionProgressRoute(collectionId: id).push<void>(context),
          child: SizedBox(
            height: lineHeight,
            child: Padding(
              padding: EdgeInsets.fromLTRB(indent, 2, 0, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: TileProgressLine(value: share, width: 140),
              ),
            ),
          ),
        ),
        below,
      ],
    );
  }
}
