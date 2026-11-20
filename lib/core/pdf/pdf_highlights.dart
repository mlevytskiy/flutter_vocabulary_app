// The learner's highlights in one PDF (words-from-pdf T3): one entry per
// text, in PDF order. Immutable; every change returns a new value.

/// Where a highlight stands: a page (1-based) and a character range in that
/// page's text, end exclusive.
class PdfPlace {
  const PdfPlace(this.page, this.start, this.end);
  final int page;
  final int start;
  final int end;

  bool overlaps(int p, int s, int e) => p == page && s < end && e > start;

  int compareTo(PdfPlace o) => page != o.page ? page - o.page : start - o.start;

  Map<String, dynamic> toJson() => {'page': page, 'start': start, 'end': end};

  static PdfPlace? fromJson(Object? j) {
    if (j is! Map) return null;
    final p = j['page'], s = j['start'], e = j['end'];
    if (p is! int || s is! int || e is! int) return null;
    return PdfPlace(p, s, e);
  }
}

/// One highlighted word or phrase: its clean text, every place it stands and
/// the sentence of the first place.
class PdfHighlightEntry {
  const PdfHighlightEntry({required this.text, required this.places, required this.sentence});
  final String text;
  final List<PdfPlace> places;
  final String sentence;

  String get key => pdfHighlightKey(text);

  PdfPlace get first => places.first;

  Map<String, dynamic> toJson() => {
        'text': text,
        'places': [for (final p in places) p.toJson()],
        'sentence': sentence,
      };

  static PdfHighlightEntry? fromJson(Object? j) {
    if (j is! Map) return null;
    final text = j['text'], sentence = j['sentence'], places = j['places'];
    if (text is! String || sentence is! String || places is! List) return null;
    final ps = [for (final p in places) PdfPlace.fromJson(p)].whereType<PdfPlace>().toList();
    if (ps.isEmpty || text.trim().isEmpty) return null;
    ps.sort((a, b) => a.compareTo(b));
    return PdfHighlightEntry(text: text, places: ps, sentence: sentence);
  }
}

/// The most highlights one import sends, and the longest highlight text
/// (the Worker's bounds, contracts/openapi.yaml `PdfWordsRequest`).
const pdfMaxHighlightEntries = 100;
const pdfMaxHighlightChars = 100;

/// What two highlights share when they are "the same text" (trimmed, lower case).
String pdfHighlightKey(String text) => text.trim().toLowerCase();

class PdfHighlights {
  const PdfHighlights._(this.entries);
  static const empty = PdfHighlights._(<PdfHighlightEntry>[]);

  /// In PDF order: by the page and start of each entry's first place.
  final List<PdfHighlightEntry> entries;

  bool get isEmpty => entries.isEmpty;

  /// A tap on the word at [start, end) of [page]: removes the entry that
  /// has a place there (a word, or a phrase the tap is inside); else adds it.
  PdfHighlights tap(int page, int start, int end, String text, String sentence) {
    final hit = entries.where((e) => e.places.any((p) => p.overlaps(page, start, end)));
    if (hit.isNotEmpty) {
      return PdfHighlights._([for (final e in entries) if (!hit.contains(e)) e]);
    }
    return _add(page, start, end, text, sentence, entries);
  }

  /// A drag over the phrase at [start, end) of [page]: the entries with a
  /// place overlapping it are replaced by the phrase.
  PdfHighlights drag(int page, int start, int end, String text, String sentence) {
    final kept = [
      for (final e in entries)
        if (!e.places.any((p) => p.overlaps(page, start, end))) e,
    ];
    return _add(page, start, end, text, sentence, kept);
  }

  static PdfHighlights _add(
      int page, int start, int end, String text, String sentence, List<PdfHighlightEntry> from) {
    final clean = text.trim();
    if (clean.isEmpty) return PdfHighlights._(from);
    final key = pdfHighlightKey(clean);
    final place = PdfPlace(page, start, end);
    final out = <PdfHighlightEntry>[];
    var merged = false;
    for (final e in from) {
      if (e.key == key) {
        final ps = [...e.places, place]..sort((a, b) => a.compareTo(b));
        out.add(PdfHighlightEntry(text: e.text, places: ps, sentence: e.sentence));
        merged = true;
      } else {
        out.add(e);
      }
    }
    if (!merged) {
      out.add(PdfHighlightEntry(text: clean, places: [place], sentence: sentence));
    }
    out.sort((a, b) => a.first.compareTo(b.first));
    return PdfHighlights._(out);
  }

  Set<String> _held(Iterable<String> collectionWords) =>
      {for (final w in collectionWords) pdfHighlightKey(w)};

  /// How many entries count toward the maximum: those not already in the
  /// collection (AC-21, AC-26).
  int countedFor(Iterable<String> collectionWords) {
    final held = _held(collectionWords);
    return entries.where((e) => !held.contains(e.key)).length;
  }

  /// True when the counted entries are more than [maximum] (AC-09).
  bool overMaximum(int maximum, Iterable<String> collectionWords) =>
      countedFor(collectionWords) > maximum;

  /// More entries than one import may send (review-7).
  bool get tooManyEntries => entries.length > pdfMaxHighlightEntries;

  /// An entry's text is longer than the Worker accepts (review-7).
  bool get hasTooLongEntry => entries.any((e) => e.text.length > pdfMaxHighlightChars);

  Map<String, dynamic> toJson() => {
        'entries': [for (final e in entries) e.toJson()],
      };

  /// Reads what [toJson] wrote; anything unreadable is left out.
  factory PdfHighlights.fromJson(Object? json) {
    final list = json is Map ? json['entries'] : null;
    if (list is! List) return empty;
    final es = [for (final e in list) PdfHighlightEntry.fromJson(e)].whereType<PdfHighlightEntry>().toList()
      ..sort((a, b) => a.first.compareTo(b.first));
    return PdfHighlights._(es);
  }
}
