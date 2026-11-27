import '../../../core/models/word_box.dart';
import '../../../core/models/word_collection.dart';
import '../../../core/models/word_pair.dart';
import '../../../core/story/word_grouping.dart' show wordsToLearn;
import '../session/leitner.dart';
import '../srs/srs_review.dart';

/// A word from another collection that joins a session (learning-progress
/// §4; review-new-words, owner 2026-11-27): its row, its box (null for a new
/// word) and the collection it lives in.
typedef ReviewWord = ({WordPair row, WordBox? box, WordCollection collection});

/// Up to [count] words from [collections] (the other checked collections,
/// none binned) for a session; a row id in [taken] is skipped. Never changes
/// its inputs.
///
/// First the words due by [now], the soonest due (longest overdue) first. If
/// fewer are due than [count], new words (no box) fill the rest, at most
/// [newLeft] (what the learning day's new-word limit still allows after the
/// session's own new words): each collection's words in list order, one
/// collection after the other in turn. A mastered word is never taken.
List<ReviewWord> pickReviewWords(
  List<WordCollection> collections,
  int count,
  Set<String> taken,
  DateTime now, {
  int newLeft = 0,
}) {
  if (count <= 0) return const [];
  final seen = {...taken};
  final due = <ReviewWord>[];
  final fresh = <List<ReviewWord>>[];
  for (final c in collections) {
    final queue = <ReviewWord>[];
    for (final w in wordsToLearn(c)) {
      if (taken.contains(w.rowId)) continue;
      final box = boxOf(c.boxes, w);
      if (box == null) {
        queue.add((row: w, box: null, collection: c));
      } else if (!isMastered(box) && isDue(box, now)) {
        due.add((row: w, box: box, collection: c));
      }
    }
    fresh.add(queue);
  }
  due.sort((a, b) => a.box!.dueAt.compareTo(b.box!.dueAt));

  final out = <ReviewWord>[];
  for (final d in due) {
    if (out.length >= count) break;
    if (seen.add(d.row.rowId)) out.add(d);
  }
  var left = newLeft;
  var round = 0;
  while (out.length < count && left > 0) {
    var tookAny = false;
    for (final queue in fresh) {
      if (out.length >= count || left <= 0) break;
      if (round >= queue.length) continue;
      tookAny = true;
      final w = queue[round];
      if (seen.add(w.row.rowId)) {
        out.add(w);
        left--;
      }
    }
    if (!tookAny) break;
    round++;
  }
  return out;
}
