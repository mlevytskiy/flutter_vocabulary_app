import '../models/word_box.dart';
import '../models/word_origin.dart';
import '../models/word_pair.dart';
import 'page_snapshot.dart';

/// Three-way merge of a clone against its page (clone-shared-collection
/// ADR-0004, sad F7): the base (the page as copied or last updated), the page
/// as last read and the learner's own words become change lines. Pure Dart;
/// nothing here reads or writes the store.

enum ChangeKind { added, changed, deleted, collection }

/// Why a line starts unchecked (AC-20).
enum ConflictReason {
  /// The learner edited this field (or the word) in the clone.
  edited,

  /// The learner deleted the word and the page changed it.
  deleted,

  /// The learner studied the word and the page deleted it.
  studied,

  /// There is no usable base, so nothing can be told apart (sad section 11).
  noBase,
}

const rowFields = [
  'word',
  'translation',
  'definition',
  'context',
  'contextForm',
  'contextTranslation',
  'origin',
];

/// One line of the Update list.
class ChangeLine {
  final ChangeKind kind;

  /// The row id, or `collection` for a name, description or tags line.
  final String rowId;

  /// A row field, a collection field (`title`, `description`, `originTags`,
  /// `topicTags`), or `row` for an added or deleted word.
  final String field;

  /// The base's value, the page's value and the learner's value, as text.
  final String oldValue;
  final String newValue;
  final String localValue;
  final ConflictReason? conflict;
  final bool checked;

  const ChangeLine({
    required this.kind,
    required this.rowId,
    required this.field,
    this.oldValue = '',
    this.newValue = '',
    this.localValue = '',
    this.conflict,
    required this.checked,
  });

  /// `rowId|field|hash of the page value` (data-model.md `notified`).
  String get key => '$rowId|$field|${_hash(newValue)}';

  ChangeLine withChecked(bool value) => ChangeLine(
        kind: kind,
        rowId: rowId,
        field: field,
        oldValue: oldValue,
        newValue: newValue,
        localValue: localValue,
        conflict: conflict,
        checked: value,
      );
}

String _hash(String s) {
  var h = 0x811c9dc5;
  for (final c in s.codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0xffffffff;
  }
  return h.toRadixString(16);
}

String _originText(PageOrigin? o) =>
    o == null ? '' : '${o.film}|${o.season ?? ''}|${o.episode ?? ''}|${o.time}';

String _baseValue(BaseRow r, String field) => switch (field) {
      'word' => r.word,
      'translation' => r.translation,
      'definition' => r.definition,
      'context' => r.context,
      'contextForm' => r.contextForm,
      'contextTranslation' => r.contextTranslation,
      _ => _originText(r.origin),
    };

String _localValue(WordPair w, String field) => switch (field) {
      'word' => w.word,
      'translation' => w.translation,
      'definition' => w.definition,
      'context' => w.context,
      'contextForm' => w.contextForm ?? '',
      'contextTranslation' => w.sentenceTranslation ?? '',
      _ => w.origin.typeOfSource == SourceType.movie
          ? _originText(PageOrigin(
              film: w.origin.movieName,
              season: w.origin.season,
              episode: w.origin.episode,
              time: w.origin.time))
          : '',
    };

String _rowText(BaseRow r) =>
    [for (final f in rowFields) _baseValue(r, f)].join('\u0001');

String _tags(List<String> t) => t.join(', ');

bool _studied(String rowId, String word, List<WordBox> boxes) => boxes.any(
    (b) =>
        b.rowId == rowId &&
        b.word == word.trim().toLowerCase() &&
        (b.reps > 0 || b.box > 1 || b.historyAt.isNotEmpty));

/// The change lines between [base] and [page], against the learner's [words]
/// and [boxes] and the collection's own fields. [base] null is a broken base:
/// every page value that differs is offered, unchecked.
List<ChangeLine> diffClone({
  required PageBase? base,
  required PageBase page,
  required List<WordPair> words,
  required List<WordBox> boxes,
  String name = '',
  String description = '',
  List<String> originTags = const [],
  List<String> topicTags = const [],
}) {
  final lines = <ChangeLine>[];
  final local = {for (final w in words) w.rowId: w};
  final noBase = base == null;

  // Collection fields.
  void collection(String field, String baseV, String pageV, String localV) {
    if (pageV == localV) return;
    if (!noBase && pageV == baseV) return;
    final edited = !noBase && localV != baseV;
    lines.add(ChangeLine(
      kind: ChangeKind.collection,
      rowId: 'collection',
      field: field,
      oldValue: baseV,
      newValue: pageV,
      localValue: localV,
      conflict: noBase
          ? ConflictReason.noBase
          : edited
              ? ConflictReason.edited
              : null,
      checked: !noBase && !edited,
    ));
  }

  collection('title', base?.title ?? '', page.title, name);
  collection('description', base?.description ?? '', page.description,
      description);
  collection('originTags', _tags(base?.originTags ?? const []),
      _tags(page.originTags), _tags(originTags));
  collection('topicTags', _tags(base?.topicTags ?? const []),
      _tags(page.topicTags), _tags(topicTags));

  // Rows the page has.
  for (final id in page.order) {
    final p = page.rows[id];
    if (p == null) continue;
    final b = base?.rows[id];
    final w = local[id];
    if (w == null) {
      if (b != null && _rowText(b) == _rowText(p)) continue; // learner deleted it, page did not touch it
      final conflict = noBase
          ? ConflictReason.noBase
          : b != null
              ? ConflictReason.deleted
              : null;
      lines.add(ChangeLine(
        kind: ChangeKind.added,
        rowId: id,
        field: 'row',
        newValue: _rowText(p),
        conflict: conflict,
        checked: conflict == null,
      ));
      continue;
    }
    if (b == null && !noBase) continue; // both sides have it; nothing to offer
    for (final f in rowFields) {
      final pv = _baseValue(p, f);
      final lv = _localValue(w, f);
      if (pv == lv) continue;
      final bv = b == null ? null : _baseValue(b, f);
      if (bv != null && pv == bv) continue; // the page did not change it
      final edited = bv != null && lv != bv;
      lines.add(ChangeLine(
        kind: ChangeKind.changed,
        rowId: id,
        field: f,
        oldValue: bv ?? lv,
        newValue: pv,
        localValue: lv,
        conflict: bv == null
            ? ConflictReason.noBase
            : edited
                ? ConflictReason.edited
                : null,
        checked: bv != null && !edited,
      ));
    }
  }

  // Rows the page dropped.
  if (base != null) {
    for (final id in base.order) {
      final b = base.rows[id];
      final w = local[id];
      if (b == null || w == null || page.rows.containsKey(id)) continue;
      final edited = rowFields.any((f) => _localValue(w, f) != _baseValue(b, f));
      final conflict = edited
          ? ConflictReason.edited
          : _studied(id, w.word, boxes)
              ? ConflictReason.studied
              : null;
      lines.add(ChangeLine(
        kind: ChangeKind.deleted,
        rowId: id,
        field: 'row',
        oldValue: _rowText(b),
        localValue: _rowText(BaseRow(
          word: w.word,
          translation: w.translation,
        )),
        conflict: conflict,
        checked: conflict == null,
      ));
    }
  }
  return lines;
}

/// The numbers the snackbar tells (sad F6).
class ChangeCounts {
  final int added;
  final int changed;
  final int deleted;
  final int details;
  const ChangeCounts(this.added, this.changed, this.deleted, this.details);
}

/// Words added, words with a changed field, words deleted, and details
/// (name, description, tags) lines.
ChangeCounts changeCounts(List<ChangeLine> lines) => ChangeCounts(
      lines.where((l) => l.kind == ChangeKind.added).length,
      {for (final l in lines) if (l.kind == ChangeKind.changed) l.rowId}.length,
      lines.where((l) => l.kind == ChangeKind.deleted).length,
      lines.where((l) => l.kind == ChangeKind.collection).length,
    );

/// The keys of [lines] not in [notified]: what raises the snackbar (AC-23).
List<String> newLineKeys(List<ChangeLine> lines, List<String> notified) {
  final told = notified.toSet();
  return [
    for (final l in lines)
      if (!told.contains(l.key)) l.key,
  ];
}

/// What Take changes stores: the new words, boxes and base, and the collection
/// fields a checked line changed (null when not taken).
class MergeResult {
  final List<WordPair> words;
  final List<WordBox> boxes;
  final PageBase base;
  final String? title;
  final String? description;
  final List<String>? originTags;
  final List<String>? topicTags;

  const MergeResult({
    required this.words,
    required this.boxes,
    required this.base,
    this.title,
    this.description,
    this.originTags,
    this.topicTags,
  });
}

void _setField(WordPair w, String field, BaseRow p) {
  switch (field) {
    case 'word':
      w.word = p.word;
    case 'translation':
      w.translation = p.translation;
    case 'definition':
      w.definition = p.definition;
    case 'context':
      w.context = p.context;
      w.contextKind = p.context.isEmpty ? ContextKind.none : ContextKind.source;
    case 'contextForm':
      w.contextForm = p.contextForm.isEmpty ? null : p.contextForm;
    case 'contextTranslation':
      w.sentenceTranslation =
          p.contextTranslation.isEmpty ? null : p.contextTranslation;
      w.sentenceTranslationOf = p.contextTranslation.isEmpty ? null : w.context;
    case 'origin':
      final o = p.origin;
      w.origin = WordOrigin();
      if (o != null) {
        w.origin
          ..typeOfSource = SourceType.movie
          ..movieName = o.film
          ..season = o.season
          ..episode = o.episode
          ..time = o.time;
      }
  }
}

BaseRow _withField(BaseRow r, String field, BaseRow p) => BaseRow(
      word: field == 'word' ? p.word : r.word,
      translation: field == 'translation' ? p.translation : r.translation,
      definition: field == 'definition' ? p.definition : r.definition,
      context: field == 'context' ? p.context : r.context,
      contextForm: field == 'contextForm' ? p.contextForm : r.contextForm,
      contextTranslation:
          field == 'contextTranslation' ? p.contextTranslation : r.contextTranslation,
      origin: field == 'origin' ? p.origin : r.origin,
    );

/// Applies the checked [lines] to the learner's words and boxes, and moves
/// the base to the page's value for every listed line, checked or not. The
/// inputs are not changed. A broken [base] (null) becomes the page.
MergeResult applyChanges({
  required List<ChangeLine> lines,
  required PageBase? base,
  required PageBase page,
  required List<WordPair> words,
  required List<WordBox> boxes,
}) {
  final out = [for (final w in words) w.copy()];
  var outBoxes = [for (final b in boxes) b.copy()];
  final rows = {...?base?.rows};
  String? title, description;
  List<String>? originTags, topicTags;
  var baseTitle = base?.title ?? '';
  var baseDescription = base?.description ?? '';
  var baseOrigin = base?.originTags ?? const <String>[];
  var baseTopic = base?.topicTags ?? const <String>[];

  for (final l in lines) {
    final p = page.rows[l.rowId];
    switch (l.kind) {
      case ChangeKind.collection:
        switch (l.field) {
          case 'title':
            baseTitle = page.title;
            if (l.checked) title = page.title;
          case 'description':
            baseDescription = page.description;
            if (l.checked) description = page.description;
          case 'originTags':
            baseOrigin = page.originTags;
            if (l.checked) originTags = [...page.originTags];
          default:
            baseTopic = page.topicTags;
            if (l.checked) topicTags = [...page.topicTags];
        }
      case ChangeKind.added:
        if (p == null) break;
        rows[l.rowId] = p;
        if (!l.checked) break;
        final w = WordPair()..rowId = l.rowId;
        for (final f in rowFields) {
          _setField(w, f, p);
        }
        final at = page.order.indexOf(l.rowId);
        final prev = at > 0 ? page.order[at - 1] : null;
        final i = prev == null ? -1 : out.indexWhere((e) => e.rowId == prev);
        i < 0 ? out.add(w) : out.insert(i + 1, w);
      case ChangeKind.changed:
        if (p == null) break;
        final b = rows[l.rowId];
        if (b != null) rows[l.rowId] = _withField(b, l.field, p);
        if (!l.checked) break;
        final w = out.where((e) => e.rowId == l.rowId).firstOrNull;
        if (w == null) break;
        _setField(w, l.field, p);
        if (l.field == 'word') {
          for (final box in outBoxes) {
            if (box.rowId == l.rowId) box.word = p.word.trim().toLowerCase();
          }
        }
      case ChangeKind.deleted:
        rows.remove(l.rowId);
        if (!l.checked) break;
        out.removeWhere((e) => e.rowId == l.rowId);
        outBoxes = [for (final b in outBoxes) if (b.rowId != l.rowId) b];
    }
  }

  final newBase = base == null
      ? PageBase(
          title: page.title,
          description: page.description,
          originTags: page.originTags,
          topicTags: page.topicTags,
          order: page.order,
          rows: page.rows)
      : PageBase(
          title: baseTitle,
          description: baseDescription,
          originTags: baseOrigin,
          topicTags: baseTopic,
          order: [
            for (final id in page.order)
              if (rows.containsKey(id)) id,
            for (final id in base.order)
              if (rows.containsKey(id) && !page.order.contains(id)) id,
          ],
          rows: rows);
  return MergeResult(
    words: out,
    boxes: outBoxes,
    base: newBase,
    title: title,
    description: description,
    originTags: originTags,
    topicTags: topicTags,
  );
}
