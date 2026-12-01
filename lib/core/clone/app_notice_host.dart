import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/clone/add_clone_sheet.dart';
import '../../features/clone/open_shared_list_sheet.dart';
import '../../router/routes.dart';
import '../providers.dart';
import 'clone_maker.dart';
import 'clone_merge.dart';
import 'original_page_watcher.dart';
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
    this.notices,
    this.onOpenChanges,
    this.messengerKey,
  });

  final Widget child;
  final GlobalKey<NavigatorState> navigatorKey;
  final Listenable routeChanges;
  final String Function() location;

  /// "Add to my collections" (SCR-08); by default the sheet of T17.
  final AddCopy? onAddCopy;

  /// After "Open it" made a copy current; by default shows Words.
  final VoidCallback? onOpened;

  /// What the page watcher tells; by default the app's watcher, read here so
  /// it starts with the app (T13).
  final Stream<PageNotice>? notices;

  /// "Update" on the change snackbar, with the collection id; by default
  /// opens [CloneChangesRoute].
  final void Function(String collectionId)? onOpenChanges;

  /// The app's root messenger; by default the one above the navigator.
  final GlobalKey<ScaffoldMessengerState>? messengerKey;

  @override
  ConsumerState<AppNoticeHost> createState() => _AppNoticeHostState();
}

class _AppNoticeHostState extends ConsumerState<AppNoticeHost> {
  bool _busy = false;
  StreamSubscription<PageNotice>? _noticeSub;
  final _held = <PageNotice>[];
  final _toldGone = <String>{};
  bool _showing = false;

  @override
  void initState() {
    super.initState();
    _noticeSub =
        (widget.notices ?? ref.read(originalPageWatcherProvider).notices)
            .listen(_onNotice);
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
    _noticeSub?.cancel();
    super.dispose();
  }

  void _onNotice(PageNotice n) {
    if (n is PageGoneNotice && !_toldGone.add(n.collectionId)) return;
    // A newer changes notice for the same collection replaces an older one.
    if (n is PageChangesNotice) {
      _held.removeWhere(
          (h) => h is PageChangesNotice && h.collectionId == n.collectionId);
    }
    _held.add(n);
    _showNotices();
  }

  /// Shows what waits, unless a learning session is open (AC-18); the route
  /// listener calls it again after the learner leaves.
  void _showNotices() {
    if (!mounted || _showing || _held.isEmpty) return;
    if (inLearningSession(widget.location())) return;
    final messenger = widget.messengerKey?.currentState ??
        (widget.navigatorKey.currentContext == null
            ? null
            : ScaffoldMessenger.maybeOf(widget.navigatorKey.currentContext!));
    if (messenger == null) return;
    final n = _held.removeAt(0);
    _showing = true;
    final bar = switch (n) {
      PageChangesNotice() => SnackBar(
          content: Text(changeNoticeText(n.counts)),
          duration: const Duration(days: 1),
          showCloseIcon: true,
          action: SnackBarAction(
            label: 'Update',
            onPressed: () =>
                (widget.onOpenChanges ?? _openChanges)(n.collectionId),
          ),
        ),
      PageGoneNotice() => const SnackBar(
          content: Text('The original page is gone. Your copy stays.'),
          duration: Duration(days: 1),
          showCloseIcon: true,
        ),
    };
    messenger.showSnackBar(bar).closed.whenComplete(() {
      _showing = false;
      if (mounted) _showNotices();
    });
  }

  void _openChanges(String id) =>
      appRouter.push(CloneChangesRoute(collectionId: id).location);

  void _check() {
    _showNotices();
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
      add: (folderId, newFolderName, name, makeCurrent) async => CloneMaker(
        store: await ref.read(collectionStoreProvider.future),
        client: ref.read(sharedPageClientProvider),
        photos: ref.read(sourcePhotoStoreProvider),
        pictures: ref.read(storyPictureStoreProvider),
        runs: await ref.read(storyRunStoreProvider.future),
      ).add(pageId, page,
          folderId: folderId,
          newFolderName: newFolderName,
          name: name,
          makeCurrent: makeCurrent),
      onAdded: widget.onOpened ?? _showWords,
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(pendingScanProvider, (_, __) => _check());
    return widget.child;
  }
}

/// "2 added · 1 changed · 1 deleted · details changed"; zero counts are left
/// out, and "Details changed" stands alone when only the details changed.
String changeNoticeText(ChangeCounts c) {
  final parts = [
    if (c.added > 0) '${c.added} added',
    if (c.changed > 0) '${c.changed} changed',
    if (c.deleted > 0) '${c.deleted} deleted',
  ];
  if (c.details > 0) {
    parts.add(parts.isEmpty ? 'Details changed' : 'details changed');
  }
  return parts.join(' · ');
}
