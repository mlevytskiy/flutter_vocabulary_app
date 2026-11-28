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
import 'activity_section.dart';
import 'learning_progress.dart';
import 'more_pill.dart';
import 'progress_providers.dart';

/// "Learning now" (learning-progress, owner 2026-11-27), a side-menu screen
/// in two parts: "Current collection: <name>" with its progress bar, then
/// "All Collections:" — the Collections screen's levels with a checkbox on
/// every tile. A checked collection may send its due words into other
/// collections' sessions; a folder is checked when every collection in it
/// and in its subfolders is. Progress shows on every tile (the toggle was removed,
/// owner 2026-11-27).
class LearningNowScreen extends ConsumerStatefulWidget {
  const LearningNowScreen({super.key});

  static const title = 'Learning progress';
  static const allTitle = 'All Collections:';
  static const currentKey = Key('learning-now-current');
  static const folderKey = Key('learning-now-folder');
  static const moreKey = Key('learning-now-more');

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

    final current =
        collections.where((c) => c.collectionId == currentId).firstOrNull;
    final openFolder = folderId == null
        ? null
        : folders.where((f) => f.folderId == folderId).firstOrNull;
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
      for (var f = byId[folderId];
          f != null && chain.length <= folders.length;
          f = byId[f.parentId]) {
        chain.insert(0, f);
      }
      path.addAll(chain.map((f) => PathPart(f.folderId, f.name)));
    }
    final open = ref.read(learningNowFolderProvider.notifier).open;

    Widget withCheckbox(
        BuildContext context, CollectionItemView item, Widget icon) {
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
                visualDensity:
                    const VisualDensity(horizontal: -4, vertical: -4),
                side: BorderSide(color: decor.pic500, width: 1.5),
                onChanged: ids.isEmpty
                    ? null
                    : (on) => learning.setAllIncluded(ids, on ?? false),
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
                    // At the root only, the activity grid comes first
                    // (learning-reminders, owner 2026-11-27).
                    if (folderId == null) const ActivitySection(),
                    // Inside a folder the first part is that folder's
                    // progress, titled with its name (owner 2026-11-27).
                    if (openFolder != null)
                      _TopPart(
                        key: LearningNowScreen.folderKey,
                        title: openFolder.name,
                        share: folderProgress(openFolder.folderId, collections,
                                folders, today)
                            .share,
                        onTap: () =>
                            FolderProgressRoute(folderId: openFolder.folderId)
                                .push<void>(context),
                      )
                    else if (current != null)
                      _TopPart(
                        key: LearningNowScreen.currentKey,
                        title: 'Current collection: ${current.name ?? ''}',
                        share: collectionProgress(current, today).share,
                        onTap: () => CollectionProgressRoute(
                                collectionId: current.collectionId)
                            .push<void>(context),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 16, 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(LearningNowScreen.allTitle,
                                style: theme.textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700)),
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
                              onUp: () => open(path.length >= 2
                                  ? path[path.length - 2].id
                                  : null),
                            ),
                            Expanded(
                              child: DefaultTextStyle.merge(
                                style: theme.textTheme.titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w700),
                                child: CollectionsPathBar(
                                    parts: path, onPart: open),
                              ),
                            ),
                          ],
                        ),
                      ),
                    Expanded(
                      child: CollectionsGrid(
                        items: items,
                        levelKey: folderId ?? '',
                        // Room on the left for the first column's checkboxes.
                        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                        itemWrapper: withCheckbox,
                        progressOf: (item) => item.isFolder
                            ? folderProgress(
                                    item.id, collections, folders, today)
                                .share
                            : collections
                                .where((c) => c.collectionId == item.id)
                                .map((c) => collectionProgress(c, today).share)
                                .firstOrNull,
                        onTap: (item) => item.isFolder
                            ? open(item.id)
                            : CollectionProgressRoute(collectionId: item.id)
                                .push<void>(context),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// The page's first part: a title and under it the thin progress bar with a
/// "more" pill at its end; a tap on the part or the pill opens the progress
/// page.
class _TopPart extends StatelessWidget {
  const _TopPart(
      {super.key,
      required this.title,
      required this.share,
      required this.onTap});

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
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              // The bar takes the width the "more" pill leaves (owner
              // 2026-11-27); the pill opens the same page as the part.
              Row(
                children: [
                  Expanded(child: TileProgressLine(value: share, height: 8)),
                  const SizedBox(width: 12),
                  Semantics(
                    button: true,
                    child: MorePill(
                      inkKey: LearningNowScreen.moreKey,
                      label: 'more',
                      onTap: onTap,
                      trailing: Icon(Icons.chevron_right,
                          size: 18,
                          color: Theme.of(context)
                              .colorScheme
                              .onSecondaryContainer),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
}
