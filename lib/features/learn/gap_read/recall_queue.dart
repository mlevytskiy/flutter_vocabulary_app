import 'dart:math';

import '../session/self_check.dart';

/// The pure queue of the recall cards, part 2 of an exercises session
/// (learn-session, owner 2026-11-26): one card for each word of part 1, in a
/// new random order. "I don't remember" brings the card back
/// [forgotDistance] cards later (or at the end when fewer are left); "Hard"
/// brings it back once at the end; Medium and Easy finish the word. A word
/// that came back may come back again by the same rules. Only a word's first
/// rating counts for its box ([isFirst]).
class RecallQueue {
  static const forgotDistance = 3;

  RecallQueue(List<String> rowIds, Random random) {
    _pending.addAll(rowIds.toSet().toList()..shuffle(random));
  }

  final _pending = <String>[];
  final _rated = <String>{};
  final _hardAgain = <String>{};
  int _done = 0;

  /// The word on the current card; null when every card is done.
  String? get current => _pending.firstOrNull;

  /// Cards rated so far.
  int get done => _done;

  /// Cards rated plus cards still waiting: the "N of M" total.
  int get total => _done + _pending.length;

  /// Whether the current card's rating is its word's first one.
  bool get isFirst => current != null && !_rated.contains(current);

  /// Rates the current card and moves on.
  void rate(SelfRating rating) {
    final id = current;
    if (id == null) return;
    _pending.removeAt(0);
    _rated.add(id);
    _done++;
    switch (rating) {
      case SelfRating.dontRemember:
        _pending.insert(min(forgotDistance, _pending.length), id);
      case SelfRating.hard when _hardAgain.add(id):
        _pending.add(id);
      default:
        break;
    }
  }
}
