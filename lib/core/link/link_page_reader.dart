// Reads a web page's visible main text in a hidden WebView (words-from-link
// L3; AC-04, AC-05, AC-07, AC-08, AC-09; ADR-0004, ADR-0005).
//
// One fresh page view per read. Every main-frame navigation is checked by
// name (isPublicWebAddress) and by resolved address (isPublicIp); sub-frame
// and sub-resource loads go through unchecked (ADR-0005) and their text is
// never read. After the page finishes loading, the script (link_page_script)
// is read every [LinkPageReader.pollEvery] until its text stops growing or
// [LinkPageReader.quietFor] passes, all inside the page budget. Dart then
// applies the paragraph and wall rules (link_rules.dart).

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'link_page_script.dart';
import 'link_rules.dart';

/// What reading a page gave.
sealed class LinkPageRead {
  const LinkPageRead();
}

/// The page's cleaned [title] and its visible main text as [paragraphs];
/// [headings] holds the numbers (1-based) of the heading paragraphs.
class LinkPageText extends LinkPageRead {
  const LinkPageText(this.title, this.paragraphs, {this.headings = const {}});

  final String title;
  final List<String> paragraphs;
  final Set<int> headings;

  @override
  String toString() => 'LinkPageText($title, ${paragraphs.length} paragraphs)';
}

/// Why a page gave no text.
enum LinkPageFailureReason {
  /// The address, a redirect or a later main-frame navigation is not public (AC-05).
  unsafe,

  /// A cookie, sign-in, pay or "checking your browser" wall (AC-08).
  wall,

  /// No readable text (AC-07).
  noText,

  /// The page did not open within the budget (AC-07).
  timedOut,

  /// The host does not resolve or the main page failed to load.
  cannotOpen,

  /// The caller cancelled the read (AC-11).
  cancelled,
}

class LinkPageFailure extends LinkPageRead {
  const LinkPageFailure(this.reason);

  final LinkPageFailureReason reason;

  @override
  bool operator ==(Object other) => other is LinkPageFailure && other.reason == reason;

  @override
  int get hashCode => reason.hashCode;

  @override
  String toString() => 'LinkPageFailure(${reason.name})';
}

/// The page a read runs in. [WebViewLinkPageView] is the real one; tests
/// pass a fake.
abstract class LinkPageView {
  /// Starts loading [url]. [allowNavigation] decides each navigation request
  /// (true: go on); [onPageFinished] may come more than once (redirects);
  /// [onMainFrameError] is a failed main-frame load.
  void open(
    Uri url, {
    required FutureOr<bool> Function(String url, bool isMainFrame) allowNavigation,
    required void Function() onPageFinished,
    required void Function() onMainFrameError,
  });

  /// Runs [script] in the top document and returns its result as the
  /// platform gives it (Android: a JSON-quoted string).
  Future<Object?> runScript(String script);

  /// The page as a widget; it must be in the widget tree to load.
  Widget buildView();

  /// Stops reporting; nothing is called after this.
  void stop();
}

/// Looks a host name up (as [InternetAddress.lookup]).
typedef LinkHostResolver = Future<List<InternetAddress>> Function(String host);

/// The one page budget of a link open (ADR-0004, AC-07).
const linkPageBudget = Duration(seconds: 30);

class LinkPageReader {
  LinkPageReader({
    LinkPageView Function()? createView,
    LinkHostResolver? resolve,
    this.pollEvery = const Duration(milliseconds: 500),
    this.quietFor = const Duration(seconds: 3),
  })  : _createView = createView ?? WebViewLinkPageView.new,
        _resolve = resolve ?? InternetAddress.lookup;

  final LinkPageView Function() _createView;
  final LinkHostResolver _resolve;
  final Duration pollEvery;

  /// Longest wait for late text after the page finished loading (AC-09).
  final Duration quietFor;

  /// The running read's page, for [LinkPageReaderHost]; null between reads.
  final ValueNotifier<Widget?> view = ValueNotifier(null);

  /// Reads [finalUrl] (the address after the probe's redirects) within
  /// [budget] — the rest of the link open's 30 s. Completing [cancel] stops
  /// the read with [LinkPageFailureReason.cancelled].
  Future<LinkPageRead> read(Uri finalUrl, {Duration budget = linkPageBudget, Future<void>? cancel}) async {
    final done = Completer<LinkPageRead>();
    void finish(LinkPageRead r) {
      if (!done.isCompleted) done.complete(r);
    }

    final deadline = Timer(budget, () => finish(const LinkPageFailure(LinkPageFailureReason.timedOut)));
    cancel?.then((_) => finish(const LinkPageFailure(LinkPageFailureReason.cancelled)));

    final first = await _check(finalUrl.toString());
    if (first != null) {
      deadline.cancel();
      finish(first);
      return done.future;
    }
    if (done.isCompleted) {
      deadline.cancel();
      return done.future;
    }

    final page = _createView();
    view.value = page.buildView();
    var loaded = false;
    var polling = false;

    Future<void> poll() async {
      if (polling) return;
      polling = true;
      final quietEnd = DateTime.now().add(quietFor);
      _Script? last;
      while (!done.isCompleted) {
        final now = _parse(await _run(page));
        if (done.isCompleted) break;
        final grew = last == null || now.chars > last.chars;
        if (now.chars > 0 && !grew) {
          finish(_result(now, finalUrl));
          break;
        }
        last = now;
        if (!DateTime.now().isBefore(quietEnd)) {
          finish(_result(now, finalUrl));
          break;
        }
        await Future<void>.delayed(pollEvery);
      }
    }

    page.open(
      finalUrl,
      allowNavigation: (url, isMainFrame) async {
        if (done.isCompleted) return false;
        if (!isMainFrame) return true; // ADR-0005: sub-loads unchecked, never read.
        if (url == 'about:blank') return false;
        final bad = await _check(url);
        if (bad != null) {
          debugPrint('LINK: navigation blocked to ${Uri.tryParse(url)?.host ?? ''}');
          finish(bad.reason == LinkPageFailureReason.cannotOpen
              ? bad
              : const LinkPageFailure(LinkPageFailureReason.unsafe));
          return false;
        }
        return !done.isCompleted;
      },
      onPageFinished: () {
        if (done.isCompleted) return;
        loaded = true;
        poll();
      },
      onMainFrameError: () {
        if (!loaded) finish(const LinkPageFailure(LinkPageFailureReason.cannotOpen));
      },
    );

    final result = await done.future;
    deadline.cancel();
    page.stop();
    view.value = null;
    return result;
  }

  /// Null when [url] is public by name and by every address it resolves to;
  /// else unsafe, or cannotOpen when the name does not resolve.
  Future<LinkPageFailure?> _check(String url) async {
    if (!isPublicWebAddress(url)) return const LinkPageFailure(LinkPageFailureReason.unsafe);
    final host = Uri.parse(url.trim()).host;
    List<InternetAddress> addresses;
    try {
      addresses = await _resolve(host);
    } catch (_) {
      return const LinkPageFailure(LinkPageFailureReason.cannotOpen);
    }
    if (addresses.isEmpty) return const LinkPageFailure(LinkPageFailureReason.cannotOpen);
    for (final a in addresses) {
      if (!isPublicIp(a.rawAddress)) return const LinkPageFailure(LinkPageFailureReason.unsafe);
    }
    return null;
  }

  static Future<Object?> _run(LinkPageView page) async {
    try {
      return await page.runScript(linkPageScript);
    } catch (_) {
      return null;
    }
  }
}

class _Script {
  const _Script(this.title, this.blocks);

  final String title;
  final List<({String text, String tag})> blocks;

  int get chars => blocks.fold(0, (n, b) => n + b.text.length);
}

_Script _parse(Object? raw) {
  if (raw is! String) return const _Script('', []);
  final t = raw.trim();
  try {
    Object? v = jsonDecode(t);
    if (v is String) v = jsonDecode(v); // Android quotes the result.
    if (v is! Map) return const _Script('', []);
    final blocks = <({String text, String tag})>[];
    final list = v['blocks'];
    if (list is List) {
      for (final b in list) {
        if (b is Map && b['text'] is String) {
          blocks.add((text: b['text'] as String, tag: b['tag'] is String ? b['tag'] as String : 'p'));
        }
      }
    }
    return _Script(v['title'] is String ? v['title'] as String : '', blocks);
  } on FormatException {
    return const _Script('', []);
  }
}

LinkPageRead _result(_Script s, Uri url) {
  final (:paragraphs, :headings) = linkParagraphsWithHeadings(s.blocks);
  if (paragraphs.isEmpty) return const LinkPageFailure(LinkPageFailureReason.noText);
  if (looksLikeWall(paragraphs.join('\n'))) return const LinkPageFailure(LinkPageFailureReason.wall);
  return LinkPageText(cleanLinkTitle(s.title, url), paragraphs, headings: headings);
}

final _invisible = RegExp(r'[\u00ad\u061c\u180e\u200b-\u200f\u202a-\u202e\u2060-\u2064\u2066-\u2069\ufeff]');
final _spaces = RegExp(r'\s+');

/// Longest page title shown (AC-04 top bar).
const linkTitleMaxChars = 80;

/// A page [title] as the top bar shows it: invisible and direction marks
/// dropped, white space folded, at most 80 characters; the host when empty.
String cleanLinkTitle(String title, Uri url) {
  var t = title.replaceAll(_invisible, '').replaceAll(_spaces, ' ').trim();
  if (t.isEmpty) return url.host;
  final runes = t.runes.toList();
  if (runes.length > linkTitleMaxChars) t = String.fromCharCodes(runes.take(linkTitleMaxChars)).trimRight();
  return t;
}

/// The real page: a `webview_flutter` WebView with JavaScript on and no
/// JavaScript channel. Cookies are not cleared (owner proxy D5: the store is
/// shared with the Quizlet import). No new windows open (the plugin opens
/// none without a handler, and a `window.open` in the same view is a
/// main-frame navigation, so it is checked); no download is handled; file
/// pages are never navigated to (isPublicWebAddress), and Android's file
/// access is off by default from API 30.
class WebViewLinkPageView implements LinkPageView {
  final WebViewController _web = WebViewController();
  bool _stopped = false;

  // iOS reports its own cancelled loads (a refused redirect, a load
  // replacing the current one) as errors, as for Quizlet.
  static const _cancelledCodes = {-999, 102};

  @override
  void open(
    Uri url, {
    required FutureOr<bool> Function(String url, bool isMainFrame) allowNavigation,
    required void Function() onPageFinished,
    required void Function() onMainFrameError,
  }) {
    _web
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(NavigationDelegate(
        onNavigationRequest: (request) async {
          if (_stopped) return NavigationDecision.prevent;
          return await allowNavigation(request.url, request.isMainFrame)
              ? NavigationDecision.navigate
              : NavigationDecision.prevent;
        },
        onPageFinished: (_) {
          if (!_stopped) onPageFinished();
        },
        onWebResourceError: (error) {
          if (_stopped || error.isForMainFrame == false) return;
          if (_cancelledCodes.contains(error.errorCode)) return;
          onMainFrameError();
        },
      ))
      ..loadRequest(url);
  }

  @override
  Future<Object?> runScript(String script) => _web.runJavaScriptReturningResult(script);

  @override
  Widget buildView() => WebViewWidget(controller: _web);

  @override
  void stop() {
    if (_stopped) return;
    _stopped = true;
    _web.loadRequest(Uri.parse('about:blank')).catchError((_) {});
  }
}

/// Keeps the running read's page in the widget tree, where Android and iOS
/// need it to load and lay out: laid out at a phone-sized [pageSize] so the
/// page's own layout and visibility rules hold, painted into a 1×1 clip so
/// the learner never sees it. The Opening link… dialog embeds it.
class LinkPageReaderHost extends StatelessWidget {
  const LinkPageReaderHost({super.key, required this.reader, this.pageSize = const Size(390, 844)});

  final LinkPageReader reader;
  final Size pageSize;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Widget?>(
        valueListenable: reader.view,
        builder: (context, page, _) => SizedBox(
          width: 1,
          height: 1,
          child: page == null
              ? null
              : ExcludeSemantics(
                  child: IgnorePointer(
                    child: ClipRect(
                      child: OverflowBox(
                        alignment: Alignment.topLeft,
                        minWidth: pageSize.width,
                        maxWidth: pageSize.width,
                        minHeight: pageSize.height,
                        maxHeight: pageSize.height,
                        child: page,
                      ),
                    ),
                  ),
                ),
        ),
      );
}
