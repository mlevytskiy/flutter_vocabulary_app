import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/clone/clone_merge.dart';
import '../../core/clone/page_snapshot.dart';
import '../../core/models/word_collection.dart';
import '../../core/providers.dart';

part 'clone_changes_notifier.g.dart';

/// What the Update list shows (clone-shared-collection SCR-12): the change
/// lines with the learner's checks, and whether Take changes is writing.
class CloneChangesState {
  final List<ChangeLine> lines;
  final bool applying;

  /// The word each row id shows, as the learner has it (the page's, when the
  /// learner has no such word): the title of a changed line.
  final Map<String, String> words;
  const CloneChangesState(
      {required this.lines, this.applying = false, this.words = const {}});

  CloneChangesState copyWith({List<ChangeLine>? lines, bool? applying}) =>
      CloneChangesState(
          lines: lines ?? this.lines,
          applying: applying ?? this.applying,
          words: words);
}

/// How Take changes ended.
enum TakeResult { taken, erased }

/// The change lines of one clone, built with `clone_merge` from its stored
/// base, page as last read, words and boxes (sad F7). The state is null when
/// the clone is erased or has no stored page state.
@riverpod
class CloneChangesNotifier extends _$CloneChangesNotifier {
  @override
  Future<CloneChangesState?> build(String collectionId) async {
    final store = await ref.watch(collectionStoreProvider.future);
    final c = await store.byId(collectionId);
    if (c == null) return null;
    final s = OriginalPageState.tryParse(c.originalPageBase);
    if (s == null) return const CloneChangesState(lines: []);
    return CloneChangesState(lines: _lines(c, s), words: {
      for (final e in s.page.rows.entries) e.key: e.value.word,
      for (final w in c.words) w.rowId: w.word,
    });
  }

  List<ChangeLine> _lines(WordCollection c, OriginalPageState s) => diffClone(
        base: s.base,
        page: s.page,
        words: c.words,
        boxes: c.boxes,
        name: c.name ?? '',
        description: c.description ?? '',
        originTags: c.originTags,
        topicTags: c.topicTags,
      );

  void setChecked(int index, bool value) {
    final s = state.value;
    if (s == null || s.applying) return;
    final lines = [...s.lines];
    lines[index] = lines[index].withChecked(value);
    state = AsyncData(s.copyWith(lines: lines));
  }

  /// Writes the checked lines in one store update and moves the base past
  /// every listed line, so a declined line is not listed again until the page
  /// changes it. An erased clone drops the write (the store logs it).
  Future<TakeResult> take() async {
    final s = state.value;
    if (s == null) return TakeResult.erased;
    state = AsyncData(s.copyWith(applying: true));
    final store = await ref.read(collectionStoreProvider.future);
    MergeResult? merged;
    final ok = await store.update(collectionId, (c) {
      final stored = OriginalPageState.tryParse(c.originalPageBase);
      if (stored == null) return;
      final r = applyChanges(
        lines: s.lines,
        base: stored.base,
        page: stored.page,
        words: c.words,
        boxes: c.boxes,
      );
      merged = r;
      c
        ..words = r.words
        ..boxes = r.boxes
        ..originalPageBase = OriginalPageState(
          base: r.base,
          page: stored.page,
          notified: const [],
          missingPictures: stored.missingPictures,
        ).toJsonString();
    });
    if (!ok) return TakeResult.erased;
    final r = merged;
    if (r != null &&
        (r.title != null ||
            r.description != null ||
            r.originTags != null ||
            r.topicTags != null)) {
      await store.setDetails(
        collectionId,
        name: r.title,
        description: r.description,
        origin: r.originTags,
        topic: r.topicTags,
      );
    }
    return TakeResult.taken;
  }
}
