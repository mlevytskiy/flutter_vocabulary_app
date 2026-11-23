import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_vocabulary_app/core/models/vocab_word.dart';
import 'package:flutter_vocabulary_app/core/models/word_origin.dart';
import 'package:flutter_vocabulary_app/core/models/word_pair.dart';
import 'package:flutter_vocabulary_app/core/providers.dart';
import 'package:flutter_vocabulary_app/core/services/ai_words_service.dart';
import 'package:flutter_vocabulary_app/core/services/pdf_words_service.dart';
import 'package:flutter_vocabulary_app/features/words/ai_words_flow.dart';
import 'package:flutter_vocabulary_app/features/words/subtitle_import_flow.dart' show SubtitleFilmRow;

/// words-from-ai AC-02–AC-06: the Generate words with AI flow with a fake service.
class FakeAiWords extends AiWordsService {
  final calls = <Map<String, Object>>[];
  Completer<PdfWordsResult>? pending;

  @override
  Future<PdfWordsResult> generate({
    required String topic,
    required int count,
    required String level,
    required List<String> collectionWords,
  }) {
    calls.add({'topic': topic, 'count': count, 'level': level, 'collectionWords': collectionWords});
    pending = Completer();
    return pending!.future;
  }
}

PdfPickedWord picked(String word, String translation, String example) => PdfPickedWord(
    word: word, translation: translation, definition: 'About $word.', context: example, highlight: false, inCollection: false);

PdfWordsResult answer(List<PdfPickedWord> words) => PdfWordsResult(
    words: words, model: 'claude-sonnet-5', aiDuration: const Duration(seconds: 3), inputTokens: 500, outputTokens: 900);

void main() {
  late FakeAiWords service;
  late String? collectionId;
  late List<String> collection;
  late List<({List<VocabWord> words, SubtitleFilmRow row})> added;
  late List<({String id, List<VocabWord> words})> addedLate;

  Future<void> pumpHost(WidgetTester tester, {Map<String, Object> prefs = const {}}) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(prefs);
    service = FakeAiWords();
    collectionId = 'col-A';
    collection = ['harbour'];
    added = [];
    addedLate = [];
    final container = ProviderContainer(overrides: [aiWordsServiceProvider.overrideWithValue(service)]);
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        home: Scaffold(
          body: Consumer(
            builder: (context, ref, _) => TextButton(
              onPressed: () => runAiWordsImport(
                context: context,
                ref: ref,
                currentCollectionId: () => collectionId,
                collectionWords: () => collection,
                addWords: (words, row) => added.add((words: words, row: row)),
                addWordsTo: (id, words, row) async => addedLate.add((id: id, words: words)),
              ),
              child: const Text('start'),
            ),
          ),
        ),
      ),
    ));
  }

  Future<void> openDialog(WidgetTester tester) async {
    await tester.tap(find.text('start'));
    await tester.pumpAndSettle();
  }

  Future<void> generate(WidgetTester tester, {String topic = 'At the airport'}) async {
    await openDialog(tester);
    await tester.enterText(find.byKey(const Key('ai-words-topic')), topic);
    await tester.pump();
    await tester.tap(find.text('Generate'));
    await tester.pump();
  }

  bool generateEnabled(WidgetTester tester) =>
      tester.widget<TextButton>(find.widgetWithText(TextButton, 'Generate')).onPressed != null;

  testWidgets('AC-02: the dialog; Generate needs a topic and a count from 1 to 50', (tester) async {
    await pumpHost(tester, prefs: {'pdf_level': 'C1'});
    await openDialog(tester);
    expect(find.text('Generate words with AI'), findsOneWidget);
    expect(find.text('C1'), findsOneWidget, reason: "the PDF import's level");
    expect(tester.widget<TextField>(find.byKey(const Key('ai-words-count'))).controller!.text, '10');
    expect(generateEnabled(tester), isFalse, reason: 'no topic yet');
    await tester.enterText(find.byKey(const Key('ai-words-topic')), '   ');
    await tester.pump();
    expect(generateEnabled(tester), isFalse, reason: 'a blank topic');
    await tester.enterText(find.byKey(const Key('ai-words-topic')), 'Cooking');
    await tester.pump();
    expect(generateEnabled(tester), isTrue);
    for (final bad in ['0', '51', '']) {
      await tester.enterText(find.byKey(const Key('ai-words-count')), bad);
      await tester.pump();
      expect(generateEnabled(tester), isFalse, reason: 'count "$bad"');
    }
    await tester.enterText(find.byKey(const Key('ai-words-count')), '50');
    await tester.pump();
    expect(generateEnabled(tester), isTrue);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(service.calls, isEmpty);
  });

  testWidgets('AC-03, AC-04: progress, results named after the topic, Done adds with AI contexts', (tester) async {
    await pumpHost(tester);
    await generate(tester);
    expect(find.text('Generating words…'), findsOneWidget);
    final call = service.calls.single;
    expect(call['topic'], 'At the airport');
    expect(call['count'], 10);
    expect(call['level'], 'b2');
    expect(call['collectionWords'], ['harbour']);

    service.pending!.complete(answer([
      picked('boarding pass', 'посадковий талон', 'Show your boarding pass.'),
      picked('gate', 'вихід', ''),
    ]));
    await tester.pumpAndSettle();
    expect(find.text('Generating words…'), findsNothing);
    expect(find.text('At the airport'), findsOneWidget, reason: 'the results dialog names the topic');
    expect(find.textContaining('Sonnet 5 · '), findsOneWidget);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    final a = added.single;
    expect(a.words.map((w) => (w.word, w.translation)), [('boarding pass', 'посадковий талон'), ('gate', 'вихід')]);
    final row = a.row(WordPair(word: 'Boarding pass', translation: 'посадковий талон'));
    expect(row.context, 'Show your boarding pass.');
    expect(row.contextKind, ContextKind.ai);
    final bare = a.row(WordPair(word: 'gate', translation: 'вихід'));
    expect(bare.contextKind, ContextKind.none);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('pdf_level'), 'B2', reason: 'the level is remembered');
  });

  testWidgets('AC-04: Done never adds a word the collection got meanwhile', (tester) async {
    await pumpHost(tester);
    await generate(tester);
    service.pending!.complete(answer([picked('gate', 'вихід', ''), picked('runway', 'злітна смуга', '')]));
    await tester.pumpAndSettle();
    collection = ['harbour', 'Gate'];
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(added.single.words.map((w) => w.word), ['runway']);
  });

  testWidgets('AC-06: another collection is current at Done: the words go to the start one', (tester) async {
    await pumpHost(tester);
    await generate(tester);
    service.pending!.complete(answer([picked('gate', 'вихід', '')]));
    await tester.pumpAndSettle();
    collectionId = 'col-B';
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(added, isEmpty);
    expect(addedLate.single.id, 'col-A');
  });

  for (final c in [
    (PdfWordsError.tooManyImports, AiWordsMessages.tooManyImports),
    (PdfWordsError.tooLong, AiWordsMessages.tooLong),
    (PdfWordsError.timedOut, AiWordsMessages.timedOut),
    (PdfWordsError.noConnection, AiWordsMessages.noConnection),
    (PdfWordsError.notPicked, AiWordsMessages.notGenerated),
  ]) {
    testWidgets('AC-05: ${c.$1.name} says its message, nothing added', (tester) async {
      await pumpHost(tester);
      await generate(tester);
      service.pending!.completeError(PdfWordsException(c.$1, 'test'));
      await tester.pumpAndSettle();
      expect(find.text(c.$2), findsOneWidget);
      expect(find.text('Generating words…'), findsNothing);
      expect(added, isEmpty);
    });
  }

  testWidgets('AC-05: Cancel says nothing and adds nothing', (tester) async {
    await pumpHost(tester);
    await generate(tester);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    service.pending!.complete(answer([picked('gate', 'вихід', '')]));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
    expect(find.text('Done'), findsNothing);
    expect(added, isEmpty);
  });
}
