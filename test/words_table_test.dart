import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_vocabulary_app/core/models/film_dialogue.dart';
import 'package:flutter_vocabulary_app/core/models/offered_ai.dart';
import 'package:flutter_vocabulary_app/core/models/word_collection.dart';
import 'package:flutter_vocabulary_app/core/models/session_source.dart';
import 'package:flutter_vocabulary_app/core/models/word_pair.dart';
import 'package:flutter_vocabulary_app/core/providers.dart';
import 'package:flutter_vocabulary_app/core/services/collection_publish_service.dart';
import 'package:flutter_vocabulary_app/core/services/source_photo_store.dart';
import 'package:flutter_vocabulary_app/features/words/words_notifier.dart';
import 'package:flutter_vocabulary_app/features/words_settings/words_settings_screen.dart';
import 'package:flutter_vocabulary_app/features/words_table/words_table_screen.dart';

/// definition-mode T14: the words table lists every filled row and shows the
/// columns the word detail mode shows (spec AC-12, AC-14).
void main() {
  final collection = WordCollection.create()
    ..words = [
      WordPair(word: 'claim', translation: 'заява', definition: 'to ask for'),
      WordPair(word: 'gated', definition: 'having a gate'),
      WordPair(word: 'curse', translation: 'прокляття'),
      WordPair(word: 'orphan'),
    ];

  Future<void> pumpTable(WidgetTester tester, WordDetailMode mode,
      {CollectionPublishService? publisher, WordCollection? shown}) async {
    final table = shown ?? collection;
    SharedPreferences.setMockInitialValues({'word_detail_mode': mode.name});
    // The thumbnails read from a throwaway folder, not the platform's.
    final photoDir = Directory.systemTemp.createTempSync('words_table_test');
    addTearDown(() => photoDir.deleteSync(recursive: true));
    final container = ProviderContainer(overrides: [
      collectionByIdProvider(table.collectionId).overrideWith((ref) async => table),
      sourcePhotoStoreProvider
          .overrideWithValue(SourcePhotoStore(directory: photoDir.path)),
      if (publisher != null)
        collectionPublishServiceProvider.overrideWithValue(publisher),
      // The Words settings, where "Include photos (N)" is (words-photo-panel).
      offeredAisProvider.overrideWith((ref) async => const OfferedAiList(
          pricesAsOf: '2026-10-16',
          defaults: AiChoice(story: 's', prompt: 's', picture: 'p'),
          models: [])),
      storyRunsProvider.overrideWith((ref) => Stream.value(const [])),
    ]);
    addTearDown(container.dispose);
    await tester.runAsync(() async {
      container.read(wordDetailModeProvider);
      await container.read(wordDetailModeProvider.notifier).loaded;
      await container.read(collectionByIdProvider(table.collectionId).future);
    });
    // The table and its settings, under the app's paths, so the Settings
    // button opens the Words settings with the collection's id.
    final router = GoRouter(
      initialLocation: '/words/table?collection-id=${table.collectionId}',
      routes: [
        GoRoute(
          path: '/words/table',
          builder: (context, state) => WordsTableScreen(
              collectionId: state.uri.queryParameters['collection-id']),
          routes: [
            GoRoute(
              path: 'settings',
              builder: (context, state) => WordsSettingsScreen(
                  collectionId: state.uri.queryParameters['collection-id']),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(routerConfig: router),
    ));
    await tester.pump();
  }

  List<String> headers(WidgetTester tester) => tester
      .widget<DataTable>(find.byType(DataTable))
      .columns
      .map((c) => ((c.label as Text).data)!)
      .toList();

  testWidgets('translation mode: word + translation, every filled row',
      (tester) async {
    await pumpTable(tester, WordDetailMode.translation);
    expect(headers(tester), ['#', 'Word', 'Translation']);
    expect(find.text('gated'), findsOneWidget); // definition-only row listed
    expect(find.text('orphan'), findsNothing); // a bare word is not filled
    expect(find.text('to ask for'), findsNothing);
  });

  testWidgets('definition mode: word + definition', (tester) async {
    await pumpTable(tester, WordDetailMode.definition);
    expect(headers(tester), ['#', 'Word', 'Definition']);
    expect(find.text('having a gate'), findsOneWidget);
    expect(find.text('заява'), findsNothing);
    expect(find.text('curse'), findsOneWidget); // translation-only row listed
  });

  testWidgets('both: all three columns', (tester) async {
    await pumpTable(tester, WordDetailMode.both);
    expect(headers(tester), ['#', 'Word', 'Translation', 'Definition']);
    expect(find.text('заява'), findsOneWidget);
    expect(find.text('to ask for'), findsOneWidget);
  });

  testWidgets('no How good I know it column on the Words table screen',
      (tester) async {
    await pumpTable(tester, WordDetailMode.both);
    expect(headers(tester), isNot(contains('How good I know it')));
    expect(find.text('How good I know it'), findsNothing);
  });

  testWidgets('the Share button stops spinning once the link dialog is up',
      (tester) async {
    await pumpTable(tester, WordDetailMode.translation,
        publisher: _FakePublisher());
    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Share link'));
    // The clipboard write goes through a platform channel: let it answer.
    await tester
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Link ready'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  // good-looking-web T19: the "include photos (N)" switch (in the Words
  // settings since words-photo-panel), and
  // the sheet's warning: the 30-day photo note and the republish warning
  // (AC-23, AC-24, ADR-0008).
  SessionSource photo(String id, int minute) => SessionSource()
    ..id = id
    ..fileName = '$id.jpg'
    ..takenAt = DateTime(2026, 9, 20, 10, minute);

  WordCollection withPhotos() => WordCollection.create()
    ..words = [
      WordPair(word: 'claim', translation: 'заява', sourceId: 'p1'),
      WordPair(word: 'curse', translation: 'прокляття', sourceId: 'p2'),
      WordPair(word: 'gated', translation: 'з воротами', sourceId: 'p2'),
      WordPair(word: 'typed', translation: 'надрукований'),
      // A photo whose only row is blank is not counted.
      WordPair(sourceId: 'p3'),
    ]
    ..sources = [
      photo('p1', 1),
      photo('p2', 2),
      photo('p3', 3),
      photo('p4', 4)
    ];

  Future<void> openSheet(WidgetTester tester) async {
    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();
  }

  Future<void> tapShareLink(WidgetTester tester) async {
    await tester.tap(find.text('Share link'));
    await tester
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  const photosNote =
      'Included photos are visible to anyone with the link for 30 days.';
  const republishNote = 'This list was shared before. Sharing it again '
      'replaces the edits made on the shared page.';

  WordCollection sharedBefore() => withPhotos()
    ..publishedId = 'old'
    ..editToken = 'token';

  /// Opens the Words settings from the Settings button (words-photo-panel).
  Future<void> openSettings(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Words settings'), findsOneWidget);
  }

  Future<void> back(WidgetTester tester) async {
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Words settings'), findsNothing);
  }

  /// "Include photos (N)" is in the Words settings now: switched off there,
  /// and back on the Words screen.
  Future<void> switchPhotosOff(WidgetTester tester) async {
    await openSettings(tester);
    await tester.tap(find.byType(Switch));
    await tester.pump();
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    await back(tester);
  }

  testWidgets(
      'photos with a linked row: the switch, on, with N, is in the Words '
      'settings, not above the table (words-photo-panel)', (tester) async {
    await pumpTable(tester, WordDetailMode.translation, shown: withPhotos());
    expect(find.textContaining('Include photos'), findsNothing);
    expect(find.byType(Switch), findsNothing);
    await openSettings(tester);
    expect(find.text('Include photos (2)'), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    // At the top of the settings, above the AI choices.
    expect(tester.getTopLeft(find.byType(Switch)).dy,
        lessThan(tester.getTopLeft(find.text('Story writer')).dy));
    await back(tester);
    await openSheet(tester);
    expect(find.text('Share file'), findsOneWidget); // file option unchanged
    expect(find.byType(Switch), findsNothing); // not in the sheet
  });

  testWidgets('the switch keeps its value between visits to the settings',
      (tester) async {
    await pumpTable(tester, WordDetailMode.translation, shown: withPhotos());
    await switchPhotosOff(tester);
    await openSettings(tester);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    await tester.tap(find.byType(Switch));
    await tester.pump();
    await back(tester);
    await openSettings(tester);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
  });

  // import-from-quizlet AC-15: the switch counts photos only; a set with a
  // linked row is always published, without asking.
  SessionSource set(String id) => SessionSource()
    ..id = 'quizlet-$id'
    ..kind = SourceKind.set
    ..name = 'Set $id'
    ..url = 'https://quizlet.com/$id/set-$id/'
    ..takenAt = DateTime(2026, 9, 20, 11);

  WordCollection withPhotosAndSet() => withPhotos()
    ..words = [
      ...withPhotos().words,
      WordPair(word: 'tide', translation: 'приплив', sourceId: 'quizlet-1'),
    ]
    // quizlet-2 has no word row left: not counted, not published.
    ..sources = [...withPhotos().sources, set('1'), set('2')];

  testWidgets('two photos and a set: "Include photos (2)", all sent',
      (tester) async {
    final publisher = _FakePublisher();
    await pumpTable(tester, WordDetailMode.translation,
        publisher: publisher, shown: withPhotosAndSet());
    await openSettings(tester);
    expect(find.text('Include photos (2)'), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    await back(tester);
    await openSheet(tester);
    expect(find.text(photosNote), findsOneWidget);
    await tapShareLink(tester);
    expect(publisher.sentSources!.map((p) => p.id),
        ['p1', 'p2', 'p3', 'p4', 'quizlet-1', 'quizlet-2']);
  });

  testWidgets('the session\'s dialogues go with the link (get-words-from-subtitles-improvment T23)',
      (tester) async {
    final publisher = _FakePublisher();
    final shown = withPhotosAndSet()
      ..dialogues = [
        FilmDialogue()
          ..id = 'd1'
          ..lines = ['A line.']
          ..wordRowIds = ['r1'],
      ];
    await pumpTable(tester, WordDetailMode.translation,
        publisher: publisher, shown: shown);
    await openSheet(tester);
    await tapShareLink(tester);
    expect(publisher.sentDialogues!.map((d) => d.id), ['d1']);
  });

  testWidgets(
      'the share sheet says the name, the description and the sentences are public (clone-shared-collection SCR-13)',
      (tester) async {
    final publisher = _FakePublisher();
    final shown = withPhotosAndSet()
      ..description = 'From the film night'
      ..originalPageId = 'orig-page';
    await pumpTable(tester, WordDetailMode.translation,
        publisher: publisher, shown: shown);
    await openSheet(tester);
    expect(find.textContaining('its description and the example sentences'),
        findsOneWidget);
    await tapShareLink(tester);
    expect(publisher.sentDescription, 'From the film night');
  });

  testWidgets('photos off: the sets are still sent', (tester) async {
    final publisher = _FakePublisher();
    await pumpTable(tester, WordDetailMode.translation,
        publisher: publisher, shown: withPhotosAndSet());
    await switchPhotosOff(tester);
    await openSheet(tester);
    await tapShareLink(tester);
    expect(publisher.sentSources!.map((p) => p.id), ['quizlet-1', 'quizlet-2']);
  });

  testWidgets('a set alone: no switch, no note, the set is sent',
      (tester) async {
    final publisher = _FakePublisher();
    final shown = WordCollection.create()
      ..words = [
        WordPair(word: 'tide', translation: 'приплив', sourceId: 'quizlet-1'),
      ]
      ..sources = [set('1')];
    await pumpTable(tester, WordDetailMode.translation,
        publisher: publisher, shown: shown);
    await openSettings(tester);
    expect(find.byType(Switch), findsNothing);
    await back(tester);
    await openSheet(tester);
    expect(find.textContaining('30 days'), findsNothing);
    await tapShareLink(tester);
    expect(publisher.sentSources!.map((p) => p.id), ['quizlet-1']);
  });

  testWidgets('no source photos: no switch and no note', (tester) async {
    await pumpTable(tester, WordDetailMode.translation);
    await openSettings(tester);
    expect(find.byType(Switch), findsNothing);
    expect(find.textContaining('Include photos'), findsNothing);
    await back(tester);
    await openSheet(tester);
    expect(find.text('Share file'), findsOneWidget);
    expect(find.text('Share link'), findsOneWidget);
    expect(find.textContaining('30 days'), findsNothing);
  });

  testWidgets('Share file offers the five formats, Anki first',
      (tester) async {
    await pumpTable(tester, WordDetailMode.translation);
    await openSheet(tester);
    expect(find.text('Anki, CSV, PDF, Quizlet or word list'), findsOneWidget);
    await tester.tap(find.text('Share file'));
    await tester.pumpAndSettle();
    final titles = [
      for (final tile in tester.widgetList<ListTile>(find.byType(ListTile)))
        if (tile.title case Text(:final data?)) data,
    ];
    expect(titles, ['Anki', 'CSV', 'PDF', 'Quizlet', 'Word list']);
    expect(find.text('Text file for AnkiDroid'), findsOneWidget);
  });

  testWidgets('photos only on blank rows count as none: no switch',
      (tester) async {
    final shown = WordCollection.create()
      ..words = [
        WordPair(word: 'claim', translation: 'заява'),
        WordPair(sourceId: 'p1'),
      ]
      ..sources = [photo('p1', 1)];
    await pumpTable(tester, WordDetailMode.translation, shown: shown);
    await openSettings(tester);
    expect(find.byType(Switch), findsNothing);
    await back(tester);
    await openSheet(tester);
    expect(find.textContaining('30 days'), findsNothing);
  });

  testWidgets('switch on publishes the session photos', (tester) async {
    final publisher = _FakePublisher();
    final shown = withPhotos();
    await pumpTable(tester, WordDetailMode.translation,
        publisher: publisher, shown: shown);
    await openSheet(tester);
    await tapShareLink(tester);
    expect(find.text('Link ready'), findsOneWidget);
    expect(publisher.sentSources!.map((p) => p.id), ['p1', 'p2', 'p3', 'p4']);
  });

  testWidgets('switch off publishes no photos (AC-24)', (tester) async {
    final publisher = _FakePublisher();
    await pumpTable(tester, WordDetailMode.translation,
        publisher: publisher, shown: withPhotos());
    await switchPhotosOff(tester);
    await openSheet(tester);
    await tapShareLink(tester);
    expect(find.text('Link ready'), findsOneWidget);
    expect(publisher.sentSources, isEmpty);
  });

  testWidgets('never shared, photos on: the sheet shows only the photo note',
      (tester) async {
    await pumpTable(tester, WordDetailMode.translation, shown: withPhotos());
    await openSheet(tester);
    expect(find.text(photosNote), findsOneWidget);
    expect(find.textContaining('shared before'), findsNothing);
  });

  testWidgets('never shared, photos off: no warning at all', (tester) async {
    await pumpTable(tester, WordDetailMode.translation, shown: withPhotos());
    await switchPhotosOff(tester);
    await openSheet(tester);
    expect(find.textContaining('30 days'), findsNothing);
    expect(find.textContaining('shared before'), findsNothing);
  });

  testWidgets('shared before, photos on: the longer warning', (tester) async {
    await pumpTable(tester, WordDetailMode.translation, shown: sharedBefore());
    await openSheet(tester);
    expect(find.text('$republishNote $photosNote'), findsOneWidget);
  });

  testWidgets('shared before, photos off: the republish warning only',
      (tester) async {
    await pumpTable(tester, WordDetailMode.translation, shown: sharedBefore());
    await switchPhotosOff(tester);
    await openSheet(tester);
    expect(find.text(republishNote), findsOneWidget);
    expect(find.textContaining('30 days'), findsNothing);
  });

  // collections-screen T24: the sheet warns that the name is public, and
  // Share link sends it as the page's title (AC-29, AC-31).
  testWidgets('the sheet says the collection\'s name is public', (tester) async {
    final named = WordCollection.create()
      ..name = 'Speaking club 12'
      ..words = [WordPair(word: 'get over', translation: 'подолати')];
    await pumpTable(tester, WordDetailMode.translation, shown: named);
    await openSheet(tester);
    expect(
        find.text('The collection\'s name, "Speaking club 12", its description '
            'and the example sentences are visible to anyone with the link.'),
        findsOneWidget);
    expect(find.text('Share file'), findsOneWidget);
    expect(find.text('Share link'), findsOneWidget);
  });

  testWidgets('a collection not yet named warns with its default name',
      (tester) async {
    final unnamed = WordCollection.create()
      ..updatedAt = DateTime(2026, 10, 16, 14, 30)
      ..words = [WordPair(word: 'cup', translation: 'чашка')];
    await pumpTable(tester, WordDetailMode.translation, shown: unnamed);
    await openSheet(tester);
    expect(find.textContaining('"16.10.2026 14:30"'), findsOneWidget);
  });

  testWidgets('Share link sends the name as the title', (tester) async {
    final publisher = _FakePublisher();
    final named = WordCollection.create()
      ..name = 'Speaking club 12'
      ..words = [WordPair(word: 'get over', translation: 'подолати')];
    await pumpTable(tester, WordDetailMode.translation,
        publisher: publisher, shown: named);
    await openSheet(tester);
    await tapShareLink(tester);
    expect(publisher.sentTitle, 'Speaking club 12');
  });

  testWidgets('tapping the photo stack opens the viewer; swipe and close',
      (tester) async {
    await pumpTable(tester, WordDetailMode.translation, shown: withPhotos());
    await openSettings(tester);
    await tester.tap(find.bySemanticsLabel('Show photos'));
    await tester.pumpAndSettle();
    // Only the photos with a linked row, as the switch counts them.
    expect(find.text('1 of 2'), findsOneWidget);
    await tester.fling(find.byType(PageView), const Offset(-400, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('2 of 2'), findsOneWidget);
    await tester.tap(find.byTooltip('Previous photo'));
    await tester.pumpAndSettle();
    expect(find.text('1 of 2'), findsOneWidget);
    await tester.tap(find.byTooltip('Close the photos'));
    await tester.pumpAndSettle();
    expect(find.byType(PageView), findsNothing);
    // The switch was not toggled by the tap on its icon.
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
  });

  testWidgets('the link in the dialog is a tappable link', (tester) async {
    await pumpTable(tester, WordDetailMode.translation,
        publisher: _FakePublisher());
    await openSheet(tester);
    await tapShareLink(tester);
    final link = find.text('https://example.test/s/id');
    expect(link, findsOneWidget);
    expect(find.ancestor(of: link, matching: find.byType(InkWell)),
        findsOneWidget);
  });

  // edit-session-from-history T4 (AC-01..AC-04, AC-06, AC-08): the red Edit
  // button and its question on a History session's words screen.
  group('Edit button', () {
    late WordCollection current;
    late WordCollection past;
    late _FakeWords input;
    late GoRouter router;

    Future<void> pumpHistoryTable(WidgetTester tester, String? shownId,
        {bool pastExists = true}) async {
      SharedPreferences.setMockInitialValues({});
      current = WordCollection.create()
        ..words = [WordPair(word: 'coffee', translation: 'кава')];
      past = WordCollection.create()
        ..words = [
          WordPair(word: 'tea', translation: 'чай'),
          WordPair(word: 'milk', translation: 'молоко'),
        ];
      input = _FakeWords(current, {
        current.collectionId: current,
        if (pastExists) past.collectionId: past,
      });
      final container = ProviderContainer(overrides: [
        wordsProvider.overrideWith(() => input),
        collectionByIdProvider(past.collectionId).overrideWith((ref) async => past),
        collectionByIdProvider(current.collectionId)
            .overrideWith((ref) async => current),
      ]);
      addTearDown(container.dispose);
      await tester.runAsync(() async {
        await container.read(wordDetailModeProvider.notifier).loaded;
        await container.read(wordsProvider.future);
        await container.read(collectionByIdProvider(past.collectionId).future);
        await container.read(collectionByIdProvider(current.collectionId).future);
      });
      router = GoRouter(
        initialLocation: shownId == null
            ? '/words/table'
            : '/words/table?sessionId=${shownId == 'past' ? past.collectionId : current.collectionId}',
        routes: [
          GoRoute(
            path: '/words',
            builder: (context, state) => const _MainStub(),
            routes: [
              GoRoute(
                path: 'table',
                builder: (context, state) => WordsTableScreen(
                    collectionId: state.uri.queryParameters['sessionId']),
              ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ));
      await tester.pumpAndSettle();
    }

    Finder editButton() => find.widgetWithIcon(FloatingActionButton, Icons.edit);

    Future<void> askAndAnswer(WidgetTester tester, String answer) async {
      await tester.tap(editButton());
      await tester.pumpAndSettle();
      expect(find.text('Do you want to edit this list of words?'),
          findsOneWidget);
      await tester.tap(find.text(answer));
      await tester.pumpAndSettle();
    }

    testWidgets('a past session shows a round red Edit button',
        (tester) async {
      await pumpHistoryTable(tester, 'past');
      expect(editButton(), findsOneWidget);
      final fab = tester.widget<FloatingActionButton>(editButton());
      expect(fab.backgroundColor, Colors.red);
      expect(fab.tooltip, 'Edit');
    });

    testWidgets('no button for the current session', (tester) async {
      await pumpHistoryTable(tester, 'current');
      expect(editButton(), findsNothing);
    });

    testWidgets('no button without a sessionId', (tester) async {
      await pumpHistoryTable(tester, null);
      expect(editButton(), findsNothing);
    });

    testWidgets('No closes the question and changes nothing', (tester) async {
      await pumpHistoryTable(tester, 'past');
      await askAndAnswer(tester, 'No');

      expect(find.text('Do you want to edit this list of words?'),
          findsNothing);
      expect(find.byType(WordsTableScreen), findsOneWidget);
      expect(input.switchedTo, isEmpty);
      expect(find.text('tea'), findsOneWidget);
    });

    testWidgets('Yes opens the main screen on the picked words',
        (tester) async {
      await pumpHistoryTable(tester, 'past');
      await askAndAnswer(tester, 'Yes');

      expect(input.switchedTo, [past.collectionId]);
      expect(find.byType(WordsTableScreen), findsNothing);
      expect(find.text('main: tea, milk'), findsOneWidget);
      expect(router.canPop(), isFalse,
          reason: 'Back leaves the app, never back to History');
    });

    testWidgets('a session that is gone: a message, and it stays',
        (tester) async {
      await pumpHistoryTable(tester, 'past', pastExists: false);
      await askAndAnswer(tester, 'Yes');

      expect(find.text("This collection can't be opened for editing"),
          findsOneWidget);
      expect(find.byType(WordsTableScreen), findsOneWidget);
      expect(find.byType(_MainStub), findsNothing);
    });
  });
}

/// Stands in for the main screen: shows the notifier's words.
class _MainStub extends ConsumerWidget {
  const _MainStub();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = ref.watch(wordsProvider).value?.words ??
        const <WordPair>[];
    return Scaffold(
      body: Text('main: ${words.map((w) => w.word).join(', ')}'),
    );
  }
}

/// The notifier without Isar: a map of sessions, and a log of switches.
class _FakeWords extends WordsNotifier {
  _FakeWords(this._current, this._collections);

  final WordCollection _current;
  final Map<String, WordCollection> _collections;
  final List<String> switchedTo = [];

  @override
  Future<WordCollection> build() async => _current;

  @override
  Future<bool> switchTo(String collectionId) async {
    final picked = _collections[collectionId];
    if (picked == null) return false;
    switchedTo.add(collectionId);
    state = AsyncData(picked);
    return true;
  }
}


class _FakePublisher extends CollectionPublishService {
  /// The photos the last publish was asked to include.
  List<SessionSource>? sentSources;

  /// The film dialogues the last publish was given.
  List<FilmDialogue>? sentDialogues;

  /// The title the last publish was given (collections-screen T24).
  String? sentTitle;

  /// The description the last publish was given.
  String? sentDescription;

  @override
  Future<PublishedCollection> publish(List<WordPair> pairs,
      {WordDetailMode detail = WordDetailMode.translation,
      List<SessionSource> sources = const [],
      String? publishedId,
      String? editToken,
      List<FilmDialogue> dialogues = const [],
      String? title,
      String? description,
      List<String> originTags = const [],
      List<String> topicTags = const []}) async {
    sentDescription = description;
    sentSources = sources;
    sentTitle = title;
    sentDialogues = dialogues;
    return PublishedCollection(id: 'id', url: 'https://example.test/s/id');
  }
}
