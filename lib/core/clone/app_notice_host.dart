import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/clone/add_clone_sheet.dart';
import '../../features/clone/open_shared_list_sheet.dart';
import '../../router/routes.dart';
import '../providers.dart';
import 'clone_maker.dart';
import 'page_snapshot.dart';
import 'pending_scan.dart';

/// Learn routes that make up a learning session (ADR-0007): a scan waits
/// while the location is under one of these.
const _sessionSegments = {
  'session',
  'exercise',
  'talk',
  'gap-read',
  'story',
  'dialogue',
  'flow',
};

bool inLearningSession(String location) {
  final path = Uri.tryParse(location)?.path ?? location;
  return path.split('/').any(_sessionSegments.contains);
}

/// Sits above the router (clone-shared-collection ADR-0007). It holds a
/// pending scan while a learning session is open, then reads the page behind
/// "Opening shared list…". [navigatorKey] is the navigator the dialogs and
/// sheets open on; [routeChanges] and [location] tell where the router is.
class AppNoticeHost extends ConsumerStatefulWidget {
  const AppNoticeHost({
    super.key,
    required this.child,
    required this.navigatorKey,
    required this.routeChanges,
    required this.location,
    this.onAddCopy,
    this.onOpened,
  });

  final Widget child;
  final GlobalKey<NavigatorState> navigatorKey;
  final Listenable routeChanges;
  final String Function() location;

  /// "Add to my collections" (SCR-08); by default the sheet of T17.
  final AddCopy? onAddCopy;

  /// After "Open it" made a copy current; by default shows Words.
  final VoidCallback? onOpened;

  @override
  ConsumerState<AppNoticeHost> createState() => _AppNoticeHostState();
}

class _AppNoticeHostState extends ConsumerState<AppNoticeHost> {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    widget.routeChanges.addListener(_check);
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  @override
  void didUpdateWidget(AppNoticeHost old) {
    super.didUpdateWidget(old);
    if (old.routeChanges != widget.routeChanges) {
      old.routeChanges.removeListener(_check);
      widget.routeChanges.addListener(_check);
    }
  }

  @override
  void dispose() {
    widget.routeChanges.removeListener(_check);
    super.dispose();
  }

  void _check() {
    if (!mounted || _busy) return;
    final id = ref.read(pendingScanProvider);
    if (id == null) return;
    if (inLearningSession(widget.location())) return;
    final context = widget.navigatorKey.currentContext;
    if (context == null) return;
    _busy = true;
    ref.read(pendingScanProvider.notifier).clear();
    openSharedList(
      context: () => widget.navigatorKey.currentContext!,
      client: ref.read(sharedPageClientProvider),
      store: () => ref.read(collectionStoreProvider.future),
      pageId: id,
      onAddCopy: widget.onAddCopy ?? _addCopy,
      onOpened: widget.onOpened ?? _showWords,
    ).whenComplete(() {
      _busy = false;
      _check();
    });
  }

  void _showWords() => appRouter.go(const WordsRoute().location);

  void _addCopy(BuildContext context, String pageId, PageSnapshot page) {
    showAddCloneSheet(
      context,
      page: page,
      store: () => ref.read(collectionStoreProvider.future),
      add: (folderId, newFolderName) async => CloneMaker(
        store: await ref.read(collectionStoreProvider.future),
        client: ref.read(sharedPageClientProvider),
        photos: ref.read(sourcePhotoStoreProvider),
        pictures: ref.read(storyPictureStoreProvider),
        runs: await ref.read(storyRunStoreProvider.future),
      ).add(pageId, page, folderId: folderId, newFolderName: newFolderName),
      onAdded: widget.onOpened ?? _showWords,
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(pendingScanProvider, (_, __) => _check());
    return widget.child;
  }
}
