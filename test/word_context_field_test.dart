import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:isar_community/isar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_vocabulary_app/core/models/word_collection.dart';
import 'package:flutter_vocabulary_app/core/models/word_origin.dart';
import 'package:flutter_vocabulary_app/core/models/word_pair.dart';
import 'package:flutter_vocabulary_app/core/providers.dart';
import 'package:flutter_vocabulary_app/core/theme/app_decor.dart';
import 'package:flutter_vocabulary_app/core/services/collection_store.dart';
import 'package:flutter_vocabulary_app/core/services/learn_api_service.dart';
import 'package:flutter_vocabulary_app/features/words/widgets/dashed_add_button.dart';
import 'package:flutter_vocabulary_app/features/words/widgets/word_context_field.dart';
import 'package:flutter_vocabulary_app/features/words/words_notifier.dart';
import 'package:flutter_vocabulary_app/features/words/words_screen.dart';

import 'seed_collections.dart';

/// Words: word context field (owner 2026-11-03): the context under the Word
/// and Translation fields — text + edit icon, "+add context", and editing.
void main() {
  Finder contextField() => find.byKey(WordContextField.fieldKey);

  // Autofill context with AI (owner, 2026-12-01).
  group('WordContextField autofill with AI', () {
    Future<({List<String> asked, List<String> undone})> pumpAi(
        WidgetTester tester, String text) async {
      final asked = <String>[];
      final undone = <String>[];
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => WordContextField(
              contextText: text,
              onSave: (t) => setState(() => text = t),
              onGenerate: (current) async {
                asked.add(current);
                setState(() => text = 'A brand new sentence.');
                return () => setState(() {
                      undone.add(current);
                      text = current;
                    });
              },
            ),
          ),
        ),
      ));
      return (asked: asked, undone: undone);
    }

    Future<void> openEditor(WidgetTester tester) async {
      final add = find.text('+add context');
      await tester.tap(add.evaluate().isEmpty ? find.byKey(WordContextField.editKey) : add);
      await tester.pump();
      await tester.pump();
    }

    testWidgets('the AI button sits above OK; an empty field just fills and leaves editing',
        (tester) async {
      final r = await pumpAi(tester, '');
      await openEditor(tester);
      final ai = tester.getCenter(find.byKey(WordContextField.aiKey));
      final ok = tester.getCenter(find.byKey(WordContextField.okKey));
      expect(ai.dy, lessThan(ok.dy));
      expect(ai.dx, closeTo(ok.dx, 1));

      await tester.tap(find.byKey(WordContextField.aiKey));
      await tester.pump();
      expect(r.asked, ['']);
      expect(contextField(), findsNothing);
      expect(find.textContaining('A brand new sentence.'), findsOneWidget);
      expect(find.byKey(WordContextField.oldKey), findsNothing);
    });

    testWidgets('a replaced sentence shows under it with 10 to 1 and goes after 10 s',
        (tester) async {
      await pumpAi(tester, 'The old one.');
      await openEditor(tester);
      await tester.tap(find.byKey(WordContextField.aiKey));
      await tester.pump();
      expect(contextField(), findsNothing);
      expect(find.textContaining('A brand new sentence.'), findsOneWidget);
      expect(find.byKey(WordContextField.oldKey), findsOneWidget);
      final old = find.descendant(
          of: find.byKey(WordContextField.oldKey), matching: find.byType(RichText));
      expect(
          tester.widgetList<RichText>(old).any((t) => t.text.toPlainText().contains('The old one.')),
          isTrue);
      expect(find.text('Redo'), findsOneWidget);
      for (final n in [10, 9, 8, 7, 6, 5, 4, 3, 2, 1]) {
        expect(find.text('$n'), findsOneWidget, reason: '$n left');
        await tester.pump(const Duration(seconds: 1));
      }
      expect(find.byKey(WordContextField.oldKey), findsNothing);
      expect(find.textContaining('A brand new sentence.'), findsOneWidget);
    });

    testWidgets('Redo puts the old sentence back', (tester) async {
      final r = await pumpAi(tester, 'The old one.');
      await openEditor(tester);
      await tester.tap(find.byKey(WordContextField.aiKey));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      await tester.tap(find.byKey(WordContextField.redoKey));
      await tester.pump();
      expect(r.undone, ['The old one.']);
      expect(find.byKey(WordContextField.oldKey), findsNothing);
      expect(find.textContaining('The old one.'), findsOneWidget);
      expect(find.textContaining('A brand new sentence.'), findsNothing);
      await tester.pump(const Duration(seconds: 10));
    });

    testWidgets('no onGenerate, no AI button', (tester) async {
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(body: WordContextField(contextText: '', onSave: (_) {}))));
      await openEditor(tester);
      expect(find.byKey(WordContextField.okKey), findsOneWidget);
      expect(find.byKey(WordContextField.aiKey), findsNothing);
    });
  });

  group('WordContextField', () {
    Future<List<String>> pump(WidgetTester tester, String text) async {
      final saved = <String>[];
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => Column(children: [
              WordContextField(
                contextText: text,
                onSave: (t) => setState(() {
                  saved.add(t);
                  text = t;
                }),
              ),
              const TextField(key: Key('other')),
            ]),
          ),
        ),
      ));
      return saved;
    }

    testWidgets('a context shows as text with an edit icon', (tester) async {
      await pump(tester, 'a tenacious fighter');
      expect(find.byKey(WordContextField.textKey), findsOneWidget);
      expect(find.textContaining('a tenacious fighter'), findsOneWidget);
      expect(find.byKey(WordContextField.editKey), findsOneWidget);
      expect(find.byType(DashedAddButton), findsNothing);
      expect(contextField(), findsNothing);

      await tester.tap(find.byKey(WordContextField.editKey));
      await tester.pump();
      expect(contextField(), findsOneWidget);
      expect(tester.widget<TextField>(contextField()).controller!.text,
          'a tenacious fighter');
    });

    testWidgets('no context shows the dashed +add context button',
        (tester) async {
      await pump(tester, '');
      expect(find.byType(DashedAddButton), findsOneWidget);
      expect(find.text('+add context'), findsOneWidget);
      expect(find.byKey(WordContextField.editKey), findsNothing);

      await tester.tap(find.text('+add context'));
      await tester.pump();
      await tester.pump();
      expect(contextField(), findsOneWidget);
      final field = tester.widget<TextField>(contextField());
      expect(field.focusNode!.hasFocus, isTrue);
      expect(field.decoration!.border, isA<OutlineInputBorder>());
    });

    testWidgets('focus loss saves; clearing brings +add context back',
        (tester) async {
      final saved = await pump(tester, '');
      await tester.tap(find.text('+add context'));
      await tester.pump();
      await tester.enterText(contextField(), '  in use  ');
      await tester.tap(find.byKey(const Key('other')));
      await tester.pump();
      expect(saved, ['in use']);
      expect(find.textContaining('in use'), findsOneWidget);
      expect(find.byKey(WordContextField.editKey), findsOneWidget);

      await tester.tap(find.byKey(WordContextField.editKey));
      await tester.pump();
      await tester.enterText(contextField(), '');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(saved, ['in use', '']);
      expect(find.text('+add context'), findsOneWidget);
    });

    testWidgets('the OK tick saves; the button is the context violet',
        (tester) async {
      final saved = await pump(tester, '');
      final button =
          tester.widget<DashedAddButton>(find.byType(DashedAddButton));
      expect(button.color, isNot(AppDecor.classic.addAccent));

      await tester.tap(find.text('+add context'));
      await tester.pump();
      await tester.pump();
      await tester.enterText(contextField(), 'met in a film');
      await tester.tap(find.byKey(WordContextField.okKey));
      await tester.pump();
      expect(saved, ['met in a film']);
      expect(contextField(), findsNothing);
      expect(find.textContaining('met in a film'), findsOneWidget);
    });
  });

  group('on the Words screen', () {
    TestWidgetsFlutterBinding.ensureInitialized();

    setUpAll(() async {
      final saved = HttpOverrides.current;
      HttpOverrides.global = null;
      try {
        await Isar.initializeIsarCore(download: true);
      } finally {
        HttpOverrides.global = saved;
      }
    });

    testWidgets('shows each row context and saves a typed one', (tester) async {
      SharedPreferences.setMockInitialValues({});
      late Directory dir;
      late CollectionStore store;
      await tester.runAsync(() async {
        dir = Directory.systemTemp.createTempSync('word_context_field_test');
        store = await CollectionStore.open(directory: dir.path);
        final collection = WordCollection.create()
          ..words = [
            WordPair(
                word: 'tenacious',
                translation: 'наполегливий',
                context: 'a tenacious fighter',
                contextKind: ContextKind.ai),
            WordPair(word: 'cat', translation: 'кіт'),
          ];
        await seedCollection(store, collection);
        await store.setCurrentCollectionId(collection.collectionId);
      });
      addTearDown(() async {
        await tester.runAsync(() async {
          if (dir.existsSync()) dir.deleteSync(recursive: true);
        });
      });
      final asked = <Map<String, dynamic>>[];
      final container = ProviderContainer(overrides: [
        collectionStoreProvider.overrideWith((ref) async => store),
        learnApiServiceProvider.overrideWithValue(LearnApiService(
            client: MockClient((request) async {
          asked.add({'path': request.url.path, ...jsonDecode(request.body) as Map<String, dynamic>});
          return http.Response(jsonEncode({'sentence': 'She stayed tenacious to the end.'}), 200,
              headers: {'content-type': 'application/json'});
        }))),
      ]);
      await tester.runAsync(() async {
        await container.read(wordsProvider.future);
        container.read(wordDetailModeProvider);
        await container.read(wordDetailModeProvider.notifier).loaded;
      });
      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: WordsScreen()),
      ));
      container
          .read(wordsProvider.notifier)
          .setPairs(List.of(container.read(wordsProvider).value!.words));
      await tester.pump();
      await tester.pump();

      List<WordPair> words() => container.read(wordsProvider).value!.words;

      // Row 0 has a context: text + edit icon. Row 1 has none.
      expect(find.textContaining('a tenacious fighter'), findsOneWidget);
      expect(find.byKey(WordContextField.editKey), findsOneWidget);
      expect(find.byKey(WordContextField.addKey), findsWidgets);

      // Fill row 1's context and submit: saved to the word, shown as text.
      await tester.tap(find.text('+add context').first);
      await tester.pump();
      await tester.pump();
      await tester.enterText(contextField(), 'the cat sat');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(words()[1].context, 'the cat sat');
      expect(words()[1].contextKind, ContextKind.source);
      expect(words()[0].context, 'a tenacious fighter');
      expect(find.textContaining('the cat sat'), findsOneWidget);
      expect(find.byKey(WordContextField.editKey), findsNWidgets(2));

      // Clearing it returns "+add context" and empties the word's context.
      await tester.tap(find.byKey(WordContextField.editKey).at(1));
      await tester.pump();
      await tester.pump();
      await tester.enterText(contextField(), '');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(words()[1].context, '');
      expect(words()[1].contextKind, ContextKind.none);
      expect(find.textContaining('the cat sat'), findsNothing);
      expect(find.byKey(WordContextField.editKey), findsOneWidget);

      // Autofill with AI (owner, 2026-12-01): row 0's sentence is replaced and
      // saved as an AI context; Redo puts the old one back.
      await tester.tap(find.byKey(WordContextField.editKey));
      await tester.pump();
      await tester.pump();
      await tester.tap(find.byKey(WordContextField.aiKey));
      await tester.pump();
      await tester.pump();
      expect(asked.single['path'], '/words/context');
      expect(asked.single['word'], 'tenacious');
      expect(asked.single['translation'], 'наполегливий');
      expect(asked.single['avoid'], 'a tenacious fighter');
      expect(words()[0].context, 'She stayed tenacious to the end.');
      expect(words()[0].contextKind, ContextKind.ai);
      expect(find.byKey(WordContextField.oldKey), findsOneWidget);
      expect(find.textContaining('a tenacious fighter', findRichText: true), findsWidgets);
      await tester.tap(find.byKey(WordContextField.redoKey));
      await tester.pump();
      expect(words()[0].context, 'a tenacious fighter');
      expect(words()[0].contextKind, ContextKind.ai);
      expect(find.byKey(WordContextField.oldKey), findsNothing);

      await tester.pump(const Duration(milliseconds: 1));
      await tester.pumpWidget(const SizedBox());
      container.dispose();
    }, timeout: const Timeout(Duration(seconds: 60)));
  });
}
