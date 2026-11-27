import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_vocabulary_app/core/models/word_box.dart';
import 'package:flutter_vocabulary_app/core/models/word_collection.dart';
import 'package:flutter_vocabulary_app/core/models/word_pair.dart';
import 'package:flutter_vocabulary_app/core/theme/app_decor.dart';
import 'package:flutter_vocabulary_app/core/theme/app_theme.dart';
import 'package:flutter_vocabulary_app/features/learn/flow/review_words.dart';
import 'package:flutter_vocabulary_app/features/learn/session/flip_card.dart';
import 'package:flutter_vocabulary_app/features/learn/session/self_check_card.dart';

/// review-new-words (owner Maksym, 2026-11-27): new words of the checked
/// collections fill the review places; their recall card is on Ivory paper.

final _now = DateTime(2026, 11, 27, 12);

/// A collection [id] with [count] words `<id>0…`; [due] maps a word index to
/// days overdue (negative: not due yet); [mastered] word indexes are mastered.
WordCollection _c(String id, int count, {Map<int, int> due = const {}, Set<int> mastered = const {}}) {
  final words = [for (var i = 0; i < count; i++) WordPair(word: '$id word$i', translation: 'п$i', rowId: '$id$i')];
  return WordCollection.create()
    ..collectionId = id
    ..name = id.toUpperCase()
    ..words = words
    ..boxes = [
      for (final e in {...due.keys, ...mastered})
        WordBox()
          ..rowId = '$id$e'
          ..word = '$id word$e'
          ..box = 2
          ..dueAt = _now.subtract(Duration(days: due[e] ?? 3))
          ..masteredAt = mastered.contains(e) ? DateTime(2026, 10, 1) : null,
    ];
}

List<String> _ids(List<ReviewWord> r) => [for (final w in r) w.row.rowId];

void main() {
  group('pickReviewWords', () {
    test('nothing due: new words fill every place, in list order, one collection after the other', () {
      final got = pickReviewWords([_c('a', 3), _c('b', 3)], 5, const {}, _now, newLeft: 15);
      expect(_ids(got), ['a0', 'b0', 'a1', 'b1', 'a2']);
      expect(got.every((w) => w.box == null), isTrue);
      expect(got.first.collection.collectionId, 'a');
    });

    test('due words first (longest overdue first), new words only for the places left', () {
      final a = _c('a', 4, due: {0: 1, 1: 6});
      final b = _c('b', 3, due: {2: 3, 0: -2}); // b0 is not due yet: neither due nor new
      final got = pickReviewWords([a, b], 5, const {}, _now, newLeft: 15);
      expect(_ids(got), ['a1', 'b2', 'a0', 'a2', 'b1']);
    });

    test('enough due words: no new word is taken', () {
      final got = pickReviewWords([_c('a', 5, due: {0: 1, 1: 2, 2: 3})], 3, const {}, _now, newLeft: 15);
      expect(_ids(got).toSet(), {'a0', 'a1', 'a2'});
      expect(got.every((w) => w.box != null), isTrue);
    });

    test('the day\'s new-word limit caps the new ones; none left, none taken', () {
      expect(_ids(pickReviewWords([_c('a', 4), _c('b', 4)], 6, const {}, _now, newLeft: 2)), ['a0', 'b0']);
      expect(pickReviewWords([_c('a', 4)], 6, const {}, _now, newLeft: 0), isEmpty);
      expect(pickReviewWords([_c('a', 4)], 6, const {}, _now, newLeft: -3), isEmpty);
      // A due word never needs the limit.
      expect(_ids(pickReviewWords([_c('a', 4, due: {3: 1})], 6, const {}, _now, newLeft: 0)), ['a3']);
    });

    test('a mastered word is never taken, neither as due nor as new', () {
      final got = pickReviewWords([_c('a', 3, mastered: {0, 1})], 5, const {}, _now, newLeft: 15);
      expect(_ids(got), ['a2']);
    });

    test('rows already taken are skipped; a short collection drops out of the turn', () {
      final got = pickReviewWords([_c('a', 1), _c('b', 4)], 4, {'b0'}, _now, newLeft: 15);
      expect(_ids(got), ['a0', 'b1', 'b2', 'b3']);
    });

    test('no checked collection, or no places: nothing', () {
      expect(pickReviewWords(const [], 5, const {}, _now, newLeft: 15), isEmpty);
      expect(pickReviewWords([_c('a', 3)], 0, const {}, _now, newLeft: 15), isEmpty);
    });
  });

  group('Ivory paper recall card', () {
    for (final spec in appThemes) {
      testWidgets('${spec.name}: only a word from another collection gets the review card colours, both sides',
          (tester) async {
        final theme = spec.build();
        Future<BoxDecoration> face({String? from, bool flip = false}) async {
          await tester.pumpWidget(const SizedBox());
          await tester.pumpWidget(MaterialApp(
            theme: theme,
            home: Scaffold(
              body: SingleChildScrollView(
                child: SelfCheckCard(
                  row: WordPair(word: 'apple', translation: 'яблуко', rowId: 'r1'),
                  box: null,
                  side: 'uk',
                  now: _now,
                  fromCollection: from,
                  onSpeak: (_) {},
                  onRated: (_) {},
                ),
              ),
            ),
          ));
          if (flip) {
            await tester.tap(find.byKey(const ValueKey('self-check-card')));
            await tester.pumpAndSettle();
          }
          final box = tester.widget<DecoratedBox>(
              find.descendant(of: find.byType(FlipCard), matching: find.byType(DecoratedBox)).first);
          return box.decoration as BoxDecoration;
        }

        final decor = theme.extension<AppDecor>()!;
        final own = await face();
        expect(own.color, decor.panel);
        final front = await face(from: 'Films');
        expect(front.color, decor.reviewCard);
        expect(front.border, Border.all(color: decor.reviewCardBorder));
        expect(find.text('from Films'), findsOneWidget);
        final back = await face(from: 'Films', flip: true);
        expect(back.color, decor.reviewCard);
      });
    }

    test('Classic is Ivory paper (#FFF7E6 / #EADCB6)', () {
      expect(AppDecor.classic.reviewCard, const Color(0xFFFFF7E6));
      expect(AppDecor.classic.reviewCardBorder, const Color(0xFFEADCB6));
    });
  });
}
