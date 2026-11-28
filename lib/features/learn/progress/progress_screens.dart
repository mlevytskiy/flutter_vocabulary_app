import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../router/routes.dart';
import '../../collections/collection_icon.dart' show TileProgressLine;
import '../../words_table/include_photos.dart' show filledPairs;
import '../../words_table/widgets/words_data_table.dart';
import '../flow/learn_flow_page.dart' show openLearnFlow;
import '../session/leitner.dart' show boxOf;
import '../srs/srs_review.dart' show statusOf;
import 'learning_progress.dart';
import 'progress_providers.dart';

/// The two sentences of a progress page (learning-progress spec §2, variant 3,
/// owner 2026-11-26), the bar and the due line.
class ProgressSummary extends StatelessWidget {
  const ProgressSummary({super.key, required this.progress, this.inFolder = false});

  final Progress progress;

  /// "… words in this folder."
  final bool inFolder;

  static const knowKey = Key('progress-know');
  static const wellKey = Key('progress-well');
  static const dueKey = Key('progress-due');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final p = progress;
    final big = theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700, height: 1.35);
    final small = theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, height: 1.35);
    TextSpan em(String text) => TextSpan(text: text, style: TextStyle(color: scheme.primary));
    final due = p.dueToday;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text.rich(
          key: knowKey,
          TextSpan(children: [
            const TextSpan(text: 'You know '),
            em('${p.known} of ${p.total}'),
            TextSpan(text: inFolder ? ' words in this folder.' : ' words.'),
          ]),
          style: big,
        ),
        if (p.knownWell > 0) ...[
          const SizedBox(height: 8),
          Text.rich(
            key: wellKey,
            TextSpan(children: [
              const TextSpan(text: 'And '),
              em('${p.knownWell}'),
              TextSpan(text: ' of these ${p.known} I know you know very well.'),
            ]),
            style: small,
          ),
        ],
        const SizedBox(height: 20),
        TileProgressLine(value: p.share, height: 8),
        if (due > 0) ...[
          const SizedBox(height: 16),
          Text(
            due == 1 ? '1 is waiting for a review today.' : '$due are waiting for a review today.',
            key: dueKey,
            style: theme.textTheme.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ],
    );
  }
}

/// A collection's learning progress (learning-progress spec §2): the two
/// sentences, the bar, the due line, the words table with each word's
/// learning status (owner 2026-11-27) and Learn.
class CollectionProgressScreen extends ConsumerWidget {
  const CollectionProgressScreen({super.key, required this.collectionId});

  final String collectionId;

  static const learnKey = Key('progress-learn');
  static const tableKey = Key('progress-table');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(learningDataProvider).value;
    final collection = data?.collections.where((c) => c.collectionId == collectionId).firstOrNull;
    final progress = ref.watch(collectionProgressOfProvider(collectionId));
    final words = filledPairs(collection);
    return Scaffold(
      appBar: AppBar(title: Text(collection?.name ?? '')),
      body: SafeArea(
        top: false,
        child: data == null
            ? const Center(child: CircularProgressIndicator())
            : collection == null || progress == null
                ? const Center(child: Text('This collection is gone'))
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                        child: ProgressSummary(progress: progress),
                      ),
                      // The Words table screen's table with a Learning
                      // status column (owner 2026-11-27); its own 16 of
                      // padding plus 8 lines it up with the text above.
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: WordsDataTable(
                            key: tableKey,
                            wordPairs: words,
                            // Every column a word has a value for (owner
                            // 2026-11-27), not only the word detail mode's.
                            showTranslation: words.any((w) => w.translation.trim().isNotEmpty),
                            showDefinition: words.any((w) => w.definition.trim().isNotEmpty),
                            showContext: words.any((w) => w.context.trim().isNotEmpty),
                            statusFor: (i) => statusLabel(statusOf(boxOf(collection.boxes, words[i]))),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                        child: SizedBox(
                          height: 52,
                          child: FilledButton(
                            key: learnKey,
                            onPressed: () => openLearnFlow(context, collection),
                            child: const Text('Learn'),
                          ),
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }
}

/// A folder's learning progress (learning-progress spec §2): the two
/// sentences for every word in it and below it, then one row per collection
/// or subfolder.
class FolderProgressScreen extends ConsumerWidget {
  const FolderProgressScreen({super.key, required this.folderId});

  final String folderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(learningDataProvider).value;
    final folder = data?.folders.where((f) => f.folderId == folderId).firstOrNull;
    final progress = ref.watch(folderProgressOfProvider(folderId));
    final now = ref.watch(progressClockProvider)();
    final rows = <ProgressRowData>[
      if (data != null) ...[
        for (final f in data.folders)
          if (f.parentId == folderId)
            ProgressRowData(
              name: f.name,
              progress: folderProgress(f.folderId, data.collections, data.folders, now),
              open: () => FolderProgressRoute(folderId: f.folderId).push<void>(context),
            ),
        for (final c in data.collections)
          if (c.folderId == folderId)
            ProgressRowData(
              name: c.name ?? '',
              progress: collectionProgress(c, now),
              open: () => CollectionProgressRoute(collectionId: c.collectionId).push<void>(context),
            ),
      ],
    ]..sort((a, b) => b.progress.dueToday.compareTo(a.progress.dueToday));
    return Scaffold(
      appBar: AppBar(title: Text(folder?.name ?? '')),
      body: data == null
          ? const Center(child: CircularProgressIndicator())
          : folder == null || progress == null
              ? const Center(child: Text('This folder is gone'))
              : ListView(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                  children: [
                    ProgressSummary(progress: progress, inFolder: true),
                    const SizedBox(height: 28),
                    for (final r in rows) ProgressRow(data: r),
                  ],
                ),
    );
  }
}

/// One row of a folder page or of "Learning now".
class ProgressRowData {
  const ProgressRowData({required this.name, required this.progress, required this.open});

  final String name;
  final Progress progress;
  final VoidCallback open;
}

/// A name, "N today" when words are due (or a greyed "not started"), and a
/// thin bar; a tap opens its page. [leading] (a checkbox in "Learning now")
/// goes before it.
class ProgressRow extends StatelessWidget {
  const ProgressRow({super.key, required this.data, this.leading});

  final ProgressRowData data;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final p = data.progress;
    final row = InkWell(
      onTap: data.open,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 4)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(data.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                      ),
                      if (!p.started)
                        Text('not started', style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant))
                      else if (p.dueToday > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
                          decoration: BoxDecoration(
                            color: scheme.tertiaryContainer,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text('${p.dueToday} today',
                              style: theme.textTheme.labelSmall?.copyWith(
                                  color: scheme.onTertiaryContainer, fontWeight: FontWeight.w800)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  TileProgressLine(value: p.share, height: 6),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    return Opacity(opacity: p.started ? 1 : 0.5, child: row);
  }
}
