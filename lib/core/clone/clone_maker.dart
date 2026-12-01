import 'dart:typed_data';

import '../models/collection_name.dart';
import '../models/film_dialogue.dart';
import '../models/name_kind.dart';
import '../models/session_source.dart';
import '../models/story_run.dart';
import '../models/word_collection.dart';
import '../models/word_origin.dart';
import '../models/word_pair.dart';
import '../services/collection_store.dart';
import '../services/source_photo_store.dart';
import '../services/story_picture_store.dart';
import '../services/story_run_store.dart';
import 'page_snapshot.dart';
import 'shared_page_client.dart';

/// The page's name as a collection name: spaces collapsed, at most 60
/// characters; '' when it has none.
String _pageName(PageSnapshot s) {
  final title = (s.title ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();
  return title.length > 60 ? title.substring(0, 60).trim() : title;
}

/// The name a copy of [s] gets unless the learner changes it.
String defaultCloneName(PageSnapshot s) {
  final name = _pageName(s);
  return name.isNotEmpty && collectionNameProblem(name) == null
      ? name
      : 'Vocabulary';
}

/// The collection a page becomes when a learner adds it: every word with its
/// page row id, in page order, wordless rows left out, no learning progress,
/// `publishedId` and `editToken` null, the base and the page both this
/// snapshot (clone-shared-collection AC-13, AC-14, data-model.md). The
/// pictures are not here yet: sources are declared, [CloneMaker] fetches them.
///
/// [name], when given and valid, is the learner's own name for the copy;
/// otherwise the page's name ([defaultCloneName]).
WordCollection cloneFromSnapshot(String pageId, PageSnapshot s,
    {String? name}) {
  final clone = WordCollection.create();
  final rows = [
    for (final r in s.rows)
      if (r.word.trim().isNotEmpty) r,
  ];
  final own = name?.replaceAll(RegExp(r'\s+'), ' ').trim() ?? '';
  final shortened =
      own.isNotEmpty && collectionNameProblem(own) == null ? own : _pageName(s);
  final named =
      shortened.isNotEmpty && collectionNameProblem(shortened) == null;
  final description = (s.description ?? '').trim();
  final sourceIds = {for (final src in s.sources) src.id};
  final base = PageBase.fromSnapshot(PageSnapshot(
    rev: s.rev,
    title: s.title,
    description: s.description,
    originTags: s.originTags,
    topicTags: s.topicTags,
    rows: rows,
  ));
  clone
    ..name = named ? shortened : 'Vocabulary'
    ..nameKind = named ? NameKind.byUser : NameKind.undefined
    ..description = description.isEmpty ? null : description
    ..descriptionKind =
        description.isEmpty ? NameKind.undefined : NameKind.byUser
    ..originTags = [...s.originTags]
    ..topicTags = [...s.topicTags]
    ..words = [for (final r in rows) _wordOf(r, sourceIds)]
    ..sources = [
      for (final src in s.sources)
        SessionSource()
          ..id = src.id
          ..fileName = src.isPhoto ? '${src.id}.jpg' : ''
          ..takenAt = clone.updatedAt
          ..kind = src.isPhoto ? SourceKind.photo : SourceKind.set
          ..name = src.name
          ..url = src.url,
    ]
    ..dialogues = [
      for (final d in s.dialogues)
        if (_dialogueRowIds(d, rows) case final ids when ids.isNotEmpty)
          FilmDialogue()
            ..id = d.id
            ..lines = [
              for (final l in (d.raw['lines'] as List? ?? const [])) '$l'
            ]
            ..wordRowIds = ids,
    ]
    ..originalPageId = pageId
    ..originalPageRev = s.rev
    ..originalPageBase =
        OriginalPageState(base: base, page: base).toJsonString();
  return clone;
}

List<String> _dialogueRowIds(PageDialogue d, List<PageRow> rows) {
  final copied = {for (final r in rows) r.rowId};
  return [
    for (final w in (d.raw['words'] as List? ?? const []))
      if (w is Map && copied.contains(w['rowId'])) w['rowId'] as String,
  ];
}

WordPair _wordOf(PageRow r, Set<String> sourceIds) {
  final w = WordPair(word: r.word, translation: r.translation)
    ..rowId = r.rowId
    ..definition = r.definition
    ..sourceId = sourceIds.contains(r.sourceId) ? r.sourceId : null;
  final text = r.context ?? '';
  if (text.isNotEmpty) {
    w.wordContext
      ..text = text
      ..kind = ContextKind.source
      ..form = r.contextForm
      ..translation = r.contextTranslation
      ..translationOf = r.contextTranslation == null ? null : text;
  }
  final o = r.origin;
  if (o != null) {
    w.origin
      ..typeOfSource = SourceType.movie
      ..movieName = o.film
      ..season = o.season
      ..episode = o.episode
      ..time = o.time;
  }
  return w;
}

/// Adds a shared page to the phone: makes and files the clone, then fetches
/// its photos and scene pictures (sad section 6, F4). A picture that does not
/// arrive is listed in the base's `missingPictures` and its place shows
/// "Photo not available" until a later check fetches it (AC-27).
class CloneMaker {
  final CollectionStore store;
  final SharedPageClient client;
  final SourcePhotoStore photos;
  final StoryPictureStore pictures;
  final StoryRunStore runs;

  CloneMaker({
    required this.store,
    required this.client,
    required this.photos,
    required this.pictures,
    required this.runs,
  });

  /// The stored clone (current collection), or null when it could not be
  /// stored (see [CollectionStore.createClone]).
  Future<WordCollection?> add(
    String pageId,
    PageSnapshot snapshot, {
    String? folderId,
    String? newFolderName,
    String? name,
    bool makeCurrent = true,
  }) async {
    final clone = await store.createClone(
        cloneFromSnapshot(pageId, snapshot, name: name),
        makeCurrent: makeCurrent,
        folderId: folderId,
        newFolderName: newFolderName);
    if (clone == null) return null;
    final missing = <MissingPicture>[];
    final sceneRuns = <String, String>{};
    for (final src in snapshot.sources) {
      if (!src.isPhoto) continue;
      final bytes =
          src.arrived ? await _bytes(client.photoBytes(pageId, src.id)) : null;
      final kept = bytes == null ? null : await photos.keepAs(src.id, bytes);
      if (kept == null) missing.add(MissingPicture('photo', src.id));
    }
    for (final d in snapshot.dialogues) {
      if (!d.hasPicture || !clone.dialogues.any((c) => c.id == d.id)) continue;
      final bytes = await _bytes(client.scenePictureBytes(pageId, d.id));
      final runId = bytes == null
          ? null
          : await _keepScene(clone.collectionId, d.id, bytes);
      if (runId == null) {
        missing.add(MissingPicture('scene', d.id));
      } else {
        sceneRuns[d.id] = runId;
      }
    }
    await store.update(clone.collectionId, (c) {
      for (final d in c.dialogues) {
        if (sceneRuns[d.id] case final runId?) d.scenePictureRunId = runId;
      }
      final state = OriginalPageState.tryParse(c.originalPageBase);
      if (state != null) {
        c.originalPageBase = OriginalPageState(
          base: state.base,
          page: state.page,
          notified: state.notified,
          missingPictures: missing,
        ).toJsonString();
      }
    });
    return clone;
  }

  /// Fetches the pictures a clone still misses (AC-27): [still] are the ones
  /// that did not arrive again, [sceneRuns] the scene runs now kept, by
  /// dialogue id.
  Future<({List<MissingPicture> still, Map<String, String> sceneRuns})>
      fetchMissing(WordCollection clone, List<MissingPicture> missing) async {
    final pageId = clone.originalPageId;
    final still = <MissingPicture>[];
    final sceneRuns = <String, String>{};
    for (final m in missing) {
      if (pageId == null) {
        still.add(m);
      } else if (m.kind == 'photo') {
        final bytes = await _bytes(client.photoBytes(pageId, m.id));
        final kept = bytes == null ? null : await photos.keepAs(m.id, bytes);
        if (kept == null) still.add(m);
      } else {
        final bytes = await _bytes(client.scenePictureBytes(pageId, m.id));
        final runId = bytes == null
            ? null
            : await _keepScene(clone.collectionId, m.id, bytes);
        if (runId == null) {
          still.add(m);
        } else {
          sceneRuns[m.id] = runId;
        }
      }
    }
    return (still: still, sceneRuns: sceneRuns);
  }

  Future<Uint8List?> _bytes(Future<PageResult<Uint8List>> read) async {
    final r = await read;
    return r is Read<Uint8List> && r.value.isNotEmpty ? r.value : null;
  }

  /// Keeps a scene picture as a finished scene run (what a dialogue's picture
  /// is read through); null when it could not be kept.
  Future<String?> _keepScene(
      String collectionId, String dialogueId, Uint8List bytes) async {
    final runId = '$collectionId-$dialogueId';
    final path = await pictures.write(runId, 1, bytes);
    if (path == null) return null;
    await runs.put(StoryRun()
      ..runId = runId
      ..collectionId = collectionId
      ..groupId = dialogueId
      ..groupName = ''
      ..startedAt = DateTime.now()
      ..kind = StoryRunKind.scene
      ..outcome = 'done'
      ..collected = true
      ..steps = [
        StoryStep()
          ..role = 'picture'
          ..attempt = 1
          ..outcome = 'done'
          ..picturePath = path,
      ]);
    return runId;
  }
}
