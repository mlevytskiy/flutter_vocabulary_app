import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/collection_folder.dart';
import '../../../core/models/word_collection.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../router/routes.dart';
import '../../app_menu/app_drawer.dart';
import '../../collections/collection_icon.dart' show TileProgressLine;
import '../../collections/collections_view.dart';
import '../../words/words_notifier.dart';
import 'learning_progress.dart';
import 'progress_providers.dart';

/// "Learning now" (learning-progress, owner 2026-11-27), a side-menu screen
/// in two parts: "Current collection: <name>" with its progress bar, then
/// "All Collections:" — the Collections screen's levels with a checkbox on
/// every tile. A checked collection may send its due words into other
/// collections' sessions; a folder is checked when every collection in it
/// and in its subfolders is. A button beside the title shows or hides each
/// tile's progress line.
class LearningNowScreen extends ConsumerStatefulWidget {
  const LearningNowScreen({super.key});

  static const title = 'Learning now';
  static const allTitle = 'All Collections:';
  static const currentKey = Key('learning-now-current');
  static const folderKey = Key('learning-now-folder');
  static const progressToggleKey = Key('learning-now-progress-toggle');
  static const showProgressTooltip = 'Show progress';
  static const hideProgressTooltip = 'Hide progress';

  static Key checkboxKey(String id) => Key('learning-now-$id');

  @override
  ConsumerState<LearningNowScreen> createState() => _LearningNowScreenState();
}

class _LearningNowScreenState extends ConsumerState<LearningNowScreen> {
  /// Between a checkbox's 24-wide slot and its tile's 56-wide picture box.
  /// The drawn box has 3 of empty slot on each side, and the document is
  /// drawn ~10.5 inside its box (a folder ~9.3), so about 5.6 shows between
  /// the box and the document (owner 2026-11-27: half of the ~11 before).
  static const _checkboxGap = -7.9;

  // Shown on open (owner 2026-11-27).
  bool _showProgress = true;

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(learningDataProvider).value;
    final now = ref.watch(learningNowProvider);
    final learning = ref.read(learningNowProvider.notifier);
    final folderId = ref.watch(learningNowFolderProvider);
    final level = ref.watch(collectionLevelProvider(folderId)).value;
    final currentId = ref.watch(wordsProvider).value?.collectionId;
    final today = ref.watch(progressClockProvider)();
    final theme = Theme.of(context);

    bool isIn(String id) => now.started.contains(id) && !now.off.contains(id);
    final collections = data?.collections ?? const <WordCollection>[];
    final folders = data?.folders ?? const <CollectionFolder>[];
    List<String> collectionsUnder(String id) {
      final inside = folderIdsUnder(id, folders);
      return [
        for (final c in collections)
          if (inside.contains(c.folderId)) c.collectionId,
      ];
    }

    final current = collections.where((c) => c.collectionId == currentId).firstOrNull;
    final openFolder = folderId == null ? null : folders.where((f) => f.folderId == folderId).firstOrNull;
    final items = level
        ?.map((i) => CollectionItemView(
              id: i.id,
              isFolder: i.isFolder,
              name: i.name,
              wordCount: i.wordCount,
              isCurrent: !i.isFolder && i.id == currentId,
            ))
        .toList();
    final path = <PathPart>[const PathPart(null, 'All Collections')];
    if (folderId != null) {
      final byId = {for (final f in folders) f.folderId: f};
      final chain = <CollectionFolder>[];
      for (var f = byId[folderId]; f != null && chain.length <= folders.length; f = byId[f.parentId]) {
        chain.insert(0, f);
      }
      path.addAll(chain.map((f) => PathPart(f.folderId, f.name)));
    }
    final open = ref.read(learningNowFolderProvider.notifier).open;

    Widget withCheckbox(BuildContext context, CollectionItemView item, Widget icon) {
      final ids = item.isFolder ? collectionsUnder(item.id) : [item.id];
      final checked = ids.isNotEmpty && ids.every(isIn);
      final decor = AppDecor.of(context);
      // The picture is 56 wide in the middle of its cell; the 24-wide
      // checkbox sits just left of it, a small gap between them.
      return LayoutBuilder(
        builder: (context, box) => Stack(
          clipBehavior: Clip.none,
          children: [
            icon,
            Positioned(
              left: (box.maxWidth - 56) / 2 - 24 - _checkboxGap,
              top: 4,
              child: Checkbox(
                key: LearningNowScreen.checkboxKey(item.id),
                value: checked,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: const VisualDensity(horizontal: -4, vertical: -4),
                side: BorderSide(color: decor.pic500, width: 1.5),
                onChanged: ids.isEmpty ? null : (on) => learning.setAllIncluded(ids, on ?? false),
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text(LearningNowScreen.title)),
      drawer: appDrawerIfRoot(context, AppMenuItem.learningNow),
      body: BackToCollections(
        child: SafeArea(
          top: false,
          child: data == null
              ? const Center(child: CircularProgressIndicator())
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Inside a folder the first part is that folder's
                    // progress, titled with its name (owner 2026-11-27).
                    if (openFolder != null)
                      _TopPart(
                        key: LearningNowScreen.folderKey,
                        title: openFolder.name,
                        share: folderProgress(openFolder.folderId, collections, folders, today).share,
                        onTap: () => FolderProgressRoute(folderId: openFolder.folderId).push<void>(context),
                      )
                    else if (current != null)
                      _TopPart(
                        key: LearningNowScreen.currentKey,
                        title: 'Current collection: ${current.name ?? ''}',
                        share: collectionProgress(current, today).share,
                        onTap: () =>
                            CollectionProgressRoute(collectionId: current.collectionId).push<void>(context),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 16, 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(LearningNowScreen.allTitle,
                                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                          ),
                          // Two icons, one lit: tiles without and with
                          // their progress lines (owner 2026-11-27).
                          SegmentedButton<bool>(
                            key: LearningNowScreen.progressToggleKey,
                            showSelectedIcon: false,
                            style: const ButtonStyle(
                              visualDensity: VisualDensity.compact,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            segments: const [
                              ButtonSegment(
                                value: false,
                                icon: _CrossedOutIcon(Icons.bar_chart),
                                tooltip: LearningNowScreen.hideProgressTooltip,
                              ),
                              ButtonSegment(
                                value: true,
                                icon: Icon(Icons.bar_chart),
                                tooltip: LearningNowScreen.showProgressTooltip,
                              ),
                            ],
                            selected: {_showProgress},
                            onSelectionChanged: (s) => setState(() => _showProgress = s.first),
                          ),
                        ],
                      ),
                    ),
                    if (folderId != null)
                      Padding(
                        padding: const EdgeInsets.only(left: 8, right: 12),
                        child: Row(
                          children: [
                            CollectionsUpButton(
                              enabled: true,
                              onUp: () => open(path.length >= 2 ? path[path.length - 2].id : null),
                            ),
                            Expanded(
                              child: DefaultTextStyle.merge(
                                style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                                child: CollectionsPathBar(parts: path, onPart: open),
                              ),
                            ),
                          ],
                        ),
                      ),
                    Expanded(
                      child: CollectionsGrid(
                        items: items,
                        // Room on the left for the first column's checkboxes.
                        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                        itemWrapper: withCheckbox,
                        progressOf: _showProgress
                            ? (item) => item.isFolder
                                ? folderProgress(item.id, collections, folders, today).share
                                : collections
                                    .where((c) => c.collectionId == item.id)
                                    .map((c) => collectionProgress(c, today).share)
                                    .firstOrNull
                            : null,
                        onTap: (item) => item.isFolder
                            ? open(item.id)
                            : CollectionProgressRoute(collectionId: item.id).push<void>(context),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// The page's first part: a title and the thin progress bar under it; a tap
/// opens the progress page.
class _TopPart extends StatelessWidget {
  const _TopPart({super.key, required this.title, required this.share, required this.onTap});

  final String title;
  final double share;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              TileProgressLine(value: share, height: 8),
            ],
          ),
        ),
      );
}

/// [icon] with a slash across it, the way Material draws its "off" icons:
/// the toggle's "no progress" half (owner 2026-11-27).
class _CrossedOutIcon extends StatelessWidget {
  const _CrossedOutIcon(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final size = theme.size ?? 24;
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        // A red slash (owner 2026-11-27): the theme's error red.
        foregroundPainter: _SlashPainter(Theme.of(context).colorScheme.error),
        child: Icon(icon),
      ),
    );
  }
}

class _SlashPainter extends CustomPainter {
  const _SlashPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final inset = size.width * 0.12;
    canvas.drawLine(
      Offset(inset, inset),
      Offset(size.width - inset, size.height - inset),
      Paint()
        ..color = color
        ..strokeWidth = size.width / 12
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_SlashPainter old) => old.color != color;
}
