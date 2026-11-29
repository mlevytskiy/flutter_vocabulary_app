import 'dart:async';

import '../models/word_collection.dart';
import 'clone_merge.dart';
import 'page_snapshot.dart';
import 'shared_page_client.dart';

/// What the watcher tells the app (ADR-0007): the notice host shows it.
sealed class PageNotice {
  final String collectionId;
  const PageNotice(this.collectionId);
}

/// Changes the learner has not been told about (AC-18): the counts of every
/// waiting line, new ones and earlier dismissed ones together.
class PageChangesNotice extends PageNotice {
  final ChangeCounts counts;
  const PageChangesNotice(super.collectionId, this.counts);
}

/// The original page is gone (AC-22); told once.
class PageGoneNotice extends PageNotice {
  const PageGoneNotice(super.collectionId);
}

/// Starts a one-shot timer and answers its cancel function.
typedef Schedule = void Function() Function(Duration, void Function());

void Function() _realSchedule(Duration d, void Function() f) {
  final t = Timer(d, f);
  return t.cancel;
}

/// The page as last read, after a feed answer: cells set, rows appended,
/// rows removed. Wordless rows stay out, as in a clone.
PageBase applyFeedDelta(PageBase page, FeedDelta d) {
  final rows = {...page.rows};
  final order = [...page.order];
  for (final r in d.rows) {
    final row = PageRow.fromJson(r);
    if (row.word.trim().isEmpty || rows.containsKey(row.rowId)) continue;
    rows[row.rowId] = BaseRow(
      word: row.word,
      translation: row.translation,
      definition: row.definition,
      context: row.context ?? '',
      contextForm: row.contextForm ?? '',
      contextTranslation: row.contextTranslation ?? '',
      origin: row.origin,
    );
    order.add(row.rowId);
  }
  for (final c in d.cells) {
    final r = rows[c.rowId];
    if (r == null) continue;
    rows[c.rowId] = BaseRow(
      word: c.field == 'word' ? c.value : r.word,
      translation: c.field == 'translation' ? c.value : r.translation,
      definition: c.field == 'definition' ? c.value : r.definition,
      context: r.context,
      contextForm: r.contextForm,
      contextTranslation: r.contextTranslation,
      origin: r.origin,
    );
  }
  for (final id in d.deleted) {
    rows.remove(id);
    order.remove(id);
  }
  return PageBase(
    title: page.title,
    description: page.description,
    originTags: page.originTags,
    topicTags: page.topicTags,
    order: order,
    rows: rows,
  );
}

/// Checks the current clone's original page about every 10 s while the app
/// is in the foreground, one check at a time (clone-shared-collection F6,
/// ADR-0007). A check reads the change feed after the stored revision and
/// keeps the page as last read, the revision, the told-about line keys and
/// the missing pictures; it never changes the clone's words. A failure is
/// silent; a refusal makes the next waits 30, 60 then 120 s.
class OriginalPageWatcher {
  OriginalPageWatcher({
    required this.client,
    required this.readCurrent,
    required this.update,
    this.fetchPictures,
    Schedule? schedule,
  }) : _schedule = schedule ?? _realSchedule;

  final SharedPageClient client;

  /// The collection that is current now, read fresh.
  final Future<WordCollection?> Function() readCurrent;
  final Future<bool> Function(String id, void Function(WordCollection) change)
      update;
  final Future<({List<MissingPicture> still, Map<String, String> sceneRuns})>
          Function(WordCollection clone, List<MissingPicture> missing)?
      fetchPictures;
  final Schedule _schedule;

  static const interval = Duration(seconds: 10);
  static const _backoff = [
    Duration(seconds: 30),
    Duration(seconds: 60),
    Duration(seconds: 120),
  ];

  final _notices = StreamController<PageNotice>.broadcast();
  void Function()? _cancel;
  bool _resumed = true;
  bool _started = false;
  bool _disposed = false;
  int _refusals = 0;
  Future<void> _running = Future.value();
  bool _busy = false;

  Stream<PageNotice> get notices => _notices.stream;

  /// Completes when the check in progress is over.
  Future<void> get idle => _running;

  void start() {
    if (_started) return;
    _started = true;
    _checkNow();
  }

  /// The app came to the foreground or went to the background.
  void setResumed(bool resumed) {
    if (_resumed == resumed) return;
    _resumed = resumed;
    if (!resumed) {
      _stopTimer();
    } else if (_started) {
      _checkNow();
    }
  }

  /// A clone may have become current: check at once.
  void nudge() {
    if (_started && _resumed) _checkNow();
  }

  void dispose() {
    _disposed = true;
    _stopTimer();
    _notices.close();
  }

  void _stopTimer() {
    _cancel?.call();
    _cancel = null;
  }

  void _checkNow() {
    _stopTimer();
    if (_busy) return;
    _busy = true;
    _running = _tick();
  }

  Future<void> _tick() async {
    Duration next;
    try {
      next = await _check();
    } catch (_) {
      next = interval;
    }
    _busy = false;
    if (_disposed || !_resumed) return;
    _stopTimer();
    _cancel = _schedule(next, _checkNow);
  }

  /// One check; answers how long to wait before the next.
  Future<Duration> _check() async {
    final c = await readCurrent();
    final pageId = c?.originalPageId;
    if (c == null ||
        pageId == null ||
        c.binnedAt != null ||
        c.originalPageGoneAt != null) {
      return interval;
    }
    final id = c.collectionId;
    final fed = await client.readFeed(pageId, c.originalPageRev ?? 0);
    switch (fed) {
      case Gone<FeedAnswer>():
        await _markGone(id);
        return interval;
      case Failed<FeedAnswer>(:final kind):
        return _failed(kind);
      case Read<FeedAnswer>(:final value):
        _refusals = 0;
        switch (value) {
          case FeedDelta():
            await _store(id, rev: value.rev, change: (p) => applyFeedDelta(p, value));
          case FeedReload():
            final whole = await client.readPage(pageId);
            switch (whole) {
              case Gone<PageSnapshot>():
                await _markGone(id);
                return interval;
              case Failed<PageSnapshot>(:final kind):
                return _failed(kind);
              case Read<PageSnapshot>(value: final s):
                await _store(id, rev: s.rev, change: (_) => _pageOf(s));
            }
        }
    }
    await _fetchPictures(id);
    return interval;
  }

  Duration _failed(FailKind kind) {
    if (kind == FailKind.refused) {
      final wait = _backoff[_refusals < _backoff.length ? _refusals : _backoff.length - 1];
      _refusals++;
      return wait;
    }
    return interval;
  }

  PageBase _pageOf(PageSnapshot s) => PageBase.fromSnapshot(PageSnapshot(
        rev: s.rev,
        title: s.title,
        description: s.description,
        originTags: s.originTags,
        topicTags: s.topicTags,
        rows: [for (final r in s.rows) if (r.word.trim().isNotEmpty) r],
      ));

  Future<void> _markGone(String id) async {
    var marked = false;
    final ok = await update(id, (c) {
      if (c.originalPageGoneAt != null) return;
      c.originalPageGoneAt = DateTime.now();
      marked = true;
    });
    if (ok && marked) _emit(PageGoneNotice(id));
  }

  /// Stores the new page as last read and the revision, and raises the
  /// notice for the change lines not told about yet.
  Future<void> _store(
    String id, {
    required int rev,
    required PageBase Function(PageBase page) change,
  }) async {
    ChangeCounts? tell;
    await update(id, (c) {
      final state = OriginalPageState.tryParse(c.originalPageBase);
      if (state == null) {
        c.originalPageRev = rev;
        return;
      }
      final page = change(state.page);
      final lines = diffClone(
        base: state.base,
        page: page,
        words: c.words,
        boxes: c.boxes,
        name: c.name ?? '',
        description: c.description ?? '',
        originTags: c.originTags,
        topicTags: c.topicTags,
      );
      final fresh = newLineKeys(lines, state.notified);
      final keys = {for (final l in lines) l.key};
      c.originalPageRev = rev;
      c.originalPageBase = OriginalPageState(
        base: state.base,
        page: page,
        notified: [
          for (final k in state.notified)
            if (keys.contains(k)) k,
          ...fresh,
        ],
        missingPictures: state.missingPictures,
      ).toJsonString();
      if (fresh.isNotEmpty) tell = changeCounts(lines);
    });
    if (tell != null) _emit(PageChangesNotice(id, tell!));
  }

  Future<void> _fetchPictures(String id) async {
    final fetch = fetchPictures;
    if (fetch == null) return;
    final c = await readCurrent();
    if (c == null || c.collectionId != id) return;
    final missing = OriginalPageState.tryParse(c.originalPageBase)?.missingPictures;
    if (missing == null || missing.isEmpty) return;
    final r = await fetch(c, missing);
    if (r.still.length == missing.length && r.sceneRuns.isEmpty) return;
    await update(id, (c) {
      for (final d in c.dialogues) {
        if (r.sceneRuns[d.id] case final runId?) d.scenePictureRunId = runId;
      }
      final state = OriginalPageState.tryParse(c.originalPageBase);
      if (state == null) return;
      c.originalPageBase = OriginalPageState(
        base: state.base,
        page: state.page,
        notified: state.notified,
        missingPictures: r.still,
      ).toJsonString();
    });
  }

  void _emit(PageNotice n) {
    if (!_disposed) _notices.add(n);
  }
}
