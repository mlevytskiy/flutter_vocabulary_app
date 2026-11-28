import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/models/story_run.dart';
import '../../../core/models/word_box.dart';
import '../../../core/models/word_collection.dart';
import '../../../core/models/word_pair.dart';
import '../../../core/providers.dart';
import '../../../core/services/learn_events_service.dart';
import '../../../core/services/learn_topics_service.dart';
import '../../../core/services/learner_profile_store.dart';
import '../../../core/story/story_run_tracker.dart';
import '../../../core/story/word_grouping.dart' show wordsToLearn;
import '../../words/words_notifier.dart';
import '../gap_read/gap_read_prep.dart';
import '../session/leitner.dart';
import '../session/self_check.dart';
import '../srs/srs_config.dart';
import '../srs/srs_review.dart';
import '../srs/srs_status.dart' show learningDayStart;
import 'flow_stories.dart';
import 'flow_words.dart';
import 'grammar_rules.dart';
import 'review_words.dart';
import 'session_size.dart';
import 'story_slots.dart';
import 'warm_up_plan.dart';

part 'learn_flow_notifier.g.dart';

/// The flow's clock; tests pin it.
final learnFlowClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// The flow's dice (the round, the grammar rules); tests pin it.
final learnFlowRandomProvider = Provider<Random>((ref) => Random());

/// A collection needs this many words to learn before Learn opens (AC-01).
const int minFlowWords = 4;

/// The longest own topic (AC-04).
const int maxOwnTopicLength = 80;

/// The snackbar of a collection with too few words (AC-01).
const String flowTooFewWordsMessage = 'Add at least 4 words to learn';

/// Where the Learn flow stands (learn-welcome ADR-0001).
enum FlowPhase {
  /// Reading the collection.
  loading,

  /// Fewer than [minFlowWords] words: the screen shows
  /// [flowTooFewWordsMessage] and opens nothing (AC-01).
  refused,

  /// The two warm-up questions (AC-02).
  warmUp,

  /// The exercises' size card: how many words this session takes
  /// ([LearnFlowState.share] of [LearnFlowState.poolSize]); never for a small
  /// collection (learn-session, owner 2026-11-26).
  sessionSize,

  /// Cards, story pages and wait pages ([LearnFlowState.slot]).
  cards,

  /// The main dialog ([LearnFlowState.dialogSetup]) (AC-13).
  dialog,

  /// The summary ([LearnFlowState.results]) (AC-15).
  results,
}

/// The answer to "What would you like to talk about?" (AC-02, AC-04): one of
/// the offered topics ([id] set) or the learner's own text ([id] null), used
/// as it is.
@immutable
class FlowTopic {
  const FlowTopic({this.id, required this.text, this.description = ''});

  final String? id;

  /// The topic's title, or the own text.
  final String text;
  final String description;

  bool get isOwn => id == null;

  @override
  bool operator ==(Object other) =>
      other is FlowTopic && other.id == id && other.text == text && other.description == description;

  @override
  int get hashCode => Object.hash(id, text, description);
}

/// How a practice word ended the main dialog (AC-14).
enum DialogWordResult { used, afterHint, missed, unused }

/// What the Talk screen runs as the main dialog (AC-13), read through
/// [learnFlowDialogSetupProvider].
@immutable
class LearnDialogSetup {
  const LearnDialogSetup({
    required this.collectionId,
    required this.topic,
    required this.mode,
    required this.maxReplies,
    required this.words,
    this.picture,
    this.pictureLoading = false,
    this.grammarRule,
  });

  final String collectionId;
  final FlowTopic topic;
  final FlowMode mode;

  /// Learner replies that end the dialog: Easy 6, Hard 12.
  final int maxReplies;

  /// The practice words ([dialogWords]).
  final List<WordPair> words;

  /// The mission picture drawn during the cards (proxy Q15); null when it
  /// failed or is still being drawn ([pictureLoading]).
  final Uint8List? picture;
  final bool pictureLoading;

  /// The grammar focus chosen in the warm-up, a name from the app's fixed
  /// list, for this main dialog only; null without one (learn-warm-up-v2
  /// AC-07, AC-09).
  final String? grammarRule;

  LearnDialogSetup withPicture(Uint8List? picture, bool loading) => LearnDialogSetup(
        collectionId: collectionId,
        topic: topic,
        mode: mode,
        maxReplies: maxReplies,
        words: words,
        picture: picture,
        pictureLoading: loading,
        grammarRule: grammarRule,
      );
}

/// The summary of a flow (AC-15).
@immutable
class LearnFlowResults {
  const LearnFlowResults({
    required this.ratingCounts,
    required this.movedUp,
    required this.movedDown,
    required this.storiesShown,
    required this.storiesSaved,
    required this.talk,
    required this.talkLimit,
    required this.dueTomorrow,
    this.grammarRule,
    this.grammarRight = 0,
    this.grammarWrong = 0,
    this.byExercises = false,
  });

  /// The practice after the cards was the gap-read exercises, not Talk
  /// (gap-read, owner 2026-11-25): [talk] holds their right (used) and
  /// missed words.
  final bool byExercises;

  /// Cards per rating (every rating present, 0 when unused).
  final Map<SelfRating, int> ratingCounts;

  /// Row ids whose box went up / down (a new word rated to box 1 counts up).
  final List<String> movedUp;
  final List<String> movedDown;

  /// Stories shown in the flow (reused ones have [FlowStory.reused]), for
  /// the thumbnails.
  final List<FlowStory> storiesShown;

  /// Stories still not ready before the dialog: only in Story runs
  /// ("Story saved to Story runs").
  final List<FlowStory> storiesSaved;

  /// Practice words per dialog result (every result present).
  final Map<DialogWordResult, int> talk;

  /// The dialog was skipped: "Daily talk limit reached".
  final bool talkLimit;

  /// Words to learn whose box is due by tomorrow ("N words due tomorrow").
  final int dueTomorrow;

  /// The main dialog's grammar focus and its learner lines judged right /
  /// wrong (learn-warm-up-v2 AC-10; unsure never counted). The results show
  /// "[grammarRule]: used right + wrong times, right right" only when
  /// something was judged. Never changes a box or a word's dialog result.
  final String? grammarRule;
  final int grammarRight;
  final int grammarWrong;
}

/// What the flow screen shows (ADR-0001).
@immutable
class LearnFlowState {
  const LearnFlowState({
    this.phase = FlowPhase.loading,
    this.words = const [],
    this.groups = const [],
    this.topics,
    this.topic,
    this.mode,
    this.cardsDone = 0,
    this.slot = const CardSlot(),
    this.boxes = const {},
    this.ratings = const {},
    this.stories = const [],
    this.shownStories = const [],
    this.savedStories = const [],
    this.dialogSetup,
    this.dialogResults = const {},
    this.talkLimit = false,
    this.results,
    this.plan,
    this.stepIndex = 0,
    this.reacting = false,
    this.answers = const {},
    this.reactions = const {},
    this.grammarRules = const [],
    this.grammarRule,
    this.mood,
    this.poolSize = 0,
    this.share = 100,
    this.reviewFrom = const {},
  });

  final FlowPhase phase;

  /// The words to learn of the collection, for the size card.
  final int poolSize;

  /// The size card's share of [poolSize], in percent.
  final int share;

  /// The session's review words from other collections in learning
  /// (learning-progress spec §4, owner 2026-11-26), by row id: the
  /// collection each belongs to and its name. Their ratings write their own
  /// collection's box.
  final Map<String, ({String collectionId, String name})> reviewFrom;

  /// The words this session takes at [share].
  int get sessionWords => sessionWordCount(poolSize, share);

  /// The card words (AC-05), in card order.
  final List<WordPair> words;

  /// [words] split into groups (AC-06).
  final List<List<WordPair>> groups;

  /// The three offered topics; null while they load (at most 4 s, AC-03).
  final List<LearnTopic>? topics;
  final FlowTopic? topic;
  final FlowMode? mode;

  /// Cards rated or skipped so far ([LearnFlow.skipCard]); the current card
  /// is `words[cardsDone]`. [ratings] holds only the rated ones.
  final int cardsDone;

  /// The page shown while [phase] is [FlowPhase.cards].
  final NextSlot slot;

  /// Each card word's box as it stands now (null: new), by row id.
  final Map<String, WordBox?> boxes;

  /// The rating each rated card got, by row id.
  final Map<String, SelfRating> ratings;

  /// The story groups' stories (at most 3).
  final List<FlowStory> stories;

  /// Indexes into [stories] of the stories shown, in order.
  final List<int> shownStories;

  /// Indexes of the stories left to Story runs.
  final List<int> savedStories;

  /// Set when [phase] reaches [FlowPhase.dialog].
  final LearnDialogSetup? dialogSetup;
  final Map<String, DialogWordResult> dialogResults;
  final bool talkLimit;

  /// Set when [phase] reaches [FlowPhase.results].
  final LearnFlowResults? results;

  /// The warm-up's steps (learn-warm-up-v2 ADR-0002); null while loading.
  final WarmUpPlan? plan;

  /// The step shown now: `plan.steps[stepIndex]`.
  final int stepIndex;

  /// The last answer waits for its reaction; the next step shows after it
  /// (AC-05).
  final bool reacting;

  /// The answers given in this warm-up, as shown (a tap or the own words).
  final Map<WarmUpStep, String> answers;

  /// The AI line (or the fixed line) after each answered intro, main and
  /// grammar step (AC-05).
  final Map<WarmUpStep, String> reactions;

  /// The 4 rules the grammar step offers; empty without a grammar step
  /// (AC-07).
  final List<String> grammarRules;

  /// The chosen grammar rule; null for none or "No, just talk".
  final String? grammarRule;

  /// The mood tap of this warm-up, used only for its topics (AC-06).
  final String? mood;

  /// The warm-up step shown now; null before the plan or after the warm-up.
  WarmUpStep? get warmUpStep =>
      phase == FlowPhase.warmUp && plan != null && stepIndex < plan!.steps.length ? plan!.steps[stepIndex] : null;

  /// The main question of this warm-up.
  MainQuestion? get mainQuestion => plan?.main;

  /// The card shown while [slot] is a [CardSlot]; null otherwise.
  WordPair? get card =>
      phase == FlowPhase.cards && slot is CardSlot && cardsDone < words.length ? words[cardsDone] : null;

  /// The side [row]'s card shows first: 'uk' or 'en' (AC-07).
  String sideOf(WordPair row) => nextSide(boxes[row.rowId]);

  LearnFlowState copyWith({
    FlowPhase? phase,
    List<WordPair>? words,
    List<List<WordPair>>? groups,
    List<LearnTopic>? topics,
    FlowTopic? topic,
    FlowMode? mode,
    int? cardsDone,
    NextSlot? slot,
    Map<String, WordBox?>? boxes,
    Map<String, SelfRating>? ratings,
    List<FlowStory>? stories,
    List<int>? shownStories,
    List<int>? savedStories,
    LearnDialogSetup? dialogSetup,
    Map<String, DialogWordResult>? dialogResults,
    bool? talkLimit,
    LearnFlowResults? results,
    WarmUpPlan? plan,
    int? stepIndex,
    bool? reacting,
    Map<WarmUpStep, String>? answers,
    Map<WarmUpStep, String>? reactions,
    List<String>? grammarRules,
    String? grammarRule,
    String? mood,
    int? poolSize,
    int? share,
    Map<String, ({String collectionId, String name})>? reviewFrom,
  }) =>
      LearnFlowState(
        phase: phase ?? this.phase,
        words: words ?? this.words,
        groups: groups ?? this.groups,
        topics: topics ?? this.topics,
        topic: topic ?? this.topic,
        mode: mode ?? this.mode,
        cardsDone: cardsDone ?? this.cardsDone,
        slot: slot ?? this.slot,
        boxes: boxes ?? this.boxes,
        ratings: ratings ?? this.ratings,
        stories: stories ?? this.stories,
        shownStories: shownStories ?? this.shownStories,
        savedStories: savedStories ?? this.savedStories,
        dialogSetup: dialogSetup ?? this.dialogSetup,
        dialogResults: dialogResults ?? this.dialogResults,
        talkLimit: talkLimit ?? this.talkLimit,
        results: results ?? this.results,
        plan: plan ?? this.plan,
        stepIndex: stepIndex ?? this.stepIndex,
        reacting: reacting ?? this.reacting,
        answers: answers ?? this.answers,
        reactions: reactions ?? this.reactions,
        grammarRules: grammarRules ?? this.grammarRules,
        grammarRule: grammarRule ?? this.grammarRule,
        mood: mood ?? this.mood,
        poolSize: poolSize ?? this.poolSize,
        share: share ?? this.share,
        reviewFrom: reviewFrom ?? this.reviewFrom,
      );
}

/// The Learn flow of one collection (learn-welcome ADR-0001; AC-01, AC-08,
/// AC-09, AC-13, AC-16): warm-up → cards with story slots → main dialog →
/// results.
///
/// Built, it reads the collection, picks the card words and asks for the
/// topics. The warm-up answers ([chooseTopic] or [ownTopic], then
/// [chooseMode]) open the cards; then each of the first 3 groups reuses a
/// finished saved story with the same row ids or starts a run in the
/// background, and the mission picture is drawn. Each [rate] writes that
/// word's box at once (ADR-0004). [leave] drops everything not yet saved;
/// started runs go on into Story runs.
@riverpod
class LearnFlow extends _$LearnFlow {
  bool _disposed = false;
  bool _left = false;
  bool _cardsOpened = false;
  bool _pictureDone = false;
  Uint8List? _picture;
  StorySlots? _slots;
  StoryFollow? _follow;
  final _watches = <StreamSubscription<void>>[];
  final Map<String, int> _beforeStatus = {};
  Future<void> _writes = Future.value();
  LearnerProfile _profile = const LearnerProfile();
  LearnerProfileStore? _store;
  Future<void> _profileWrites = Future.value();
  PendingTopics? _pendingTopics;

  @override
  LearnFlowState build(String collectionId) {
    ref.onDispose(() {
      _disposed = true;
      _stopFollowing();
    });
    unawaited(_load());
    return const LearnFlowState();
  }

  /// The box writes queued so far, for tests.
  @visibleForTesting
  Future<void> get saved => _writes;

  bool get _gone => _disposed || _left;

  void _set(LearnFlowState next) {
    if (!_gone) state = next;
  }

  Future<void> _load() async {
    final collection = await _collection();
    if (_gone) return;
    if (collection == null || wordsToLearn(collection).length < minFlowWords) {
      return _set(state.copyWith(phase: FlowPhase.refused));
    }
    // Pressing Learn puts the collection in "Learning now" (learning-progress).
    unawaited(ref.read(learningNowProvider.notifier).markStarted(collectionId));
    final now = ref.read(learnFlowClockProvider)();
    final words = cardWords([
      for (final w in wordsToLearn(collection))
        if (!isMastered(boxOf(collection.boxes, w))) w
    ]);
    final boxes = {for (final w in words) w.rowId: boxOf(collection.boxes, w)?.copy()};
    // The exercises need no warm-up, cards or stories: they open at once
    // (owner 2026-11-25). Talk with AI keeps all of them.
    final practice = ref.read(learnPracticeProvider.notifier);
    await practice.loaded;
    if (_gone) return;
    if (ref.read(learnPracticeProvider) == LearnPractice.exercises) {
      _cardsOpened = true;
      _pictureDone = true;
      _set(state.copyWith(
        words: words,
        groups: splitGroups(words),
        boxes: boxes,
        topic: const FlowTopic(text: ''),
        mode: FlowMode.hard,
        poolSize: words.length,
      ));
      // The AI side of the gap-read words starts now, in the background, so
      // the exercises seldom wait for it (gap-read word forms, owner
      // 2026-11-28).
      _prefetchGapRead(collection, words, now);
      // A small collection is learned in full; a bigger one asks how much
      // first (learn-session, owner 2026-11-26).
      final size = collectionSize(words.length);
      if (size == CollectionSize.small) return _startExercises(collection);
      final stored = await ref.read(learnShareStoreProvider).read(collectionId);
      if (_gone) return;
      return _set(state.copyWith(
        phase: FlowPhase.sessionSize,
        share: _snapShare(stored ?? size.defaultShare),
      ));
    }
    final store = ref.read(learnerProfileStoreProvider);
    _store = store;
    final profile = _profile = await store.read();
    if (_gone) return;
    final random = ref.read(learnFlowRandomProvider);
    final plan = planWarmUp(
      profile: profile,
      talkLimitReached: ref.read(talkLimitDayProvider) == DateTime(now.year, now.month, now.day),
      random: random,
    );
    unawaited(_saveProfile((s) => s.setRound(plan.round)));
    _set(state.copyWith(
      phase: FlowPhase.warmUp,
      words: words,
      groups: splitGroups(words),
      boxes: boxes,
      plan: plan,
      grammarRules: plan.steps.contains(WarmUpStep.grammar) ? pickGrammarRules(profile.level!, random) : null,
    ));
  }

  // --- warm-up (learn-warm-up-v2 ADR-0002) --------------------------------

  /// The intro answered with one of [learnerLevels] (AC-01): saved, then
  /// sent for its reaction.
  void answerLevel(String level) {
    if (state.warmUpStep != WarmUpStep.intro || state.reacting || !learnerLevels.contains(level)) return;
    _answered(WarmUpStep.intro, level);
    unawaited(_reactAfter(_saveProfile((s) => s.setLevel(level)), WarmUpStep.intro, 'intro', level));
  }

  /// The main question answered with a tap of its list, or with the
  /// learner's own words ([own], goal and daily only) (AC-03, AC-04): false
  /// (nothing kept) for a tap off the list or own words that are blank or
  /// longer than 80 characters once trimmed. The goal or daily answer is
  /// saved and the question leaves the round; the mood is kept for this
  /// warm-up's topics only (AC-06). Then the topic pick starts (AC-13) and
  /// the answer goes for its reaction (AC-05).
  bool answerMain(String answer, {bool own = false}) {
    if (state.warmUpStep != WarmUpStep.main || state.reacting) return false;
    final main = state.plan!.main;
    final trimmed = answer.trim();
    final valid = own
        ? main != MainQuestion.mood && trimmed.isNotEmpty && trimmed.length <= learnerTextMax
        : switch (main) {
            MainQuestion.mood => moodChoices.containsKey(answer),
            MainQuestion.goal => goalChoices.contains(answer),
            MainQuestion.daily => dailyChoices.contains(answer),
          };
    if (!valid) return false;
    if (main == MainQuestion.mood) _set(state.copyWith(mood: answer));
    _answered(WarmUpStep.main, answer);
    unawaited(_mainAnswered(main, answer, own));
    return true;
  }

  Future<void> _mainAnswered(MainQuestion main, String answer, bool own) async {
    await _saveProfile((s) async {
      switch (main) {
        case MainQuestion.mood:
          break;
        case MainQuestion.goal:
          await (own ? s.saveGoalAnswer(answer) : s.setGoal(answer));
        case MainQuestion.daily:
          await (own ? s.saveDailyAnswer(answer) : s.setDaily(answer));
      }
      await s.markMainAnswered(main.name);
    });
    if (_gone) return;
    _profile = await _store!.read();
    if (_gone) return;
    _pendingTopics = _startTopics();
    await _react(WarmUpStep.main, main.name, answer);
  }

  PendingTopics _startTopics() => ref.read(learnTopicsServiceProvider).start(
        [for (final w in state.words) w.word],
        level: _profile.level,
        goal: _profile.goal,
        daily: _profile.daily,
        mood: moodChoices[state.mood],
      );

  /// The grammar question answered with one of [LearnFlowState.grammarRules],
  /// or null for "No, just talk" (AC-07). The rule holds for this flow's main
  /// dialog only.
  void answerGrammar(String? rule) {
    if (state.warmUpStep != WarmUpStep.grammar || state.reacting) return;
    if (rule != null && !state.grammarRules.contains(rule)) return;
    final answer = rule ?? noGrammarAnswer;
    if (rule != null) _set(state.copyWith(grammarRule: rule));
    _answered(WarmUpStep.grammar, answer);
    unawaited(_react(WarmUpStep.grammar, 'grammar', answer));
  }

  /// The topic step answered with an offered topic (no reaction).
  void chooseTopic(LearnTopic topic) {
    if (state.warmUpStep != WarmUpStep.topic) return;
    _set(state.copyWith(topic: FlowTopic(id: topic.id, text: topic.title, description: topic.description)));
    _answered(WarmUpStep.topic, topic.title, reacting: false);
    _nextStep();
  }

  /// The topic step answered with the learner's own [text] (AC-04): taken as
  /// it is; false (nothing kept) when it is blank or longer than 80
  /// characters.
  bool ownTopic(String text) {
    if (state.warmUpStep != WarmUpStep.topic) return false;
    if (text.trim().isEmpty || text.length > maxOwnTopicLength) return false;
    _set(state.copyWith(topic: FlowTopic(text: text)));
    _answered(WarmUpStep.topic, text, reacting: false);
    _nextStep();
    return true;
  }

  /// The last step answered: Hard or Easy (no reaction). The cards open.
  void chooseMode(FlowMode mode) {
    if (state.warmUpStep != WarmUpStep.hardEasy) return;
    _set(state.copyWith(mode: mode));
    _answered(WarmUpStep.hardEasy, mode.name, reacting: false);
    _maybeOpenCards();
  }

  void _answered(WarmUpStep step, String answer, {bool reacting = true}) =>
      _set(state.copyWith(answers: {...state.answers, step: answer}, reacting: reacting));

  Future<void> _reactAfter(Future<void> saved, WarmUpStep step, String question, String answer) async {
    await saved;
    if (!_gone) await _react(step, question, answer);
  }

  /// One reaction per answer (AC-05): the service gives the AI line or a
  /// fixed line within 2 s and never throws; the next step shows after it.
  Future<void> _react(WarmUpStep step, String question, String answer) async {
    final line = await ref.read(warmUpReactionServiceProvider).react(question, answer);
    if (_gone || state.phase != FlowPhase.warmUp) return;
    _set(state.copyWith(reactions: {...state.reactions, step: line}, reacting: false));
    _nextStep();
  }

  void _nextStep() {
    _set(state.copyWith(stepIndex: state.stepIndex + 1));
    if (state.warmUpStep == WarmUpStep.topic) unawaited(_reachTopics());
  }

  /// The topic step reached (AC-13): the pick started at the main answer
  /// has 4 s from now, else the bundled three.
  Future<void> _reachTopics() async {
    final topics = await (_pendingTopics ??= _startTopics()).topics();
    _set(state.copyWith(topics: topics));
  }

  /// Profile writes, one after the other, so none reads a stale value. They
  /// go on after the flow is left (AC-06).
  Future<void> _saveProfile(Future<void> Function(LearnerProfileStore) write) {
    final store = _store!;
    return _profileWrites = _profileWrites.then((_) => write(store));
  }

  /// The warm-up finished: the cards open (AC-06, AC-07, AC-17).
  void _warmUpFinished() {
    final grammarAnswered = state.answers.containsKey(WarmUpStep.grammar);
    final counter = nextGrammarCounter(counter: _profile.grammarCounter, grammarAnswered: grammarAnswered);
    unawaited(_saveProfile((s) => s.setGrammarCounter(counter)));
    _sendEvents([
      ..._stepEvents(),
      if (grammarAnswered) LearnEvent.grammarAnswer(rule: state.grammarRule != null),
      LearnEvent.topicPicked(own: state.topic!.isOwn),
      LearnEvent.warmUpFinished(state.answers.length),
    ]);
  }

  /// Each step shown so far, and whether it was answered (AC-17).
  List<LearnEvent> _stepEvents() {
    final steps = state.plan!.steps;
    return [
      for (var i = 0; i <= state.stepIndex && i < steps.length; i++) ...[
        LearnEvent.warmUpShown(_stepName(steps[i])),
        if (state.answers.containsKey(steps[i])) LearnEvent.warmUpAnswered(_stepName(steps[i])),
      ],
    ];
  }

  String _stepName(WarmUpStep step) => switch (step) {
        WarmUpStep.intro => 'intro',
        WarmUpStep.main => state.plan!.main.name,
        WarmUpStep.grammar => 'grammar',
        WarmUpStep.topic => 'topic',
        WarmUpStep.hardEasy => 'difficulty',
      };

  void _sendEvents(List<LearnEvent> events) => unawaited(ref.read(learnEventsServiceProvider).send(events));

  void _maybeOpenCards() {
    if (_cardsOpened || state.topic == null || state.mode == null) return;
    _cardsOpened = true;
    _warmUpFinished();
    final story = storyGroups(state.groups);
    final ends = <int>[];
    var at = 0;
    for (final g in story) {
      at += g.length;
      ends.add(at);
    }
    _slots = StorySlots(groupEnds: ends, totalCards: state.words.length);
    _set(state.copyWith(
      phase: FlowPhase.cards,
      stories: [
        for (var i = 0; i < story.length; i++)
          FlowStory(index: i, groupId: flowGroupId(story[i]), rowIds: [for (final w in story[i]) w.rowId]),
      ],
    ));
    _advance();
    unawaited(_startStories(story));
    unawaited(_drawPicture(state.topic!));
  }

  // --- exercises (learn-session, owner 2026-11-26) -------------------------

  /// Starts [GapReadPrep] for the words of [pool] the session will most
  /// likely take (the due ones, soonest first; then the new ones; then the
  /// rest, as [pickSessionWords] orders them) whose context the rules cannot
  /// read, at most one request's worth.
  void _prefetchGapRead(WordCollection collection, List<WordPair> pool, DateTime now) {
    final due = <(WordPair, WordBox)>[];
    final fresh = <WordPair>[];
    final later = <(WordPair, WordBox)>[];
    for (final w in pool) {
      final box = boxOf(collection.boxes, w);
      if (box == null) {
        fresh.add(w);
      } else if (isDue(box, now)) {
        due.add((w, box));
      } else {
        later.add((w, box));
      }
    }
    int byDue((WordPair, WordBox) a, (WordPair, WordBox) b) => a.$2.dueAt.compareTo(b.$2.dueAt);
    due.sort(byDue);
    later.sort(byDue);
    final need = [
      for (final d in due) d.$1,
      ...fresh,
      for (final l in later) l.$1,
    ].where(GapReadPrep.needsAi).take(30).toList();
    if (need.isEmpty) return;
    unawaited(ref
        .read(gapReadPrepProvider.notifier)
        .prepare([for (final w in need) (row: w.copy(), home: collectionId)]));
  }

  static int _snapShare(int share) =>
      ((share / shareStep).round() * shareStep).clamp(minShare, maxShare);

  /// The size card's slider moved to [share] percent.
  void setShare(int share) {
    if (state.phase != FlowPhase.sessionSize) return;
    _set(state.copyWith(share: _snapShare(share)));
  }

  /// Start on the size card: the share is kept for this collection, and the
  /// session takes its words.
  Future<void> startSession() async {
    if (state.phase != FlowPhase.sessionSize) return;
    final collection = await _collection();
    if (_gone || collection == null || state.phase != FlowPhase.sessionSize) return;
    unawaited(ref.read(learnShareStoreProvider).write(collectionId, state.share));
    await _startExercises(collection);
  }

  /// The session's words ([pickSessionWords], shuffled) and the review
  /// words from other collections in learning ([_reviewWords]), shuffled in
  /// among them, become the card words and the exercises' words.
  Future<void> _startExercises(WordCollection collection) async {
    // A mastered word is out of every queue (fsrs-statuses).
    final pool = [
      for (final w in wordsToLearn(collection))
        if (!isMastered(boxOf(collection.boxes, w))) w
    ];
    final now = ref.read(learnFlowClockProvider)();
    final random = ref.read(learnFlowRandomProvider);
    final store = await ref.read(collectionStoreProvider.future);
    final newToday = await store.newWordsSince(learningDayStart(now));
    if (_gone) return;
    final newLeft = const SrsConfig().newWordsPerDay - newToday;
    final own = pickSessionWords(pool, collection.boxes, sessionWordCount(pool.length, state.share), now, random,
        newLeft: newLeft);
    // The own new words take the day's new-word limit first; new words from
    // other collections only what is left (review-new-words, owner 2026-11-27).
    final ownNew = own.where((w) => boxOf(collection.boxes, w) == null).length;
    final reviews = await _reviewWords(
      reviewWordCount(collectionSize(pool.length), random),
      {for (final w in pool) w.rowId},
      now,
      newLeft: newLeft - ownNew,
    );
    if (_gone) return;
    final words = [...own, for (final r in reviews) r.row]..shuffle(random);
    _set(state.copyWith(
      words: words,
      groups: splitGroups(words),
      boxes: {...state.boxes, for (final r in reviews) r.row.rowId: r.box?.copy()},
      reviewFrom: {
        for (final r in reviews) r.row.rowId: (collectionId: r.collection.collectionId, name: r.collection.name ?? ''),
      },
    ));
    _openDialog(const [], words: words);
  }

  /// Up to [count] words from the other collections in "Learning now"
  /// (checked, outside the bin), picked by [pickReviewWords]: the due ones,
  /// longest overdue first, then new ones up to [newLeft]. A row id in
  /// [taken] is skipped. Never throws: a failed read gives none.
  Future<List<ReviewWord>> _reviewWords(int count, Set<String> taken, DateTime now, {int newLeft = 0}) async {
    if (count <= 0) return const [];
    try {
      final learning = ref.read(learningNowProvider.notifier);
      await learning.loaded;
      final ids = [
        for (final id in ref.read(learningNowProvider).started)
          if (id != collectionId && learning.isIn(id)) id,
      ];
      if (ids.isEmpty) return const [];
      final store = await ref.read(collectionStoreProvider.future);
      final collections = <WordCollection>[];
      for (final id in ids) {
        final c = await store.byId(id);
        if (c == null || await store.isBinned(c)) continue;
        collections.add(c);
      }
      return pickReviewWords(collections, count, taken, now, newLeft: newLeft);
    } catch (e) {
      debugPrint('learn flow: no review words ($e)');
      return const [];
    }
  }

  /// A recall card of the exercises rated (learn-session): like [rate], the
  /// box move and [side] are written at once; the exercises call it only for
  /// a word's first rating.
  Future<void> rateWord(WordPair row, SelfRating rating, String side) {
    if (state.phase != FlowPhase.dialog || _gone || state.ratings.containsKey(row.rowId)) return _writes;
    final now = ref.read(learnFlowClockProvider)();
    final before = state.boxes[row.rowId];
    final after = rateBox(row, before, rating, now, side: side);
    _beforeStatus.putIfAbsent(row.rowId, () => statusOf(before).index);
    _set(state.copyWith(
      boxes: {...state.boxes, row.rowId: after},
      ratings: {...state.ratings, row.rowId: rating},
    ));
    // A review word's box lives in its own collection (learning-progress).
    final home = state.reviewFrom[row.rowId]?.collectionId ?? collectionId;
    _writes = _writes.then((_) => _write(row, rating, now, side, home: home));
    return _writes;
  }

  // --- cards ---------------------------------------------------------------

  /// Rates the current card (AC-08): the box move and the side shown are
  /// written at once in one `CollectionStore.update` (ADR-0004), then the
  /// next page is picked.
  Future<void> rate(SelfRating rating) {
    final row = state.card;
    if (row == null || _gone) return _writes;
    final now = ref.read(learnFlowClockProvider)();
    final before = state.boxes[row.rowId];
    final side = nextSide(before);
    final after = rateBox(row, before, rating, now, side: side);
    _beforeStatus.putIfAbsent(row.rowId, () => statusOf(before).index);
    _set(state.copyWith(
      cardsDone: state.cardsDone + 1,
      boxes: {...state.boxes, row.rowId: after},
      ratings: {...state.ratings, row.rowId: rating},
    ));
    _writes = _writes.then((_) => _write(row, rating, now, side));
    _advance();
    return _writes;
  }

  /// The current card swiped past without a rating (owner, 2026-11-01): on
  /// to the next page with no rating, no box move and nothing written, so it
  /// is left out of the rating counts and the moves. Nothing off a card.
  Future<void> skipCard() {
    if (state.card == null || _gone) return _writes;
    _set(state.copyWith(cardsDone: state.cardsDone + 1));
    _advance();
    return _writes;
  }

  Future<void> _write(WordPair row, SelfRating rating, DateTime now, String side, {String? home}) async {
    final store = await ref.read(collectionStoreProvider.future);
    await store.updateWithLogs(home ?? collectionId, (c) {
      final r = rateRow(row, boxOf(c.boxes, row), rating, now, side: side);
      c.boxes = [
        for (final b in c.boxes)
          if (b.rowId != row.rowId) b,
        r.box,
      ];
      return [r.log];
    });
  }

  /// The story page was seen: on to the next page.
  void storyDone() {
    if (state.phase != FlowPhase.cards || state.slot is! StorySlot) return;
    _advance();
  }

  /// "Skip, show it later" on the wait page of [story] (AC-10).
  void skipStory(int story) {
    final slots = _slots;
    if (slots == null || state.phase != FlowPhase.cards) return;
    final slot = state.slot;
    if (slot is! WaitSlot || slot.story != story) return;
    _show(slots.skip(story, cardsDone: state.cardsDone, ready: _ready));
  }

  Set<int> get _ready => {
        for (final s in state.stories)
          if (s.status == FlowStoryStatus.ready) s.index,
      };

  void _advance() {
    final slots = _slots;
    if (slots == null) return;
    _show(slots.next(cardsDone: state.cardsDone, ready: _ready));
  }

  void _show(NextSlot slot) {
    if (slot is DialogSlot) return _openDialog(slot.saved);
    _set(state.copyWith(
      slot: slot,
      shownStories: slot is StorySlot ? [...state.shownStories, slot.story] : null,
    ));
  }

  // --- stories -------------------------------------------------------------

  Future<void> _startStories(List<List<WordPair>> groups) async {
    final collection = await _collection();
    final runStore = await ref.read(storyRunStoreProvider.future);
    if (_gone || collection == null) return;
    final tracker = ref.read(storyRunTrackerProvider.notifier);
    for (var i = 0; i < groups.length; i++) {
      final runs = await runStore.newestFirst();
      if (_gone) return;
      final saved = reusableStory(collection, groups[i], runs);
      final picture = saved == null ? null : await _pictureOnPhone(saved);
      if (_gone) return;
      if (saved != null && picture != null) {
        _setStory(i, followRun(state.stories[i].copyWith(runId: saved.runId, reused: true), saved)
            .copyWith(picturePath: picture));
        continue;
      }
      final runId = runningStory(collectionId, groups[i], runs)?.runId ??
          // A fresh start each Learn: a failed earlier run of these words
          // waits for no "Try again" here.
          await tracker.startFor(collectionId, flowWordGroup(groups[i]),
              replacing: true, extras: storyExtras(groups[i]));
      if (_gone) return;
      if (runId == null) {
        _setStory(i, state.stories[i].copyWith(status: FlowStoryStatus.failed));
        continue;
      }
      _setStory(i, state.stories[i].copyWith(runId: runId, status: FlowStoryStatus.writing));
      _follow ??= tracker.follow();
      _watches.add(runStore.watch(runId).asyncMap((run) async => (run, await _pictureOnPhone(run))).listen((got) {
        final (run, picture) = got;
        if (_gone) return;
        final story = followRun(state.stories[i], run);
        _setStory(i, story.status == FlowStoryStatus.ready ? story.copyWith(picturePath: picture) : story);
      }));
    }
  }

  /// Where [run]'s story picture is on the phone now, or null. The path the
  /// run saved is absolute and goes stale when iOS moves the app's folder (on
  /// every reinstall or update): the story page then drew nothing, a black
  /// screen. The store finds the file by run id and attempt, as every other
  /// story screen does.
  Future<String?> _pictureOnPhone(StoryRun? run) async {
    final step = run == null ? null : storyPictureStep(run);
    if (step == null || step.picturePath == null) return null;
    return ref.read(storyPictureStoreProvider).pathOf(run!.runId, step.attempt);
  }

  void _setStory(int i, FlowStory story) {
    if (_gone) return;
    final wasReady = state.stories[i].status == FlowStoryStatus.ready;
    _set(state.copyWith(stories: [
      for (final s in state.stories) s.index == i ? story : s,
    ]));
    // A wait page opens its story by itself when it is ready (AC-10).
    final slot = state.slot;
    if (!wasReady &&
        story.status == FlowStoryStatus.ready &&
        state.phase == FlowPhase.cards &&
        slot is WaitSlot) {
      _advance();
    }
  }

  void _stopFollowing() {
    for (final w in _watches) {
      unawaited(w.cancel());
    }
    _watches.clear();
    _follow?.release();
    _follow = null;
  }

  // --- dialog --------------------------------------------------------------

  Future<void> _drawPicture(FlowTopic topic) async {
    // The exercises need no Talk picture (gap-read, owner 2026-11-25).
    final practice = ref.read(learnPracticeProvider.notifier);
    await practice.loaded;
    if (_gone || ref.read(learnPracticeProvider) == LearnPractice.exercises) {
      _pictureDone = true;
      return;
    }
    final prompt = topic.description.isEmpty
        ? 'A friendly everyday scene for a conversation about ${topic.text}.'
        : 'A friendly everyday scene for a conversation about ${topic.text}: ${topic.description}';
    final bytes = await ref.read(talkPictureServiceProvider).draw(prompt);
    if (_gone) return;
    _picture = bytes;
    _pictureDone = true;
    final setup = state.dialogSetup;
    if (setup != null) _set(state.copyWith(dialogSetup: setup.withPicture(bytes, false)));
  }

  /// [words]: the exercises' own words, in place of [dialogWords].
  void _openDialog(List<int> saved, {List<WordPair>? words}) {
    final mode = state.mode!;
    final ratings = state.ratings;
    words ??= dialogWords(
      state.words,
      dontRemember: {
        for (final e in ratings.entries)
          if (e.value == SelfRating.dontRemember) e.key,
      },
      hard: {
        for (final e in ratings.entries)
          if (e.value == SelfRating.hard) e.key,
      },
      mode: mode,
    );
    _set(state.copyWith(
      phase: FlowPhase.dialog,
      savedStories: saved,
      dialogSetup: LearnDialogSetup(
        collectionId: collectionId,
        topic: state.topic!,
        mode: mode,
        maxReplies: dialogReplies(mode),
        words: words,
        picture: _picture,
        pictureLoading: !_pictureDone,
        grammarRule: state.grammarRule,
      ),
    ));
  }

  /// The main dialog ended (T15): [results] per practice word's row id; a
  /// practice word missing from it counts as unused. Never moves a box
  /// (AC-14).
  /// [grammarRight] / [grammarWrong]: the learner lines the talk judged
  /// against the grammar focus (learn-warm-up-v2 AC-10).
  /// [byExercises]: the gap-read exercises ran instead of Talk (gap-read).
  void recordDialog(Map<String, DialogWordResult> results,
      {int grammarRight = 0, int grammarWrong = 0, bool byExercises = false}) {
    if (state.phase != FlowPhase.dialog) return;
    final setup = state.dialogSetup!;
    _finish(
      dialog: {for (final w in setup.words) w.rowId: results[w.rowId] ?? DialogWordResult.unused},
      limit: false,
      grammarRight: grammarRight,
      grammarWrong: grammarWrong,
      byExercises: byExercises,
    );
  }

  /// The main dialog was refused by the daily talk limit (AC-13): straight
  /// to the results with "Daily talk limit reached".
  void dialogRefused() {
    if (state.phase != FlowPhase.dialog) return;
    ref.read(talkLimitDayProvider.notifier).reached(ref.read(learnFlowClockProvider)());
    _finish(dialog: const {}, limit: true);
  }

  void _finish(
      {required Map<String, DialogWordResult> dialog,
      required bool limit,
      int grammarRight = 0,
      int grammarWrong = 0,
      bool byExercises = false}) {
    final now = ref.read(learnFlowClockProvider)();
    final local = now.toLocal();
    final tomorrow = DateTime(local.year, local.month, local.day + 1, 12);
    final up = <String>[], down = <String>[];
    for (final e in _beforeStatus.entries) {
      final after = statusOf(state.boxes[e.key]).index;
      if (after > e.value) up.add(e.key);
      if (after < e.value) down.add(e.key);
    }
    final results = LearnFlowResults(
      ratingCounts: {
        for (final r in SelfRating.values) r: state.ratings.values.where((x) => x == r).length,
      },
      movedUp: up,
      movedDown: down,
      storiesShown: [for (final i in state.shownStories) state.stories[i]],
      storiesSaved: [for (final i in state.savedStories) state.stories[i]],
      talk: {
        for (final r in DialogWordResult.values) r: dialog.values.where((x) => x == r).length,
      },
      talkLimit: limit,
      dueTomorrow: _dueBy(tomorrow),
      grammarRule: state.dialogSetup?.grammarRule,
      grammarRight: grammarRight,
      grammarWrong: grammarWrong,
      byExercises: byExercises,
    );
    _set(state.copyWith(
      phase: FlowPhase.results,
      dialogResults: dialog,
      talkLimit: limit,
      results: results,
    ));
  }

  WordCollection? _loaded;

  int _dueBy(DateTime day) {
    final collection = _loaded;
    if (collection == null) return 0;
    var count = 0;
    for (final w in wordsToLearn(collection)) {
      final box = state.boxes.containsKey(w.rowId) ? state.boxes[w.rowId] : boxOf(collection.boxes, w);
      if (isDue(box, day)) count++;
    }
    return count;
  }

  // --- leave ---------------------------------------------------------------

  /// Back, confirmed in the leave dialog (AC-16): the ratings already
  /// written stay, started runs go on into Story runs (the tracker collects
  /// them), the warm-up answers and the dialog are dropped. The flow takes
  /// no more calls. The profile answers already saved stay (learn-warm-up-v2
  /// AC-06); leaving the warm-up sends where it was left (AC-17).
  void leave() {
    if (_left) return;
    final plan = state.plan;
    if (state.phase == FlowPhase.warmUp && plan != null) {
      _sendEvents([..._stepEvents(), LearnEvent.warmUpLeft(_stepName(plan.steps[state.stepIndex]))]);
    }
    _left = true;
    _stopFollowing();
  }

  // --- helpers -------------------------------------------------------------

  /// The current collection's live object, or the stored one.
  Future<WordCollection?> _collection() async {
    if (_loaded != null) return _loaded;
    final current = await _readOnce(wordsProvider.future);
    if (current.collectionId == collectionId) return _loaded = current;
    final store = await ref.read(collectionStoreProvider.future);
    return _loaded = await store.byId(collectionId);
  }

  Future<T> _readOnce<T>(ProviderListenable<Future<T>> provider) async {
    final sub = ref.listen(provider, (_, __) {});
    try {
      return await sub.read();
    } finally {
      sub.close();
    }
  }
}

/// The main dialog's setup for the Talk notifier (ADR-0001, T15); null until
/// the flow of [collectionId] reaches the dialog.
@riverpod
LearnDialogSetup? learnFlowDialogSetup(Ref ref, String collectionId) =>
    ref.watch(learnFlowProvider(collectionId).select((s) => s.dialogSetup));

/// The day the daily talk limit refused the main dialog (learn-warm-up-v2
/// AC-08), kept while the app runs: on that day the warm-up asks no grammar
/// question. The app learns of the limit only from a refused talk start.
@Riverpod(keepAlive: true)
class TalkLimitDay extends _$TalkLimitDay {
  @override
  DateTime? build() => null;

  void reached(DateTime now) => state = DateTime(now.year, now.month, now.day);
}
