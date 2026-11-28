import 'package:flutter/foundation.dart';

import '../../../core/models/collection_folder.dart';
import '../../../core/models/word_box.dart';
import '../../../core/models/word_collection.dart';
import '../../../core/story/word_grouping.dart' show wordsToLearn;
import '../../../core/models/word_status.dart';
import '../session/leitner.dart';
import '../srs/srs_review.dart' show statusOf;

/// The pure progress rules of learning-progress (spec §1, owner 2026-11-26).
/// Nothing here touches the store.

/// A word is known (learned) when its status is Learned, Fully learned or
/// Mastered (fsrs-statuses spec §7).
bool isKnown(WordBox? box) => switch (statusOf(box)) {
      WordStatus.learned || WordStatus.fullyLearned || WordStatus.mastered => true,
      _ => false,
    };

/// A word is known very well when its status is Fully learned or Mastered.
bool isKnownWell(WordBox? box) => switch (statusOf(box)) {
      WordStatus.fullyLearned || WordStatus.mastered => true,
      _ => false,
    };

/// The progress of a set of words: [total] words to learn, [known] of them
/// known, [knownWell] of those known very well, [dueToday] due by today, and
/// [started] when any of them has a box.
@immutable
class Progress {
  const Progress({
    this.total = 0,
    this.known = 0,
    this.knownWell = 0,
    this.dueToday = 0,
    this.started = false,
  });

  final int total;
  final int known;
  final int knownWell;
  final int dueToday;
  final bool started;

  /// known ÷ total, 0 for no words.
  double get share => total == 0 ? 0 : known / total;

  Progress operator +(Progress o) => Progress(
        total: total + o.total,
        known: known + o.known,
        knownWell: knownWell + o.knownWell,
        dueToday: dueToday + o.dueToday,
        started: started || o.started,
      );

  @override
  bool operator ==(Object other) =>
      other is Progress &&
      other.total == total &&
      other.known == known &&
      other.knownWell == knownWell &&
      other.dueToday == dueToday &&
      other.started == started;

  @override
  int get hashCode => Object.hash(total, known, knownWell, dueToday, started);

  @override
  String toString() => 'Progress($known/$total, well $knownWell, due $dueToday, started $started)';
}

/// The progress of [collection]'s words to learn on the day of [now].
Progress collectionProgress(WordCollection collection, DateTime now) {
  var known = 0, well = 0, due = 0;
  var started = false;
  final words = wordsToLearn(collection);
  for (final w in words) {
    final box = boxOf(collection.boxes, w);
    if (box != null) started = true;
    if (isKnown(box)) known++;
    if (isKnownWell(box)) well++;
    if (isDue(box, now)) due++;
  }
  return Progress(total: words.length, known: known, knownWell: well, dueToday: due, started: started);
}

/// The progress of folder [folderId] (null: the top level): every collection
/// in it and in its subfolders. [collections] and [folders] are the ones
/// outside the recycle bin.
Progress folderProgress(
  String? folderId,
  List<WordCollection> collections,
  List<CollectionFolder> folders,
  DateTime now,
) {
  final inside = folderIdsUnder(folderId, folders);
  var p = const Progress();
  for (final c in collections) {
    if (folderId == null || inside.contains(c.folderId)) p += collectionProgress(c, now);
  }
  return p;
}

/// [folderId] and every folder below it.
Set<String?> folderIdsUnder(String? folderId, List<CollectionFolder> folders) {
  final children = <String?, List<String>>{};
  for (final f in folders) {
    (children[f.parentId] ??= []).add(f.folderId);
  }
  final out = <String?>{folderId};
  final stack = [folderId];
  while (stack.isNotEmpty) {
    for (final c in children[stack.removeLast()] ?? const <String>[]) {
      if (out.add(c)) stack.add(c);
    }
  }
  return out;
}

/// The "How good I know it" column's label for [status] (learning-progress more
/// + status table, owner 2026-11-27).
String statusLabel(WordStatus status) => switch (status) {
      WordStatus.newWord => 'Not learned yet',
      WordStatus.notLearned => 'Bad',
      WordStatus.learned => 'Good',
      WordStatus.fullyLearned => 'Very good',
      WordStatus.mastered => 'Very good',
    };
