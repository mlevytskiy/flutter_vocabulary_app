import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_vocabulary_app/core/clone/clone_merge.dart';
import 'package:flutter_vocabulary_app/core/clone/page_snapshot.dart';
import 'package:flutter_vocabulary_app/core/models/word_box.dart';
import 'package:flutter_vocabulary_app/core/models/word_pair.dart';

/// clone-shared-collection T12: base x page x the learner's words become
/// change lines; the QG-1 table, apply, counts and told-about keys.

BaseRow _r(String word, [String tr = 'tr']) =>
    BaseRow(word: word, translation: tr);

PageBase _page(Map<String, BaseRow> rows,
        {String title = 'T', String description = 'D', List<String>? order}) =>
    PageBase(
        title: title,
        description: description,
        order: order ?? rows.keys.toList(),
        rows: rows);

WordPair _w(String id, String word, [String tr = 'tr']) =>
    WordPair(word: word, translation: tr)..rowId = id;

WordBox _box(String id, String word, {int reps = 0}) => WordBox()
  ..rowId = id
  ..word = word
  ..reps = reps;

List<ChangeLine> _diff(PageBase? base, PageBase page, List<WordPair> words,
        [List<WordBox> boxes = const []]) =>
    diffClone(
        base: base,
        page: page,
        words: words,
        boxes: boxes,
        name: 'T',
        description: 'D');

void main() {
  final base = _page({'a': _r('alpha'), 'b': _r('beta')});

  group('QG-1 table', () {
    test('page changed, learner did not touch it: checked change line', () {
      final page = _page({'a': _r('alpha', 'new'), 'b': _r('beta')});
      final l = _diff(base, page, [_w('a', 'alpha'), _w('b', 'beta')]);
      expect(l, hasLength(1));
      expect(l.single.kind, ChangeKind.changed);
      expect(l.single.field, 'translation');
      expect(l.single.oldValue, 'tr');
      expect(l.single.newValue, 'new');
      expect(l.single.checked, isTrue);
      expect(l.single.conflict, isNull);
    });

    test('edited by the learner and changed on the page: unchecked', () {
      final page = _page({'a': _r('alpha', 'new'), 'b': _r('beta')});
      final l = _diff(base, page,
          [_w('a', 'alpha', 'mine'), _w('b', 'beta')]);
      expect(l.single.checked, isFalse);
      expect(l.single.conflict, ConflictReason.edited);
      expect(l.single.localValue, 'mine');
    });

    test('learner edit equal to the page value: no line', () {
      final page = _page({'a': _r('alpha', 'new'), 'b': _r('beta')});
      expect(
          _diff(base, page, [_w('a', 'alpha', 'new'), _w('b', 'beta')]), isEmpty);
    });

    test('edited by the learner, deleted on the page: unchecked', () {
      final page = _page({'a': _r('alpha')});
      final l = _diff(base, page, [_w('a', 'alpha'), _w('b', 'beta', 'mine')]);
      expect(l.single.kind, ChangeKind.deleted);
      expect(l.single.checked, isFalse);
      expect(l.single.conflict, ConflictReason.edited);
    });

    test('studied by the learner, deleted on the page: unchecked', () {
      final page = _page({'a': _r('alpha')});
      final l = _diff(base, page, [_w('a', 'alpha'), _w('b', 'beta')],
          [_box('b', 'beta', reps: 2)]);
      expect(l.single.kind, ChangeKind.deleted);
      expect(l.single.conflict, ConflictReason.studied);
      expect(l.single.checked, isFalse);
    });

    test('untouched and deleted on the page: checked deleted line', () {
      final page = _page({'a': _r('alpha')});
      final l = _diff(base, page, [_w('a', 'alpha'), _w('b', 'beta')]);
      expect(l.single.kind, ChangeKind.deleted);
      expect(l.single.checked, isTrue);
      expect(l.single.conflict, isNull);
    });

    test('deleted by the learner, changed on the page: unchecked', () {
      final page = _page({'a': _r('alpha', 'new'), 'b': _r('beta')});
      final l = _diff(base, page, [_w('b', 'beta')]);
      expect(l.single.kind, ChangeKind.added);
      expect(l.single.rowId, 'a');
      expect(l.single.conflict, ConflictReason.deleted);
      expect(l.single.checked, isFalse);
    });

    test('deleted on both sides: no line', () {
      final page = _page({'a': _r('alpha')});
      expect(_diff(base, page, [_w('a', 'alpha')]), isEmpty);
    });

    test('deleted by the learner, unchanged on the page: no line', () {
      expect(_diff(base, base, [_w('b', 'beta')]), isEmpty);
    });

    test('added by the learner: no line', () {
      expect(
          _diff(base, base,
              [_w('a', 'alpha'), _w('b', 'beta'), _w('mine', 'own')]),
          isEmpty);
    });

    test('added on the page: checked added line', () {
      final page = _page({'a': _r('alpha'), 'b': _r('beta'), 'c': _r('gamma')});
      final l = _diff(base, page, [_w('a', 'alpha'), _w('b', 'beta')]);
      expect(l.single.kind, ChangeKind.added);
      expect(l.single.rowId, 'c');
      expect(l.single.checked, isTrue);
    });

    test('moved on the page: no line', () {
      final page = _page({'a': _r('alpha'), 'b': _r('beta')},
          order: ['b', 'a']);
      expect(_diff(base, page, [_w('a', 'alpha'), _w('b', 'beta')]), isEmpty);
    });

    test('collection name, description and tags are lines', () {
      final page = PageBase(
          title: 'T2',
          description: 'D',
          topicTags: const ['x'],
          order: const ['a', 'b'],
          rows: base.rows);
      final l = _diff(base, page, [_w('a', 'alpha'), _w('b', 'beta')]);
      expect(l.map((e) => e.field), ['title', 'topicTags']);
      expect(l.every((e) => e.kind == ChangeKind.collection), isTrue);
      expect(l.first.rowId, 'collection');
      expect(l.every((e) => e.checked), isTrue);
    });
  });

  test('a broken base offers every page value unchecked', () {
    final page = _page({'a': _r('alpha', 'new'), 'b': _r('beta'), 'c': _r('g')},
        title: 'T2');
    final l = _diff(null, page, [_w('a', 'alpha'), _w('b', 'beta')]);
    expect(l.map((e) => '${e.rowId}|${e.field}'),
        unorderedEquals(['collection|title', 'a|translation', 'c|row']));
    expect(l.every((e) => !e.checked), isTrue);
  });

  test('counts and new keys match the lines', () {
    final page = _page({'a': _r('alpha', 'new'), 'c': _r('gamma')},
        description: 'D2');
    final l = _diff(base, page, [_w('a', 'alpha'), _w('b', 'beta')]);
    final c = changeCounts(l);
    expect((c.added, c.changed, c.deleted, c.details), (1, 1, 1, 1));
    final keys = l.map((e) => e.key).toList();
    expect(keys, contains(matches(r'^a\|translation\|')));
    expect(keys, contains(matches(r'^collection\|description\|')));
    expect(newLineKeys(l, keys.take(2).toList()), keys.skip(2).toList());
    expect(newLineKeys(l, keys), isEmpty);
    final other = _diff(base, _page({'a': _r('alpha', 'other'), 'c': _r('gamma')}, description: 'D2'),
        [_w('a', 'alpha'), _w('b', 'beta')]);
    expect(other.firstWhere((e) => e.rowId == 'a').key,
        isNot(l.firstWhere((e) => e.rowId == 'a').key));
  });

  group('apply', () {
    test('keeps the box, rewrites WordBox.word, moves the base', () {
      final page = _page({'a': _r('alpha2'), 'b': _r('beta')});
      final words = [_w('a', 'alpha'), _w('b', 'beta')];
      final boxes = [_box('a', 'alpha', reps: 3), _box('b', 'beta')];
      final lines = _diff(base, page, words, boxes);
      final r = applyChanges(
          lines: lines,
          base: base,
          page: page,
          words: words,
          boxes: boxes);
      expect(r.words.first.word, 'alpha2');
      expect(r.boxes.first.word, 'alpha2');
      expect(r.boxes.first.reps, 3);
      expect(r.base.rows['a']!.word, 'alpha2');
      expect(words.first.word, 'alpha', reason: 'inputs are not changed');
    });

    test('unchecked lines move the base only', () {
      final page = _page({'a': _r('alpha', 'new'), 'b': _r('beta')},
          title: 'T2');
      final words = [_w('a', 'alpha', 'mine'), _w('b', 'beta')];
      final lines = _diff(base, page, words)
          .map((l) => l.withChecked(false))
          .toList();
      final r = applyChanges(
          lines: lines, base: base, page: page, words: words, boxes: const []);
      expect(r.words.first.translation, 'mine');
      expect(r.title, isNull);
      expect(r.base.rows['a']!.translation, 'new');
      expect(r.base.title, 'T2');
      expect(_diff(r.base, page, r.words), isEmpty);
    });

    test('added word goes after its page neighbour, else at the end; deleted goes with its box', () {
      final b2 = _page({'a': _r('alpha'), 'b': _r('beta')});
      final page = _page({'f': _r('first'), 'a': _r('alpha'), 'n': _r('new')},
          order: ['f', 'a', 'n']);
      final words = [_w('a', 'alpha'), _w('b', 'beta'), _w('own', 'mine')];
      final boxes = [_box('b', 'beta', reps: 1)];
      final lines = _diff(b2, page, words, boxes)
          .map((l) => l.withChecked(true))
          .toList();
      final r = applyChanges(
          lines: lines, base: b2, page: page, words: words, boxes: boxes);
      expect(r.words.map((w) => w.rowId), ['a', 'n', 'own', 'f']);
      expect(r.boxes, isEmpty);
    });

    test('taken collection lines are returned', () {
      final page = PageBase(
          title: 'T2',
          description: 'D',
          originTags: const ['o'],
          order: const ['a', 'b'],
          rows: base.rows);
      final words = [_w('a', 'alpha'), _w('b', 'beta')];
      final r = applyChanges(
          lines: _diff(base, page, words),
          base: base,
          page: page,
          words: words,
          boxes: const []);
      expect(r.title, 'T2');
      expect(r.originTags, ['o']);
      expect(r.description, isNull);
    });
  });
}
