import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_vocabulary_app/core/models/story_run.dart';
import 'package:flutter_vocabulary_app/core/models/word_box.dart';
import 'package:flutter_vocabulary_app/core/models/review_log.dart';
import 'package:flutter_vocabulary_app/core/models/word_collection.dart';
import 'package:flutter_vocabulary_app/core/models/word_group.dart';
import 'package:flutter_vocabulary_app/core/models/word_pair.dart';
import 'package:flutter_vocabulary_app/core/providers.dart';
import 'package:flutter_vocabulary_app/core/services/collection_store.dart';
import 'package:flutter_vocabulary_app/core/services/learn_topics_service.dart';
import 'package:flutter_vocabulary_app/core/services/learner_profile_store.dart';
import 'package:flutter_vocabulary_app/core/services/story_picture_store.dart';
import 'package:flutter_vocabulary_app/core/services/story_run_store.dart';
import 'package:flutter_vocabulary_app/core/services/talk_picture_service.dart';
import 'package:flutter_vocabulary_app/core/story/story_run_tracker.dart';
import 'package:flutter_vocabulary_app/features/learn/flow/flow_stories.dart';
import 'package:flutter_vocabulary_app/features/learn/flow/flow_words.dart';
import 'package:flutter_vocabulary_app/features/learn/flow/learn_flow_notifier.dart';
import 'package:flutter_vocabulary_app/features/learn/flow/story_slots.dart';
import 'package:flutter_vocabulary_app/features/learn/session/self_check.dart';
import 'package:flutter_vocabulary_app/features/words/words_notifier.dart';

import 'fake_warm_up.dart';
import 'fake_learn_practice.dart';

/// learn-welcome T10 (ADR-0001, ADR-0004; AC-01, AC-08, AC-09, AC-13, AC-16):
/// the LearnFlow notifier over fakes of the store, the story runs, the
/// tracker, the topics and the picture, with a fixed clock.

final _now = DateTime(2026, 10, 30, 10);

class _OtherCurrent extends WordsNotifier {
  @override
  Future<WordCollection> build() async => WordCollection.create()..collectionId = 'other';
}

class _Store implements CollectionStore {
  _Store(this.collection, [this.others = const {}]);
  final WordCollection collection;

  /// Other collections, by id (learning-progress: review words).
  final Map<String, WordCollection> others;
  int updates = 0;
  final updated = <String>[];

  @override
  Future<WordCollection?> byId(String collectionId) async =>
      collectionId == collection.collectionId ? collection : others[collectionId];

  @override
  Future<bool> isBinned(WordCollection c) async => false;

  @override
  Future<bool> updateWithLogs(String collectionId, List<ReviewLog> Function(WordCollection) change) =>
      update(collectionId, (c) => change(c));

  /// New words already started this learning day (fsrs-statuses limit).
  int newToday = 0;

  @override
  Future<int> newWordsSince(DateTime start) async => newToday;

  @override
  Future<bool> update(String collectionId, void Function(WordCollection) change) async {
    updates++;
    updated.add(collectionId);
    change(collectionId == collection.collectionId ? collection : others[collectionId]!);
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation i) => throw StateError('unexpected ${i.memberName}');
}

class _Runs implements StoryRunStore {
  final runs = <StoryRun>[];
  final _changes = StreamController<void>.broadcast();

  void emit(StoryRun run) {
    runs
      ..removeWhere((r) => r.runId == run.runId)
      ..insert(0, run);
    _changes.add(null);
  }

  @override
  Future<List<StoryRun>> newestFirst() async => [...runs];

  @override
  Stream<StoryRun?> watch(String runId) async* {
    yield runs.where((r) => r.runId == runId).firstOrNull;
    await for (final _ in _changes.stream) {
      yield runs.where((r) => r.runId == runId).firstOrNull;
    }
  }

  @override
  dynamic noSuchMethod(Invocation i) => throw StateError('unexpected ${i.memberName}');
}

class _Tracker extends StoryRunTracker {
  final started = <WordGroup>[];
  final replacing = <bool>[];
  final extras = <List<Map<String, String>>?>[];
  int follows = 0;
  int released = 0;
  bool refuse = false;

  @override
  StoryTrackerState build() => const StoryTrackerState();

  @override
  StoryFollow follow() {
    follows++;
    return StoryFollow.forTest(() => released++);
  }

  @override
  Future<String?> startFor(String collectionId, WordGroup group,
      {bool replacing = false, List<Map<String, String>>? extras}) async {
    started.add(group);
    this.extras.add(extras);
    this.replacing.add(replacing);
    return refuse ? null : 'run-${started.length}';
  }
}

class _Topics extends LearnTopicsService {
  final asked = <List<String>>[];

  @override
  PendingTopics start(List<String> words, {String? level, String? goal, String? daily, String? mood}) {
    asked.add(words);
    return super.start(const []);
  }
}

class _Picture extends TalkPictureService {
  final prompts = <String>[];
  final bytes = Completer<Uint8List?>();

  @override
  Future<Uint8List?> draw(String prompt) {
    prompts.add(prompt);
    return bytes.future;
  }
}

/// The picture files as the store finds them now: under this install's
/// documents folder, except the runs in [gone].
class _Pictures extends StoryPictureStore {
  final gone = <String>{};

  @override
  Future<String?> pathOf(String runId, int attempt) async =>
      gone.contains(runId) ? null : '/docs/mnemonic_pictures/$runId-$attempt.jpg';
}

WordPair _pair(int i, {String? source}) =>
    WordPair(word: 'word$i', translation: 'слово$i', rowId: 'r$i', sourceId: source);

WordCollection _collection(int count) => WordCollection.create()
  ..collectionId = 'c1'
  ..words = [for (var i = 0; i < count; i++) _pair(i)];

StoryRun _run(String runId, String groupId, {String outcome = 'done', bool picture = true}) => StoryRun()
  ..runId = runId
  ..collectionId = 'c1'
  ..groupId = groupId
  ..groupName = 'g'
  ..startedAt = _now
  ..outcome = outcome
  ..collected = outcome != 'running'
  ..steps = [
    StoryStep()
      ..role = 'story'
      ..outcome = 'done',
    if (outcome == 'done')
      StoryStep()
        ..role = 'picture'
        ..outcome = 'done'
        // Kept by an earlier install: iOS moves the app's folder on every
        // reinstall or update, so this absolute path is stale now.
        ..picturePath = picture ? '/old-install/Documents/mnemonic_pictures/$runId-1.jpg' : null,
  ];

/// "Learning now" in memory (learning-progress).
class _Learning extends LearningNowNotifier {
  _Learning(this.initial);
  final LearningNow initial;
  final marked = <String>[];

  @override
  Future<void> get loaded => Future.value();

  @override
  LearningNow build() => initial;

  @override
  Future<void> markStarted(String collectionId) async => marked.add(collectionId);
}

/// The size card's shares, in memory.
class _Shares implements LearnShareStore {
  _Shares([Map<String, int>? saved]) : saved = saved ?? {};
  final Map<String, int> saved;

  @override
  Future<int?> read(String collectionId) async => saved[collectionId];

  @override
  Future<void> write(String collectionId, int share) async => saved[collectionId] = share;
}

class _Flow {
  _Flow(this.container, this.store, this.runs, this.tracker, this.topics, this.picture, this.pictures);
  final ProviderContainer container;
  final _Pictures pictures;
  final _Store store;
  final _Runs runs;
  final _Tracker tracker;
  final _Topics topics;
  final _Picture picture;

  LearnFlow get notifier => container.read(learnFlowProvider('c1').notifier);
  LearnFlowState get state => container.read(learnFlowProvider('c1'));

  Future<void> settle() => pumpEventQueue();

  /// learn-warm-up-v2: the main question first (a level is set, so no
  /// intro and no grammar step).
  Future<void> answerMain() async {
    notifier.answerMain('Make friends');
    await settle();
  }

  Future<void> open({FlowMode mode = FlowMode.easy}) async {
    await answerMain();
    notifier.chooseTopic(LearnTopicsService.bundled.first);
    notifier.chooseMode(mode);
    await settle();
  }

  Future<void> rateAll(SelfRating r, int count) async {
    for (var i = 0; i < count; i++) {
      await notifier.rate(r);
    }
    await settle();
  }
}

Future<_Flow> _flow(WordCollection collection,
    {_Runs? runs,
    _Tracker? tracker,
    _Pictures? pictures,
    FakeEvents? events,
    bool exercises = false,
    _Shares? shares,
    Map<String, WordCollection> others = const {},
    LearningNow? learning}) async {
  final kept = pictures ?? _Pictures();
  final store = _Store(collection, others);
  final r = runs ?? _Runs();
  final t = tracker ?? _Tracker();
  final topics = _Topics();
  final picture = _Picture();
  final c = ProviderContainer(overrides: [
    exercises ? learnPracticeProvider.overrideWith(ExercisesPractice.new) : talkPracticeOverride,
    wordsProvider.overrideWith(_OtherCurrent.new),
    collectionStoreProvider.overrideWith((ref) async => store),
    storyRunStoreProvider.overrideWith((ref) async => r),
    storyRunTrackerProvider.overrideWith(() => t),
    storyPictureStoreProvider.overrideWithValue(kept),
    learnTopicsServiceProvider.overrideWithValue(topics),
    talkPictureServiceProvider.overrideWithValue(picture),
    learnFlowClockProvider.overrideWithValue(() => _now),
    learnerProfileStoreProvider
        .overrideWithValue(FakeProfileStore(const LearnerProfile(level: 'Elementary', round: ['goal']), [])),
    warmUpReactionServiceProvider.overrideWithValue(FakeReactions([])),
    learnEventsServiceProvider.overrideWithValue(events ?? FakeEvents()),
    learnShareStoreProvider.overrideWithValue(shares ?? _Shares()),
    learningNowProvider.overrideWith(() => _Learning(learning ?? (started: const <String>{}, off: const <String>{}))),
  ]);
  addTearDown(c.dispose);
  c.listen(learnFlowProvider('c1'), (_, __) {});
  c.listen(learnFlowDialogSetupProvider('c1'), (_, __) {});
  await pumpEventQueue();
  return _Flow(c, store, r, t, topics, picture, kept);
}

void main() {
  test('AC-01: fewer than 4 words refuses; no topics are asked', () async {
    final f = await _flow(_collection(3));
    expect(f.state.phase, FlowPhase.refused);
    expect(f.topics.asked, isEmpty);
    expect(flowTooFewWordsMessage, 'Add at least 4 words to learn');
  });

  test('exercises: no warm-up, cards or stories; a small collection opens at once with all its words, shuffled',
      () async {
    final events = FakeEvents();
    final f = await _flow(_collection(10), exercises: true, events: events);
    expect(f.state.phase, FlowPhase.dialog);
    expect(f.state.plan, isNull);
    final ids = f.state.dialogSetup!.words.map((w) => w.rowId).toList();
    expect(ids.toSet(), {for (var i = 0; i < 10; i++) 'r$i'});
    expect(f.state.words.map((w) => w.rowId), ids);
    expect(f.state.dialogSetup!.pictureLoading, isFalse);
    expect(f.topics.asked, isEmpty);
    expect(f.picture.prompts, isEmpty);
    expect(f.tracker.started, isEmpty, reason: 'no stories without the cards');
    expect(events.all, isEmpty);
  });

  test('learn-session: a bigger collection asks how many words first; the share is kept', () async {
    final shares = _Shares();
    final f = await _flow(_collection(16), exercises: true, shares: shares);
    expect(f.state.phase, FlowPhase.sessionSize);
    expect(f.state.poolSize, 16);
    expect(f.state.share, 60);
    expect(f.state.sessionWords, 9);
    f.notifier.setShare(97);
    expect(f.state.share, 95, reason: 'steps of 5');
    f.notifier.setShare(100);
    expect(f.state.sessionWords, 15);
    await f.notifier.startSession();
    await f.settle();
    expect(shares.saved, {'c1': 100});
    expect(f.state.phase, FlowPhase.dialog);
    expect(f.state.dialogSetup!.words.length, 15);
    expect(f.state.dialogSetup!.words.map((w) => w.rowId).toSet().length, 15);
  });

  test('learn-session: the stored share opens the size card', () async {
    final f = await _flow(_collection(40), exercises: true, shares: _Shares({'c1': 25}));
    expect(f.state.phase, FlowPhase.sessionSize);
    expect(f.state.share, 25);
    expect(f.state.sessionWords, 9);
  });

  test('learn-session: a recall rating moves the box once and counts in the results', () async {
    final f = await _flow(_collection(8), exercises: true);
    final row = f.state.dialogSetup!.words.first;
    await f.notifier.rateWord(row, SelfRating.easy, 'en');
    await f.notifier.rateWord(row, SelfRating.dontRemember, 'en');
    expect(f.state.ratings, {row.rowId: SelfRating.easy});
    expect(f.state.boxes[row.rowId]!.box, 1);
    expect(f.state.boxes[row.rowId]!.lastCheckSide, 'en');
    f.notifier.recordDialog(const {}, byExercises: true);
    expect(f.state.results!.ratingCounts[SelfRating.easy], 1);
    expect(f.state.results!.movedUp, [row.rowId]);
  });

  test('learning-progress: Learn puts the collection in "Learning now"', () async {
    final f = await _flow(_collection(8), exercises: true);
    expect((f.container.read(learningNowProvider.notifier) as _Learning).marked, ['c1']);
  });

  test('learning-progress: due words of other checked collections join the session, longest overdue first',
      () async {
    WordBox box(String id, int n, int daysAgo) => WordBox()
      ..rowId = id
      ..word = 'other$id'
      ..box = n
      ..dueAt = _now.subtract(Duration(days: daysAgo));
    final other = WordCollection.create()
      ..collectionId = 'c2'
      ..name = 'Travel phrases'
      ..words = [for (var i = 0; i < 7; i++) WordPair(word: 'otherx$i', translation: 'інше$i', rowId: 'x$i')]
      ..boxes = [
        box('x0', 3, 2),
        box('x1', 1, 1),
        box('x2', 2, 5),
        box('x3', 2, 0),
        box('x4', 4, 9),
        box('x5', 1, -3), // not due yet
        // x6: new, never rated: not a review word
      ];
    for (final b in other.boxes) {
      b.word = other.words.firstWhere((w) => w.rowId == b.rowId).word.toLowerCase();
    }
    final paused = WordCollection.create()
      ..collectionId = 'c3'
      ..name = 'Paused'
      ..words = [WordPair(word: 'paused', translation: 'п', rowId: 'p0')]
      ..boxes = [box('p0', 1, 2)..word = 'paused'];
    final f = await _flow(
      _collection(16),
      exercises: true,
      others: {'c2': other, 'c3': paused},
      learning: (started: {'c1', 'c2', 'c3'}, off: {'c3'}),
    );
    await f.notifier.startSession();
    await f.settle();
    final words = f.state.dialogSetup!.words;
    expect(words.length, 9 + 4, reason: 'a middle collection gets 4 review words');
    expect(f.state.reviewFrom.keys.toSet(), {'x4', 'x2', 'x0', 'x1'},
        reason: 'the longest overdue first (fsrs-statuses); paused and not-due words stay out');
    expect(f.state.reviewFrom['x1'], (collectionId: 'c2', name: 'Travel phrases'));
    final review = words.firstWhere((w) => w.rowId == 'x1');
    await f.notifier.rateWord(review, SelfRating.easy, 'uk');
    expect(f.store.updated.last, 'c2', reason: 'a review word moves the box in its own collection');
    expect(other.boxes.firstWhere((b) => b.rowId == 'x1').lastRating, 'easy');
    expect(f.store.collection.boxes, isEmpty);
  });

  test('review-new-words: nothing due in the checked collections, so their new words fill the places; '
      'unchecked and paused collections give nothing', () async {
    WordCollection other(String id, int n) => WordCollection.create()
      ..collectionId = id
      ..name = id
      ..words = [for (var i = 0; i < n; i++) WordPair(word: '$id$i', translation: 'п$i', rowId: '$id-$i')];
    final f = await _flow(
      _collection(16),
      exercises: true,
      others: {'c2': other('c2', 3), 'c3': other('c3', 3), 'c4': other('c4', 3), 'c5': other('c5', 3)},
      // c4 paused (unchecked), c5 never started.
      learning: (started: {'c1', 'c2', 'c3', 'c4'}, off: {'c4'}),
    );
    await f.notifier.startSession();
    await f.settle();
    expect(f.state.dialogSetup!.words.length, 9 + 4);
    expect(f.state.reviewFrom.keys.toList()..sort(), ['c2-0', 'c2-1', 'c3-0', 'c3-1'],
        reason: 'list order, one collection after the other');
    expect(f.state.boxes['c2-0'], isNull, reason: 'a new word has no box yet');
    final word = f.state.dialogSetup!.words.firstWhere((w) => w.rowId == 'c3-0');
    await f.notifier.rateWord(word, SelfRating.medium, 'uk');
    expect(f.store.updated.last, 'c3', reason: 'its rating is written in its own collection');
  });

  test("review-new-words: the own new words take the day's limit first; the others only what is left", () async {
    final other = WordCollection.create()
      ..collectionId = 'c2'
      ..name = 'Other'
      ..words = [for (var i = 0; i < 5; i++) WordPair(word: 'o$i', translation: 'п$i', rowId: 'o$i')];
    final f = await _flow(_collection(16),
        exercises: true, others: {'c2': other}, learning: (started: {'c1', 'c2'}, off: const <String>{}));
    f.store.newToday = 4; // 15 - 4 = 11 left; the session's 9 own new words leave 2
    await f.notifier.startSession();
    await f.settle();
    expect(f.state.reviewFrom.keys.toList()..sort(), ['o0', 'o1']);
    expect(f.state.dialogSetup!.words.length, 9 + 2);
  });

  test('build: warm-up with the card words and their groups; the topics after the main answer', () async {
    final f = await _flow(_collection(16));
    expect(f.state.phase, FlowPhase.warmUp);
    expect(f.state.words.map((w) => w.rowId), [for (var i = 0; i < 16; i++) 'r$i']);
    expect(f.state.groups.map((g) => g.length), [12, 4]);
    expect(f.topics.asked, isEmpty);
    await f.answerMain();
    expect(f.topics.asked.single, [for (var i = 0; i < 16; i++) 'word$i']);
    expect(f.state.topics, LearnTopicsService.bundled);
    expect(f.tracker.started, isEmpty, reason: 'stories start with the cards');
  });

  test('every word of the collection is a card, rated before or not (owner, 2026-11-01: 28 words, not 6)', () async {
    final collection = _collection(28)
      ..boxes = [
        for (var i = 0; i < 22; i++)
          WordBox()
            ..rowId = 'r$i'
            ..word = 'word$i'
            ..box = 3
            ..dueAt = DateTime(2026, 11, 20),
      ];
    final f = await _flow(collection);
    expect(f.state.words.map((w) => w.rowId), [for (var i = 0; i < 28; i++) 'r$i']);
    expect(f.state.groups.map((g) => g.length), [12, 12, 4]);
    await f.open();
    expect(f.state.card!.rowId, 'r0');
  });

  test('AC-04: own topic is taken as it is, up to 80 characters, never blank', () async {
    final f = await _flow(_collection(5));
    await f.answerMain();
    expect(f.notifier.ownTopic('   '), isFalse);
    expect(f.notifier.ownTopic('x' * 81), isFalse);
    expect(f.state.topic, isNull);
    expect(f.notifier.ownTopic(' My cat ${'y' * 70}'), isTrue);
    expect(f.state.topic!.isOwn, isTrue);
    expect(f.state.topic!.text, ' My cat ${'y' * 70}');
    expect(f.state.phase, FlowPhase.warmUp, reason: 'the mode is still missing');
    f.notifier.chooseMode(FlowMode.hard);
    await f.settle();
    expect(f.state.phase, FlowPhase.cards);
    expect(f.state.mode, FlowMode.hard);
    expect(f.picture.prompts.single, contains('My cat'));
  });

  test('AC-09: entering the cards starts one run per story group, follows them, draws the picture', () async {
    final f = await _flow(_collection(16));
    await f.open();
    expect(f.state.phase, FlowPhase.cards);
    expect(f.state.slot, isA<CardSlot>());
    expect(f.state.card!.rowId, 'r0');
    expect(f.tracker.started.map((g) => g.rowIds.length), [12, 4]);
    expect(f.tracker.extras.first, storyExtras(f.state.groups.first),
        reason: 'AC-12: the run gets the group rows\' hints');
    expect(f.tracker.extras.first!.length, 12);
    expect(f.tracker.started.first.id, flowGroupId(f.state.groups.first));
    expect(f.tracker.replacing, [true, true]);
    expect(f.tracker.follows, 1);
    expect(f.state.stories.map((s) => s.status), [FlowStoryStatus.writing, FlowStoryStatus.writing]);
    expect(f.state.stories.map((s) => s.runId), ['run-1', 'run-2']);
    expect(f.picture.prompts.single, contains('Daily routine'));
  });

  test('AC-09 / Q9: a finished story with the same row ids is reused, no run starts', () async {
    final collection = _collection(16)
      ..groups = [
        WordGroup()
          ..id = 'page-group'
          ..rowIds = ['r15', 'r14', 'r13', 'r12'],
      ];
    final runs = _Runs();
    final rows = collection.words;
    runs.runs.addAll([
      _run('old-flow', flowGroupId(rows.take(12).toList())),
      _run('page-story', 'page-group'),
      // Same words but another set of rows: not reused.
      _run('other', flowGroupId(rows.take(11).toList())),
    ]);
    final f = await _flow(collection, runs: runs);
    await f.open();
    expect(f.tracker.started, isEmpty);
    expect(f.state.stories.map((s) => (s.runId, s.reused, s.status, s.picturePath)), [
      ('old-flow', true, FlowStoryStatus.ready, '/docs/mnemonic_pictures/old-flow-1.jpg'),
      ('page-story', true, FlowStoryStatus.ready, '/docs/mnemonic_pictures/page-story-1.jpg'),
    ]);
  });

  test('the story picture is found where the store keeps it now, not at the path an earlier install saved',
      () async {
    // The black story page: a reused story kept its old absolute path, which
    // iOS invalidates on every reinstall or update, so Image.file drew nothing.
    final collection = _collection(16);
    final runs = _Runs();
    final rows = collection.words;
    runs.runs.addAll([
      _run('old-flow', flowGroupId(rows.take(12).toList())),
      _run('gone', flowGroupId(rows.skip(12).toList())),
    ]);
    final pictures = _Pictures()..gone.add('gone');
    final f = await _flow(collection, runs: runs, pictures: pictures);
    await f.open();
    expect(f.state.stories[0].picturePath, '/docs/mnemonic_pictures/old-flow-1.jpg');
    expect(f.state.stories[0].reused, isTrue);
    // Its picture is no longer on the phone: not reused, a new run starts.
    expect(f.tracker.started.map((g) => g.id), [flowGroupId(rows.skip(12).toList())]);
    expect(f.state.stories[1].reused, isFalse);
    expect(f.state.stories[1].status, FlowStoryStatus.writing);

    f.runs.emit(_run('run-1', f.state.stories[1].groupId));
    await f.settle();
    expect(f.state.stories[1].status, FlowStoryStatus.ready);
    expect(f.state.stories[1].picturePath, '/docs/mnemonic_pictures/run-1-1.jpg');
  });

  test('a run of these rows still going is followed, not started again; a refused start fails', () async {
    final collection = _collection(16);
    final runs = _Runs()..runs.add(_run('going', flowGroupId(collection.words.take(12).toList()), outcome: 'running'));
    final tracker = _Tracker()..refuse = true;
    final f = await _flow(collection, runs: runs, tracker: tracker);
    await f.open();
    expect(tracker.started.length, 1, reason: 'only the second group');
    expect(f.state.stories[0].runId, 'going');
    expect(f.state.stories[0].status, FlowStoryStatus.writing);
    expect(f.state.stories[1].status, FlowStoryStatus.failed);
  });

  test('AC-08 / ADR-0004: each rating writes its box and side at once, one update per card', () async {
    final collection = _collection(4)
      ..boxes = [
        WordBox()
          ..rowId = 'r1'
          ..word = 'word1'
          ..box = 3
          ..dueAt = DateTime(2026, 10, 29)
          ..lastCheckSide = 'uk',
      ];
    final f = await _flow(collection);
    await f.open();
    final first = f.state.card!;
    expect(f.state.sideOf(first), 'uk');
    await f.notifier.rate(SelfRating.easy);
    expect(f.store.updates, 1);
    final b0 = collection.boxes.firstWhere((b) => b.rowId == 'r0');
    expect((b0.lastCheckSide, b0.lastRating, b0.reps), ('uk', 'easy', 1));
    expect(b0.dueAt.isAfter(_now), isTrue, reason: 'FSRS schedules it ahead');

    final second = f.state.card!;
    expect(second.rowId, 'r1');
    expect(f.state.sideOf(second), 'en');
    await f.notifier.rate(SelfRating.hard);
    expect(f.store.updates, 2);
    final b1 = collection.boxes.firstWhere((b) => b.rowId == 'r1');
    expect((b1.lastCheckSide, b1.lastRating), ('en', 'hard'));
    expect(b1.historyRatings, [3, 2], reason: 'the old box moved to FSRS, then Hard');
    expect(collection.boxes.where((b) => b.rowId == 'r1').length, 1);
    expect(f.state.ratings, {'r0': SelfRating.easy, 'r1': SelfRating.hard});
  });

  test('AC-10 / AC-13: wait page opens the story when ready, then the dialog setup is handed over', () async {
    final f = await _flow(_collection(5));
    await f.open();
    await f.notifier.rate(SelfRating.dontRemember);
    await f.rateAll(SelfRating.medium, 3);
    await f.notifier.rate(SelfRating.hard);
    await f.settle();
    expect(f.state.slot, isA<WaitSlot>());
    expect(f.container.read(learnFlowDialogSetupProvider('c1')), isNull);

    f.runs.emit(_run('run-1', f.state.stories.single.groupId));
    await f.settle();
    expect(f.state.slot, isA<StorySlot>());
    expect(f.state.shownStories, [0]);

    f.notifier.storyDone();
    expect(f.state.phase, FlowPhase.dialog);
    final setup = f.container.read(learnFlowDialogSetupProvider('c1'))!;
    expect(setup.maxReplies, 6);
    expect(setup.mode, FlowMode.easy);
    expect(setup.topic.id, 'daily-routine');
    // min(6, ceil(5/2)) = 3, at least 4; I don't remember, then Hard, then list order.
    expect(setup.words.map((w) => w.rowId), ['r0', 'r4', 'r1', 'r2']);
    expect(setup.pictureLoading, isTrue);

    f.picture.bytes.complete(Uint8List.fromList([1, 2]));
    await f.settle();
    final drawn = f.container.read(learnFlowDialogSetupProvider('c1'))!;
    expect(drawn.pictureLoading, isFalse);
    expect(drawn.picture, [1, 2]);
  });

  test('AC-10: a skipped story still not ready is saved to Story runs', () async {
    final f = await _flow(_collection(4));
    await f.open(mode: FlowMode.hard);
    await f.rateAll(SelfRating.easy, 4);
    expect(f.state.slot, isA<WaitSlot>());
    f.notifier.skipStory(0);
    expect(f.state.phase, FlowPhase.dialog);
    expect(f.state.savedStories, [0]);
    expect(f.state.dialogSetup!.maxReplies, 12);

    f.notifier.recordDialog({'r0': DialogWordResult.used, 'r1': DialogWordResult.afterHint, 'r2': DialogWordResult.missed});
    final r = f.state.results!;
    expect(f.state.phase, FlowPhase.results);
    expect(r.storiesSaved.single.index, 0);
    expect(r.storiesShown, isEmpty);
    expect(r.talk, {
      DialogWordResult.used: 1,
      DialogWordResult.afterHint: 1,
      DialogWordResult.missed: 1,
      DialogWordResult.unused: 1,
    });
  });

  test('AC-14 / AC-15: dialog results move no box; results count ratings, moves and due tomorrow', () async {
    final collection = _collection(5)
      ..boxes = [
        WordBox()
          ..rowId = 'r1'
          ..word = 'word1'
          ..box = 3
          ..dueAt = DateTime(2026, 10, 29),
        WordBox()
          ..rowId = 'r2'
          ..word = 'word2'
          ..box = 2
          ..dueAt = DateTime(2026, 10, 29),
      ];
    final runs = _Runs()..runs.add(_run('kept', flowGroupId(collection.words)));
    final f = await _flow(collection, runs: runs);
    await f.open();
    // Statuses (fsrs-statuses): an old box starts as Learned.
    await f.notifier.rate(SelfRating.easy); // r0 New → Learned (up)
    await f.notifier.rate(SelfRating.dontRemember); // r1 Learned → Not learned (down), relearning: due tomorrow
    await f.notifier.rate(SelfRating.medium); // r2 stays Learned, due in days
    await f.notifier.rate(SelfRating.easy); // r3 New → Learned (up)
    await f.notifier.rate(SelfRating.easy); // r4 New → Learned (up)
    await f.settle();
    expect(f.state.slot, isA<StorySlot>());
    f.notifier.storyDone();
    final writes = f.store.updates;
    f.notifier.recordDialog({'r1': DialogWordResult.missed});
    await f.settle();
    expect(f.store.updates, writes);

    final r = f.state.results!;
    expect(r.ratingCounts, {
      SelfRating.dontRemember: 1,
      SelfRating.hard: 0,
      SelfRating.medium: 1,
      SelfRating.easy: 3,
    });
    expect(r.movedUp, ['r0', 'r3', 'r4']);
    expect(r.movedDown, ['r1']);
    expect(r.dueTomorrow, 1, reason: 'only r1, back in its relearning step');
    expect(r.storiesShown.single.reused, isTrue);
    expect(r.talkLimit, isFalse);
  });

  test('a card swiped past unrated is skipped: no rating, no box move, no write, left out of the counts (owner, 2026-11-01)',
      () async {
    final collection = _collection(5)
      ..boxes = [
        WordBox()
          ..rowId = 'r1'
          ..word = 'word1'
          ..box = 3
          ..dueAt = DateTime(2026, 10, 29),
      ];
    final runs = _Runs()..runs.add(_run('kept', flowGroupId(collection.words)));
    final f = await _flow(collection, runs: runs);
    await f.open();
    await f.notifier.rate(SelfRating.easy); // r0 new → 1 (up)
    expect(f.state.card!.rowId, 'r1');
    await f.notifier.skipCard(); // r1 left as it was
    expect(f.store.updates, 1);
    expect(f.state.cardsDone, 2);
    expect(f.state.card!.rowId, 'r2');
    expect(f.state.ratings.containsKey('r1'), isFalse);
    final b1 = collection.boxes.firstWhere((b) => b.rowId == 'r1');
    expect((b1.box, b1.dueAt), (3, DateTime(2026, 10, 29)));
    expect(f.state.boxes['r1']!.box, 3);
    await f.notifier.rate(SelfRating.dontRemember); // r2 new → 1
    await f.notifier.skipCard(); // r3
    await f.notifier.skipCard(); // r4: the last card, then the story
    await f.settle();
    expect(f.store.updates, 2);
    expect(f.state.slot, isA<StorySlot>());
    // Not on a card: skipping does nothing.
    await f.notifier.skipCard();
    expect(f.state.cardsDone, 5);
    f.notifier.storyDone();
    f.notifier.recordDialog(const {});
    await f.settle();

    final r = f.state.results!;
    expect(r.ratingCounts, {
      SelfRating.dontRemember: 1,
      SelfRating.hard: 0,
      SelfRating.medium: 0,
      SelfRating.easy: 1,
    });
    // r2 was new and "I don't remember" keeps it New (fsrs-statuses); the
    // skipped r1, r3, r4 do not move.
    expect(r.movedUp, ['r0']);
    expect(r.movedDown, isEmpty);
  });

  test('AC-13: a refused dialog goes to the results with the daily limit', () async {
    final f = await _flow(_collection(4), runs: _Runs()..runs.add(_run('kept', flowGroupId(_collection(4).words))));
    await f.open();
    await f.rateAll(SelfRating.medium, 4);
    f.notifier.storyDone();
    f.notifier.dialogRefused();
    expect(f.state.phase, FlowPhase.results);
    expect(f.state.results!.talkLimit, isTrue);
    expect(f.state.talkLimit, isTrue);
  });

  test('AC-16: leave keeps saved ratings, lets the runs go on and takes no more calls', () async {
    final f = await _flow(_collection(8));
    await f.open();
    await f.notifier.rate(SelfRating.easy);
    expect(f.store.updates, 1);
    f.notifier.leave();
    expect(f.tracker.released, 1);
    final before = f.state;
    await f.notifier.rate(SelfRating.easy);
    f.notifier.storyDone();
    await f.settle();
    expect(f.store.updates, 1);
    expect(f.state, same(before));
    expect(f.store.collection.boxes.single.rowId, 'r0');
  });
}
