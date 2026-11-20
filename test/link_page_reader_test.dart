// words-from-link L3: the Dart side of reading a page's visible main text
// (AC-04, AC-05, AC-08, AC-09, AC-10; ADR-0004, ADR-0005). The injected
// script itself runs only in a real WebView (device check in tasks/L3.md);
// here a fake page view returns saved script outputs.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vocabulary_app/core/link/link_page_reader.dart';
import 'package:flutter_vocabulary_app/core/link/link_page_script.dart';

String fixture(String name) => File('test/fixtures/link/$name').readAsStringSync();

/// A page view that answers the script with [outputs] in turn (the last one
/// repeats) and finishes loading after [finishAfter] (never when null).
class FakePageView implements LinkPageView {
  FakePageView(this.outputs, {this.finishAfter = Duration.zero, this.navigations = const [], this.mainFrameError = false});

  final List<Object?> outputs;
  final Duration? finishAfter;
  final List<({String url, bool mainFrame})> navigations;
  final bool mainFrameError;

  final decisions = <bool>[];
  final scripts = <String>[];
  Uri? opened;
  bool stopped = false;
  int _reads = 0;

  @override
  void open(
    Uri url, {
    required FutureOr<bool> Function(String url, bool isMainFrame) allowNavigation,
    required void Function() onPageFinished,
    required void Function() onMainFrameError,
  }) {
    opened = url;
    () async {
      for (final n in navigations) {
        decisions.add(await allowNavigation(n.url, n.mainFrame));
      }
      if (mainFrameError) {
        onMainFrameError();
        return;
      }
      final after = finishAfter;
      if (after != null) Timer(after, onPageFinished);
    }();
  }

  @override
  Future<Object?> runScript(String script) async {
    scripts.add(script);
    final i = _reads < outputs.length ? _reads : outputs.length - 1;
    _reads++;
    return outputs[i];
  }

  @override
  Widget buildView() => const SizedBox();

  @override
  void stop() => stopped = true;
}

Future<List<InternetAddress>> publicResolver(String host) async => [InternetAddress('93.184.216.34')];

LinkPageReader reader(FakePageView view, {Future<List<InternetAddress>> Function(String host)? resolve}) =>
    LinkPageReader(
      createView: () => view,
      resolve: resolve ?? publicResolver,
      pollEvery: const Duration(milliseconds: 5),
      quietFor: const Duration(milliseconds: 60),
    );

final article = Uri.parse('https://example.com/rivers');

void main() {
  test('the script is the ADR-0004 reader: main block elements, title and JSON', () {
    for (final part in ['article', 'main', 'blockquote', 'FIGCAPTION', 'aria-hidden', 'getComputedStyle', 'innerText', 'JSON.stringify', 'document.title']) {
      expect(linkPageScript, contains(part), reason: part);
    }
  });

  test('an article reads as paragraphs with a cleaned title (AC-04, AC-10)', () async {
    final view = FakePageView([fixture('article.json')]);
    final r = await reader(view).read(article);
    expect(r, isA<LinkPageText>());
    final t = r as LinkPageText;
    expect(t.title, 'How rivers shape valleys | Science Daily');
    expect(t.paragraphs.first, 'How rivers shape valleys');
    expect(t.paragraphs, contains('By Jane Doe, staff writer, reports from the Danube delta this week.'));
    expect(t.paragraphs, contains('Erosion'));
    expect(t.paragraphs.any((p) => p.contains('A photo of the river')), isFalse);
    expect(view.opened, article);
    expect(view.scripts.first, linkPageScript);
    expect(view.stopped, isTrue);
  });

  test('Android returns the JSON as a quoted string; it is read the same', () async {
    final view = FakePageView([jsonEncode(fixture('blog_no_main.json'))]);
    final r = await reader(view).read(article) as LinkPageText;
    expect(r.title, 'My travel blog');
    expect(r.paragraphs, hasLength(4));
    expect(r.paragraphs[2], 'Day two');
  });

  test('an article under a consent overlay reads its text, not the banner (AC-08, AC-09)', () async {
    final r = await reader(FakePageView([fixture('consent_overlay.json')])).read(article) as LinkPageText;
    expect(r.paragraphs, hasLength(6));
    expect(r.paragraphs.any((p) => p.toLowerCase().contains('cookie')), isFalse);
  });

  test('a paywall teaser goes on with what is visible (AC-08)', () async {
    final r = await reader(FakePageView([fixture('paywall_teaser.json')])).read(article);
    expect(r, isA<LinkPageText>());
    expect((r as LinkPageText).paragraphs.last, 'Subscribe to continue reading.');
  });

  test('a wall page alone is a wall (AC-08)', () async {
    final r = await reader(FakePageView([fixture('wall_only.json')])).read(article);
    expect(r, const LinkPageFailure(LinkPageFailureReason.wall));
  });

  test('no blocks is noText (AC-07)', () async {
    final r = await reader(FakePageView([jsonEncode({'title': 'Empty', 'blocks': []})])).read(article);
    expect(r, const LinkPageFailure(LinkPageFailureReason.noText));
  });

  test('garbage from the script is noText', () async {
    final r = await reader(FakePageView([null])).read(article);
    expect(r, const LinkPageFailure(LinkPageFailureReason.noText));
  });

  test('waits while late text keeps growing, then reads the last (AC-09)', () async {
    final full = jsonDecode(fixture('blog_no_main.json')) as Map<String, dynamic>;
    final blocks = full['blocks'] as List;
    String upTo(int n) => jsonEncode({'title': full['title'], 'blocks': blocks.take(n).toList()});
    final view = FakePageView([upTo(0), upTo(1), upTo(2), upTo(4)]);
    final r = await reader(view).read(article) as LinkPageText;
    expect(r.paragraphs, hasLength(4));
    expect(view.scripts.length, greaterThanOrEqualTo(5));
  });

  test('the title falls back to the host', () async {
    final r = await reader(FakePageView([jsonEncode({'title': ' ‎ ', 'blocks': jsonDecode(fixture('blog_no_main.json'))['blocks']})]))
        .read(Uri.parse('https://www.travel.example.org/a')) as LinkPageText;
    expect(r.title, 'www.travel.example.org');
  });

  test('a long title is capped at 80 characters', () async {
    final r = await reader(FakePageView([jsonEncode({'title': 'word ' * 40, 'blocks': jsonDecode(fixture('blog_no_main.json'))['blocks']})]))
        .read(article) as LinkPageText;
    expect(r.title.length, lessThanOrEqualTo(80));
  });

  group('unsafe addresses (AC-05, ADR-0005)', () {
    test('a non-public first address is refused before anything opens', () async {
      final view = FakePageView([fixture('article.json')]);
      final r = await reader(view).read(Uri.parse('http://192.168.1.1/'));
      expect(r, const LinkPageFailure(LinkPageFailureReason.unsafe));
      expect(view.opened, isNull);
    });

    test('a host that resolves to a local address is refused', () async {
      final view = FakePageView([fixture('article.json')]);
      final r = await reader(view, resolve: (_) async => [InternetAddress('10.0.0.5')]).read(article);
      expect(r, const LinkPageFailure(LinkPageFailureReason.unsafe));
      expect(view.opened, isNull);
    });

    test('a main-frame redirect to a local address is prevented and ends unsafe', () async {
      final view = FakePageView([fixture('article.json')],
          finishAfter: null, navigations: [(url: 'http://127.0.0.1:8080/admin', mainFrame: true)]);
      final r = await reader(view).read(article);
      expect(r, const LinkPageFailure(LinkPageFailureReason.unsafe));
      expect(view.decisions, [false]);
      expect(view.stopped, isTrue);
    });

    test('a main-frame navigation whose host resolves locally ends unsafe', () async {
      final view = FakePageView([fixture('article.json')],
          finishAfter: null, navigations: [(url: 'https://evil.example.net/', mainFrame: true)]);
      final r = await reader(view,
              resolve: (h) async => [InternetAddress(h == 'evil.example.net' ? '192.168.0.2' : '93.184.216.34')])
          .read(article);
      expect(r, const LinkPageFailure(LinkPageFailureReason.unsafe));
      expect(view.decisions, [false]);
    });

    test('a public main-frame redirect and sub-frame loads go through', () async {
      final view = FakePageView([fixture('article.json')], navigations: [
        (url: 'https://example.com/rivers?page=1', mainFrame: true),
        (url: 'http://192.168.1.1/frame', mainFrame: false),
      ]);
      final r = await reader(view).read(article);
      expect(r, isA<LinkPageText>());
      expect(view.decisions, [true, true]);
    });

    test('a host that does not resolve cannot be opened', () async {
      final r = await reader(FakePageView([fixture('article.json')]),
          resolve: (_) async => throw const SocketException('no host')).read(article);
      expect(r, const LinkPageFailure(LinkPageFailureReason.cannotOpen));
    });
  });

  test('a main-frame load error cannot be opened', () async {
    final r = await reader(FakePageView([fixture('article.json')], mainFrameError: true)).read(article);
    expect(r, const LinkPageFailure(LinkPageFailureReason.cannotOpen));
  });

  test('a page that does not finish within the budget times out (AC-07)', () async {
    final view = FakePageView([fixture('article.json')], finishAfter: null);
    final r = await reader(view).read(article, budget: const Duration(milliseconds: 50));
    expect(r, const LinkPageFailure(LinkPageFailureReason.timedOut));
    expect(view.stopped, isTrue);
  });

  test('a page whose text has not come when the budget ends times out', () async {
    final empty = jsonEncode({'title': 'x', 'blocks': []});
    final r = await reader(FakePageView([empty])).read(article, budget: const Duration(milliseconds: 30));
    expect(r, const LinkPageFailure(LinkPageFailureReason.timedOut));
  });

  test('cancel stops the page', () async {
    final view = FakePageView([fixture('article.json')], finishAfter: null);
    final cancel = Completer<void>();
    final f = reader(view).read(article, cancel: cancel.future);
    cancel.complete();
    expect(await f, const LinkPageFailure(LinkPageFailureReason.cancelled));
    expect(view.stopped, isTrue);
  });

  test('the host shows the page view while a read runs, and nothing after', () async {
    final view = FakePageView([fixture('article.json')], finishAfter: const Duration(milliseconds: 20));
    final r = reader(view);
    expect(r.view.value, isNull);
    final f = r.read(article);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(r.view.value, isNotNull);
    await f;
    expect(r.view.value, isNull);
  });
}
