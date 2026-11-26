import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_vocabulary_app/core/models/translation_result.dart';
import 'package:flutter_vocabulary_app/core/models/word_origin.dart';
import 'package:flutter_vocabulary_app/core/models/word_pair.dart';
import 'package:flutter_vocabulary_app/core/providers.dart';
import 'package:flutter_vocabulary_app/core/services/collection_store.dart';
import 'package:flutter_vocabulary_app/core/services/google_translate_service.dart';
import 'package:flutter_vocabulary_app/core/services/learn_api_service.dart';
import 'package:flutter_vocabulary_app/features/learn/flow/flow_words.dart';
import 'package:flutter_vocabulary_app/features/learn/flow/learn_flow_notifier.dart';
import 'package:flutter_vocabulary_app/features/learn/gap_read/gap_card.dart';
import 'package:flutter_vocabulary_app/features/learn/gap_read/gap_read_notifier.dart';
import 'package:flutter_vocabulary_app/features/learn/gap_read/gap_read_plan.dart';
import 'package:flutter_vocabulary_app/features/learn/gap_read/gap_read_screen.dart';
import 'package:flutter_vocabulary_app/features/learn/gap_read/paper_cover.dart';
import 'package:flutter_vocabulary_app/features/learn/gap_read/read_card.dart';
import 'package:flutter_vocabulary_app/features/learn/gap_read/recall_view.dart';
import 'package:flutter_vocabulary_app/features/learn/session/self_check.dart';
import 'package:flutter_vocabulary_app/features/learn/gap_read/word_bank.dart';

/// A flow parked at its main dialog: hands [setup] over, keeps the result.
class _FakeFlow extends LearnFlow {
  _FakeFlow(this.setup);

  final LearnDialogSetup setup;
  Map<String, DialogWordResult>? recorded;
  bool? byExercises;
  final rated = <(String, SelfRating, String)>[];

  @override
  Future<void> rateWord(WordPair row, SelfRating rating, String side) async => rated.add((row.rowId, rating, side));

  @override
  LearnFlowState build(String collectionId) => LearnFlowState(phase: FlowPhase.dialog, dialogSetup: setup);

  @override
  void recordDialog(Map<String, DialogWordResult> results,
      {int grammarRight = 0, int grammarWrong = 0, bool byExercises = false}) {
    recorded = results;
    this.byExercises = byExercises;
  }
}

/// The AI's sentence for every word asked; or [error].
class _Api implements LearnApiService {
  Object? error;
  final asked = <List<String>>[];

  @override
  Future<Map<String, T?>> fetchData<T>(LearnDataKind<T> kind, List<LearnWord> words) async {
    asked.add([for (final w in words) w.rowId]);
    if (error != null) throw error!;
    return {
      for (final w in words)
        w.rowId: (sentence: w.word == 'accomplishment'
            ? 'She felt a deep sense of accomplishment after the race.'
            : 'Try to ${w.word} the noise.') as T,
    };
  }

  @override
  dynamic noSuchMethod(Invocation i) => throw StateError('unexpected: ${i.memberName}');
}

/// Google Translate: "uk: " + the sentence.
class _Translate extends GoogleTranslateService {
  final asked = <String>[];

  @override
  Future<TranslationResult> translate(String text, {required String to, String from = 'auto'}) async {
    asked.add(text);
    return TranslationResult(text: '$to: $text');
  }
}

/// gap-read (owner 2026-11-25): the exercise in place of Talk with AI.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory dir;
  late CollectionStore store;

  setUpAll(() async {
    final saved = HttpOverrides.current;
    HttpOverrides.global = null;
    try {
      await Isar.initializeIsarCore(download: true);
    } finally {
      HttpOverrides.global = saved;
    }
    SharedPreferences.setMockInitialValues({});
    dir = Directory.systemTemp.createTempSync('gap_read_test');
    store = await CollectionStore.open(directory: dir.path);
  });

  tearDownAll(() async {
    await store.close();
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  const shared = "The new law will undermine workers' rights and reduce their wages.";

  /// r1 undermine (context [shared]), r2 reduce and r3 accomplishment (no
  /// context), then four other words.
  /// With [contexts], r2 and r3 have stored contexts too (no AI asked).
  Future<(String, List<WordPair>)> newCollection({bool contexts = false}) async {
    final c = await store.create(keep: true, name: 'Law');
    final practice = [
      WordPair(word: 'undermine', translation: 'підривати', rowId: 'r1', context: shared),
      WordPair(word: 'reduce', translation: 'зменшувати', rowId: 'r2', context: contexts ? 'Try to reduce the noise.' : ''),
      WordPair(
          word: 'accomplishment',
          translation: 'досягнення',
          rowId: 'r3',
          context: contexts ? 'She felt a deep sense of accomplishment after the race.' : ''),
    ];
    c.words = [
      ...practice,
      for (final (i, w) in ['hesitate', 'abundant', 'reluctant', 'table'].indexed)
        WordPair(word: w, translation: 't', rowId: 'o$i'),
    ];
    await store.put(c);
    return (c.collectionId, practice);
  }

  LearnDialogSetup setupOf(String id, List<WordPair> words) => LearnDialogSetup(
        collectionId: id,
        topic: const FlowTopic(id: 'law', text: 'Law', description: ''),
        mode: FlowMode.easy,
        maxReplies: 6,
        words: words,
      );

  late _Translate translate;
  setUp(() => translate = _Translate());

  ProviderContainer containerFor(String id, _FakeFlow flow, _Api api) {
    final c = ProviderContainer(overrides: [
      collectionStoreProvider.overrideWith((ref) async => store),
      learnApiServiceProvider.overrideWithValue(api),
      learnFlowProvider(id).overrideWith(() => flow),
      gapReadRandomProvider.overrideWithValue(Random(7)),
      googleTranslateServiceProvider.overrideWithValue(translate),
    ]);
    addTearDown(c.dispose);
    // The flow screen keeps the flow alive under the exercise.
    c.listen(learnFlowProvider(id), (_, __) {}, fireImmediately: true);
    return c;
  }

  Future<void> settle(ProviderContainer c, String id) async {
    for (var i = 0; i < 50 && c.read(gapReadProvider(id)).phase == GapReadPhase.loading; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
  }

  test('words without a context get the AI\'s sentence, stored as their context', () async {
    final (id, words) = await newCollection();
    final api = _Api();
    final c = containerFor(id, _FakeFlow(setupOf(id, words)), api);
    c.listen(gapReadProvider(id), (_, __) {}, fireImmediately: true);
    await settle(c, id);
    final s = c.read(gapReadProvider(id));
    expect(s.phase, GapReadPhase.gaps);
    expect(api.asked.single, ['r2', 'r3']);
    // reduce sits in undermine's sentence: two sentences, three gaps.
    expect(s.plan!.sentences.length, 2);
    expect(s.gaps.map((g) => g.answer), ['undermine', 'reduce', 'accomplishment']);
    // The contexts are written in the background.
    var stored = (await store.byId(id))!.words;
    for (var i = 0; i < 50 && stored.firstWhere((w) => w.rowId == 'r3').context.isEmpty; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
      stored = (await store.byId(id))!.words;
    }
    final r3 = stored.firstWhere((w) => w.rowId == 'r3');
    expect(r3.context, 'She felt a deep sense of accomplishment after the race.');
    expect(r3.contextKind, ContextKind.ai);
    expect(stored.firstWhere((w) => w.rowId == 'r1').context, shared);
  });

  test('all words: one AI request for every missing sentence, rounds of three', () async {
    final c0 = await store.create(keep: true, name: 'Many');
    final words = [
      for (var i = 0; i < 8; i++) WordPair(word: 'word$i', translation: 't$i', rowId: 'm$i'),
    ];
    c0.words = words;
    await store.put(c0);
    final id = c0.collectionId;
    final api = _Api();
    final flow = _FakeFlow(setupOf(id, words));
    final c = containerFor(id, flow, api);
    c.listen(gapReadProvider(id), (_, __) {}, fireImmediately: true);
    await settle(c, id);
    var s = c.read(gapReadProvider(id));
    expect(api.asked, [[for (final w in words) w.rowId]], reason: 'one request');
    expect(s.rounds.map((r) => r.gaps.length), [3, 3, 2]);
    expect(s.rounds.first.gaps.map((g) => g.rowId), ['m0', 'm1', 'm2'], reason: 'in the session order');
    // A round's bank holds no word of the round twice, and its other words
    // are from outside the round.
    for (final r in s.rounds) {
      final own = {for (final g in r.gaps) g.answer};
      expect(r.bank.where(own.contains).length, own.length);
    }
    expect(s.pages, 3 + 8);
    final n = c.read(gapReadProvider(id).notifier);
    for (var round = 0; round < 3; round++) {
      s = c.read(gapReadProvider(id));
      expect(s.round, round);
      expect(s.placed, isEmpty, reason: 'every round starts empty');
      for (final g in s.gaps) {
        n.tapGap(g.id);
        n.tapChip(s.plan!.bank.indexOf(g.answer));
      }
      n.check();
      n.next();
      for (var i = 0; i < s.plan!.reads.length; i++) {
        n.next();
      }
    }
    s = c.read(gapReadProvider(id));
    expect(s.phase, GapReadPhase.recall);
    expect(s.recallTotal, 8);
    for (var i = 0; i < 8; i++) {
      n.rate(SelfRating.medium);
    }
    expect(flow.rated.length, 8);
    expect(flow.recorded!.values.toSet(), {DialogWordResult.used});
    expect(flow.recorded!.length, 8);
    var stored = (await store.byId(id))!.words;
    for (var i = 0; i < 50 && stored.any((w) => w.context.isEmpty); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
      stored = (await store.byId(id))!.words;
    }
    expect(stored.every((w) => w.context.isNotEmpty), isTrue, reason: 'AI sentences kept as contexts');
  });

  test('the recall direction is kept for the next session', () async {
    SharedPreferences.setMockInitialValues({});
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final n = c.read(recallSideProvider.notifier);
    await n.loaded;
    expect(c.read(recallSideProvider), 'uk');
    await n.swap();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(RecallSideNotifier.key), 'en');
    final next = ProviderContainer();
    addTearDown(next.dispose);
    await next.read(recallSideProvider.notifier).loaded;
    expect(next.read(recallSideProvider), 'en');
  });

  test('no sentence at all: failed; Skip hands an empty result to the flow', () async {
    final (id, words) = await newCollection();
    final api = _Api()..error = Exception('offline');
    final flow = _FakeFlow(setupOf(id, words.skip(1).toList()));
    final c = containerFor(id, flow, api);
    c.listen(gapReadProvider(id), (_, __) {}, fireImmediately: true);
    await settle(c, id);
    expect(c.read(gapReadProvider(id)).phase, GapReadPhase.failed);
    c.read(gapReadProvider(id).notifier).skip();
    expect(flow.recorded, isEmpty);
    expect(flow.byExercises, isTrue);
  });

  test('the Learn practice setting defaults to the exercises and is kept', () async {
    SharedPreferences.setMockInitialValues({});
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final n = c.read(learnPracticeProvider.notifier);
    await n.loaded;
    expect(c.read(learnPracticeProvider), LearnPractice.exercises);
    await n.set(LearnPractice.talk);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(LearnPracticeNotifier.key), 'talk');
  });

  testWidgets('judged only after every gap is filled; read cards keep the sheet off the button', (tester) async {
    // A phone (iPhone 13 size): there each card's own look fits.
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final (id, words) = await tester.runAsync(() => newCollection(contexts: true)) as (String, List<WordPair>);
    final api = _Api();
    final flow = _FakeFlow(setupOf(id, words));
    final c = containerFor(id, flow, api);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: c,
      child: MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => GapReadScreen(collectionId: id))),
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pump();
    // The notifier's real async work (Isar) finishes between pumps.
    for (var i = 0; i < 20 && c.read(gapReadProvider(id)).phase == GapReadPhase.loading; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
      await tester.pump();
    }
    expect(c.read(gapReadProvider(id)).phase, GapReadPhase.gaps);
    expect(api.asked, isEmpty, reason: 'every word has a stored context');
    await tester.pumpAndSettle();
    expect(find.text(GapReadScreen.tapHint), findsOneWidget);

    FilledButton button() => tester.widget<FilledButton>(find.byKey(GapReadScreen.buttonKey));
    int chip(String word) => c.read(gapReadProvider(id)).plan!.bank.indexOf(word);
    // A word that fits no gap.
    final wrong = c
        .read(gapReadProvider(id))
        .plan!
        .bank
        .firstWhere((w) => !['undermine', 'reduce', 'accomplishment'].contains(w));
    expect(button().onPressed, isNull);

    // Gap 0 is selected: undermine goes in, then gap 1 gets a wrong word.
    await tester.tap(find.byKey(WordBank.chipKey(chip('undermine'))));
    await tester.pump();
    await tester.tap(find.byKey(WordBank.chipKey(chip(wrong))));
    await tester.pump();
    var s = c.read(gapReadProvider(id));
    expect(s.wordIn(0), 'undermine');
    expect(s.wordIn(1), wrong);
    expect(s.checked, isFalse);
    expect(button().onPressed, isNull, reason: 'one gap is still empty');

    // A filled gap tapped gives its word back.
    await tester.tap(find.byKey(GapCard.gapKey(1)));
    await tester.pump();
    expect(c.read(gapReadProvider(id)).wordIn(1), isNull);
    await tester.tap(find.byKey(WordBank.chipKey(chip(wrong))));
    await tester.tap(find.byKey(WordBank.chipKey(chip('accomplishment'))));
    await tester.pump();
    expect(button().onPressed, isNotNull);

    await tester.tap(find.byKey(GapReadScreen.buttonKey));
    await tester.pump();
    s = c.read(gapReadProvider(id));
    expect(s.checked, isTrue);
    expect(find.text(GapReadScreen.tapHint), findsNothing);
    // The wrong gap shows the right word at once, no tap (owner 2026-11-25).
    expect(find.descendant(of: find.byKey(GapCard.gapKey(1)), matching: find.textContaining('reduce', findRichText: true)),
        findsWidgets);
    // Its sentence (the first) gets the Ukrainian translation; the right one none.
    await tester.pump();
    expect(translate.asked, [shared]);
    expect(find.byKey(GapCard.translationKey(0)), findsOneWidget);
    expect(find.text('uk: $shared'), findsOneWidget);
    expect(find.byKey(GapCard.translationKey(1)), findsNothing);

    // Read cards: one per sentence, the squirrel's tilted sheet over 35–60%
    // of it, the squirrel at the screen's edge outside the card; nothing
    // over the buttons. "I don't remember" sends it away (owner 2026-11-25).
    await tester.tap(find.byKey(GapReadScreen.buttonKey));
    await tester.pumpAndSettle();
    final screenWidth = tester.view.physicalSize.width / tester.view.devicePixelRatio;
    for (var i = 0; i < 2; i++) {
      expect(find.text(ReadCardView.message), findsWidgets);
      final card = c.read(gapReadProvider(id)).plan!.reads[i];
      final sentence = tester.getRect(find.byKey(ReadCardView.sentenceKey));
      final btn = tester.getRect(find.byKey(GapReadScreen.buttonKey));
      final forgot = tester.getRect(find.byKey(GapReadScreen.forgotKey));
      final cardBox = tester.getRect(find.byType(Card).last);
      expect(find.byKey(PaperCover.coverKey), findsOneWidget);
      // The space between the app bar and the buttons.
      final area = tester.getRect(find.ancestor(of: find.byType(ReadCardView), matching: find.byType(Center)).first);
      final g = PaperCover.place(card, sentence, screenWidth, area);
      final right = card.side == CoverSide.right;
      final covered = right ? sentence.right - g.innerX : g.innerX - sentence.left;
      expect(covered / sentence.width, closeTo(card.share, 0.001));
      expect(g.sheetPath.contains(right ? sentence.topRight + const Offset(-1, 1) : sentence.topLeft + const Offset(1, 1)),
          isTrue);
      expect(
          g.sheetPath
              .contains(right ? sentence.bottomRight + const Offset(-1, -1) : sentence.bottomLeft + const Offset(1, -1)),
          isTrue);
      // The card's own pose and the full-size squirrel: they fit on a phone
      // (they never did when only the card's own box counted).
      expect(g.high, card.tilt < 0);
      expect(g.scale, PaperCover.squirrelScale);
      expect(g.squirrel.left < g.edge && g.squirrel.right > g.edge, isTrue, reason: 'peeks from the screen edge');
      expect(g.high ? g.squirrel.bottom < cardBox.bottom : g.squirrel.top > cardBox.top, isTrue);
      for (final b in [btn, forgot]) {
        expect(g.squirrel.overlaps(b), isFalse);
        expect(g.squirrel.overlaps(b), isFalse);
      }
      if (i == 0) {
        await tester.tap(find.byKey(GapReadScreen.forgotKey));
        await tester.pump();
        expect(c.read(gapReadProvider(id)).forgotten, {0});
        expect(find.byKey(PaperCover.coverKey), findsOneWidget, reason: 'still hiding');
        await tester.pumpAndSettle();
        expect(find.byKey(PaperCover.coverKey), findsNothing);
        expect(tester.widget<OutlinedButton>(find.byKey(GapReadScreen.forgotKey)).onPressed, isNull);
      }
      await tester.tap(find.byKey(GapReadScreen.buttonKey));
      await tester.pumpAndSettle();
    }

    // Part 2 (learn-session): a recall card per word, the pill swaps the
    // direction for every later card; only first ratings reach the flow.
    expect(c.read(gapReadProvider(id)).phase, GapReadPhase.recall);
    expect(find.text(GapReadScreen.recallTitle), findsOneWidget);
    expect(find.text('1 of 3'), findsOneWidget);
    expect(find.text('UA'), findsOneWidget);
    final first = c.read(gapReadProvider(id)).recallWord!;
    expect(find.text(first.translation), findsOneWidget, reason: 'Ukrainian side first');
    await tester.tap(find.byKey(const ValueKey('rate-dontRemember')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(DirectionPill.pillKey));
    await tester.pumpAndSettle();
    expect(c.read(recallSideProvider), 'en');
    final second = c.read(gapReadProvider(id)).recallWord!;
    expect(find.text(second.word), findsOneWidget, reason: 'English side after the swap');
    // The widget tree, not the provider: reading the provider after the
    // screen popped would build a new exercise.
    for (var i = 0; i < 10 && find.byType(RecallView).evaluate().isNotEmpty; i++) {
      final repeat = !c.read(gapReadProvider(id)).recallFirst;
      if (repeat) expect(find.text('Box 1'), findsNothing, reason: 'a repeat card moves no box');
      await tester.tap(find.byKey(const ValueKey('rate-easy')));
      await tester.pumpAndSettle();
    }
    expect(flow.rated.map((r) => r.$1).toSet(), {'r1', 'r2', 'r3'});
    expect(flow.rated.length, 3, reason: 'the forgotten card came back, unrated');
    expect(flow.rated.first, (first.rowId, SelfRating.dontRemember, 'uk'));
    expect(flow.rated[1].$3, 'en');

    expect(flow.byExercises, isTrue);
    expect(flow.recorded, {
      'r1': DialogWordResult.used,
      'r2': DialogWordResult.missed,
      'r3': DialogWordResult.used,
    });
    expect(find.byType(GapReadScreen), findsNothing);
  });
}
