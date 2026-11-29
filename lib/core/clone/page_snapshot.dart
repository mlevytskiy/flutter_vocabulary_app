import 'dart:convert';

/// A film word's origin as the page shows it (`rows.origin_json`).
class PageOrigin {
  final String film;
  final int? season;
  final int? episode;
  final String time;
  const PageOrigin({
    required this.film,
    this.season,
    this.episode,
    this.time = '',
  });

  static PageOrigin? tryParse(Object? json) {
    if (json is! Map) return null;
    final film = json['film'];
    if (film is! String) return null;
    final season = json['season'];
    final episode = json['episode'];
    final time = json['time'];
    return PageOrigin(
      film: film,
      season: season is int ? season : null,
      episode: episode is int ? episode : null,
      time: time is String ? time : '',
    );
  }

  Map<String, Object?> toJson() =>
      {'film': film, 'season': season, 'episode': episode, 'time': time};

  @override
  bool operator ==(Object other) =>
      other is PageOrigin &&
      other.film == film &&
      other.season == season &&
      other.episode == episode &&
      other.time == time;

  @override
  int get hashCode => Object.hash(film, season, episode, time);
}

/// One word of the page, in page order.
class PageRow {
  final String rowId;
  final int position;
  final String? sourceId;
  final String word;
  final String translation;
  final String definition;
  final String? context;
  final String? contextForm;
  final String? contextTranslation;
  final PageOrigin? origin;

  const PageRow({
    required this.rowId,
    this.position = 0,
    this.sourceId,
    required this.word,
    required this.translation,
    this.definition = '',
    this.context,
    this.contextForm,
    this.contextTranslation,
    this.origin,
  });

  factory PageRow.fromJson(Map<String, dynamic> j) => PageRow(
        rowId: j['rowId'] as String,
        position: (j['position'] as num?)?.toInt() ?? 0,
        sourceId: j['sourceId'] as String?,
        word: j['word'] as String,
        translation: j['translation'] as String,
        definition: (j['definition'] as String?) ?? '',
        context: j['context'] as String?,
        contextForm: j['contextForm'] as String?,
        contextTranslation: j['contextTranslation'] as String?,
        origin: PageOrigin.tryParse(j['origin']),
      );
}

/// A published source: a photo (bytes fetched when [arrived]) or a set.
class PageSource {
  final String id;
  final int ord;
  final String kind; // photo | set
  final String? name;
  final String? url;
  final bool arrived;
  final String? mediaType;

  const PageSource({
    required this.id,
    required this.ord,
    required this.kind,
    this.name,
    this.url,
    required this.arrived,
    this.mediaType,
  });

  bool get isPhoto => kind == 'photo';

  factory PageSource.fromJson(Map<String, dynamic> j) => PageSource(
        id: j['id'] as String,
        ord: (j['ord'] as num?)?.toInt() ?? 0,
        kind: j['kind'] as String,
        name: j['name'] as String?,
        url: j['url'] as String?,
        arrived: j['arrived'] == true,
        mediaType: j['mediaType'] as String?,
      );
}

/// A film dialogue of the page. The lines and words keep the Worker's own
/// shape in [raw]; the app only needs the id and whether a picture is there.
class PageDialogue {
  final String id;
  final int position;
  final bool hasPicture;
  final Map<String, dynamic> raw;

  const PageDialogue({
    required this.id,
    required this.position,
    required this.hasPicture,
    required this.raw,
  });

  factory PageDialogue.fromJson(Map<String, dynamic> j) => PageDialogue(
        id: j['id'] as String,
        position: (j['position'] as num?)?.toInt() ?? 0,
        hasPicture: j['picture'] != null,
        raw: j,
      );
}

/// The whole page as read from the feed without a cursor (`full: true`).
class PageSnapshot {
  final int rev;
  final String? title;
  final String? description;
  final List<String> originTags;
  final List<String> topicTags;
  final String detail;
  final List<PageRow> rows;
  final List<PageSource> sources;
  final List<PageDialogue> dialogues;

  const PageSnapshot({
    required this.rev,
    this.title,
    this.description,
    this.originTags = const [],
    this.topicTags = const [],
    this.detail = 'translation',
    this.rows = const [],
    this.sources = const [],
    this.dialogues = const [],
  });

  factory PageSnapshot.fromJson(Map<String, dynamic> j) {
    final tags = j['tags'];
    List<String> tagList(String key) => tags is Map && tags[key] is List
        ? [for (final t in tags[key] as List) t as String]
        : const [];
    List<T> list<T>(String key, T Function(Map<String, dynamic>) f) => [
          for (final e in (j[key] as List? ?? const []))
            f(Map<String, dynamic>.from(e as Map))
        ];
    return PageSnapshot(
      rev: (j['rev'] as num).toInt(),
      title: j['title'] as String?,
      description: j['description'] as String?,
      originTags: tagList('origin'),
      topicTags: tagList('topic'),
      detail: (j['detail'] as String?) ?? 'translation',
      rows: list('rows', PageRow.fromJson),
      sources: list('sources', PageSource.fromJson),
      dialogues: list('dialogues', PageDialogue.fromJson),
    );
  }
}

/// One row as kept in a page base: the fields a change line can differ in.
class BaseRow {
  final String word;
  final String translation;
  final String definition;
  final String context;
  final String contextForm;
  final String contextTranslation;
  final PageOrigin? origin;

  const BaseRow({
    required this.word,
    required this.translation,
    this.definition = '',
    this.context = '',
    this.contextForm = '',
    this.contextTranslation = '',
    this.origin,
  });

  factory BaseRow.fromJson(Map<String, dynamic> j) => BaseRow(
        word: j['word'] as String,
        translation: j['translation'] as String,
        definition: (j['definition'] as String?) ?? '',
        context: (j['context'] as String?) ?? '',
        contextForm: (j['contextForm'] as String?) ?? '',
        contextTranslation: (j['contextTranslation'] as String?) ?? '',
        origin: PageOrigin.tryParse(j['origin']),
      );

  Map<String, Object?> toJson() => {
        'word': word,
        'translation': translation,
        'definition': definition,
        'context': context,
        'contextForm': contextForm,
        'contextTranslation': contextTranslation,
        if (origin != null) 'origin': origin!.toJson(),
      };
}

/// The page as copied or last updated (the base) or as last read, in the
/// shape `WordCollection.originalPageBase` stores (data-model.md).
class PageBase {
  final String title;
  final String description;
  final List<String> originTags;
  final List<String> topicTags;
  final List<String> order;
  final Map<String, BaseRow> rows;

  const PageBase({
    this.title = '',
    this.description = '',
    this.originTags = const [],
    this.topicTags = const [],
    this.order = const [],
    this.rows = const {},
  });

  factory PageBase.fromSnapshot(PageSnapshot s) => PageBase(
        title: s.title ?? '',
        description: s.description ?? '',
        originTags: s.originTags,
        topicTags: s.topicTags,
        order: [for (final r in s.rows) r.rowId],
        rows: {
          for (final r in s.rows)
            r.rowId: BaseRow(
              word: r.word,
              translation: r.translation,
              definition: r.definition,
              context: r.context ?? '',
              contextForm: r.contextForm ?? '',
              contextTranslation: r.contextTranslation ?? '',
              origin: r.origin,
            ),
        },
      );

  factory PageBase.fromJson(Map<String, dynamic> j) {
    final c = Map<String, dynamic>.from(j['collection'] as Map);
    return PageBase(
      title: (c['title'] as String?) ?? '',
      description: (c['description'] as String?) ?? '',
      originTags: [for (final t in c['originTags'] as List) t as String],
      topicTags: [for (final t in c['topicTags'] as List) t as String],
      order: [for (final id in j['order'] as List) id as String],
      rows: {
        for (final e in (j['rows'] as Map).entries)
          e.key as String:
              BaseRow.fromJson(Map<String, dynamic>.from(e.value as Map)),
      },
    );
  }

  Map<String, Object?> toJson() => {
        'collection': {
          'title': title,
          'description': description,
          'originTags': originTags,
          'topicTags': topicTags,
        },
        'order': order,
        'rows': {for (final e in rows.entries) e.key: e.value.toJson()},
      };
}

/// A picture that did not arrive yet (`kind`: photo or scene).
class MissingPicture {
  final String kind;
  final String id;
  const MissingPicture(this.kind, this.id);

  @override
  bool operator ==(Object other) =>
      other is MissingPicture && other.kind == kind && other.id == id;

  @override
  int get hashCode => Object.hash(kind, id);
}

/// The whole `originalPageBase` JSON (version 1). A string that does not
/// parse is "no base": [tryParse] answers null.
class OriginalPageState {
  final PageBase base;
  final PageBase page;
  final List<String> notified;
  final List<MissingPicture> missingPictures;

  const OriginalPageState({
    required this.base,
    required this.page,
    this.notified = const [],
    this.missingPictures = const [],
  });

  static OriginalPageState? tryParse(String? text) {
    if (text == null || text.isEmpty) return null;
    try {
      final j = jsonDecode(text);
      if (j is! Map || j['v'] != 1) return null;
      return OriginalPageState(
        base: PageBase.fromJson(Map<String, dynamic>.from(j['base'] as Map)),
        page: PageBase.fromJson(Map<String, dynamic>.from(j['page'] as Map)),
        notified: [for (final k in j['notified'] as List) k as String],
        missingPictures: [
          for (final m in j['missingPictures'] as List)
            MissingPicture((m as Map)['kind'] as String, m['id'] as String),
        ],
      );
    } catch (_) {
      return null;
    }
  }

  String toJsonString() => jsonEncode({
        'v': 1,
        'base': base.toJson(),
        'page': page.toJson(),
        'notified': notified,
        'missingPictures': [
          for (final m in missingPictures) {'kind': m.kind, 'id': m.id}
        ],
      });
}
