import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_theme.dart';
import '../../core/models/tag_kind.dart';
import '../../core/models/session_source.dart';
import '../../core/models/word_pair.dart';
import '../../core/providers.dart';
import '../words/photo_panel/photo_preview.dart';
import '../words/photo_panel/photos_with_words.dart';
import '../words/photo_panel/source_hero.dart';
import '../words/photo_panel/source_tile.dart';
import '../words/widgets/word_row_morph.dart';
import '../words/words_notifier.dart';
import '../words/words_screen.dart' show showSourceWordsDialog;
import '../../router/routes.dart';
import 'pdf_source_viewer.dart';
import 'photo_viewer_screen.dart';
import '../../core/models/effective_tags.dart';
import '../tags/typed_tag_field.dart';
import '../tags/tag_suggestions.dart';

/// Notes (owner, 2026-10-15): opened from the half-open photo panel's expand
/// control. One pager per source the panel lists, in the panel's order. Each
/// pager starts on the source's picture; to the right are its words, one
/// line each as on the main screen with the panel open; to the left its
/// note — a title, a description, links and tags, kept with the session
/// (notes-editing, owner 2026-10-15). Above the list are the session's own
/// tags. Tapping the picture opens it full screen, and a pinch zooms it in
/// place; a PDF source's picture opens the PDF itself in a plain viewer
/// (words-from-pdf AC-27, owner 2026-11-20) — a PDF found by link is
/// downloaded again for it — and a web-page source's tile opens the page in
/// the browser (words-from-link AC-14); tapping the words
/// opens them as on the main screen.
class NotesScreen extends ConsumerStatefulWidget {
  const NotesScreen(
      {super.key,
      this.selectedId,
      this.preview = false,
      this.openPdf = showPdfSourceViewer,
      this.openLink = openLinkInBrowser});

  /// The source selected in the panel; the list starts with it in view.
  final String? selectedId;

  /// Drawn inside the photo panel while a drag widens it into Notes: the
  /// same page, with the back arrow the pushed page will have.
  final bool preview;

  /// Opens a PDF source's file, or downloads a link PDF again
  /// ([showPdfSourceViewer]); a fake in tests.
  final PdfSourceViewerOpen openPdf;

  /// Opens a web-page source's link; a fake in tests.
  final LinkOpen openLink;

  static Key itemKey(String id) => ValueKey('notes-item-$id');
  static Key pagerKey(String id) => ValueKey('notes-pager-$id');
  static Key pictureKey(String id) => ValueKey('notes-picture-$id');
  static Key wordsKey(String id) => ValueKey('notes-words-$id');
  static const titleKey = Key('notes-title');
  static const descriptionKey = Key('notes-description');

  /// The first link field; [linkFieldKey] names each.
  static const linkKey = Key('notes-link');
  static Key linkFieldKey(int i) =>
      i == 0 ? linkKey : ValueKey('notes-link-$i');
  static const addLinkKey = Key('notes-add-link');
  static const tagFieldKey = Key('notes-tag-field');
  static const originTagFieldKey = Key('notes-origin-tag-field');
  static const collectionOriginTagFieldKey =
      Key('notes-collection-origin-tag-field');
  static const collectionTagFieldKey = Key('notes-session-tag-field');

  /// One item's height, its title and spacing included.
  static const itemExtent = 300.0;

  @override
  ConsumerState<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends ConsumerState<NotesScreen> {
  ScrollController? _scroll;

  /// The item in the middle of the list: only its picture flies as a hero,
  /// so pictures built out of view do not fly off past the top bar.
  final _heroIndex = ValueNotifier<int>(0);
  double _viewport = 0;
  int _count = 0;

  /// A picture is being pinched or is zoomed in: the list stands still.
  bool _zooming = false;

  @override
  void dispose() {
    _scroll?.dispose();
    _heroIndex.dispose();
    super.dispose();
  }

  /// After a scroll, the item showing the most of itself; on a tie the one
  /// that flies now keeps it.
  void _followScroll() {
    const extent = NotesScreen.itemExtent;
    final offset = _scroll!.offset;
    var best = _heroIndex.value;
    double shown(int i) => (math.min(offset + _viewport, (i + 1) * extent) -
            math.max(offset, i * extent))
        .clamp(0.0, extent);
    var most = shown(best);
    for (var i = (offset ~/ extent).clamp(0, _count);
        i < _count && i * extent < offset + _viewport;
        i++) {
      if (shown(i) > most) {
        most = shown(i);
        best = i;
      }
    }
    _heroIndex.value = best;
  }

  @override
  Widget build(BuildContext context) {
    final sources = ref.watch(sourcesWithWordsProvider);
    final words = ref.watch(wordsProvider).value?.words ??
        const <WordPair>[];
    final mode = ref.watch(wordDetailModeProvider);
    final preloader = ref.watch(photoPreloaderProvider);
    final current = ref.watch(wordsProvider).value;
    final collectionTags = current == null
        ? (origin: const <String>[], topic: const <String>[])
        : effectiveTagsOf(current);
    final notifier = ref.read(wordsProvider.notifier);
    return Scaffold(
      backgroundColor: AppDecor.of(context).paper,
      appBar: AppBar(
        leading: widget.preview ? BackButton(onPressed: () {}) : null,
        title: const Text('Notes'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The whole session's tags (notes-editing).
          Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            decoration: BoxDecoration(
              color: AppDecor.of(context).panel,
              border: Border(
                  bottom: BorderSide(color: AppDecor.of(context).panelBorder)),
            ),
            child: _typedTagFields(
              ref,
              origin: collectionTags.origin,
              topic: collectionTags.topic,
              originKey: NotesScreen.collectionOriginTagFieldKey,
              topicKey: NotesScreen.collectionTagFieldKey,
              onChanged: (kind, tags) => notifier.setCollectionTags(kind, tags),
            ),
          ),
          Expanded(
            child: sources.isEmpty
                ? Center(
                    child: Text(
                      'No photos yet',
                      style: TextStyle(
                          fontSize: 18, color: AppDecor.of(context).muted),
                    ),
                  )
                : LayoutBuilder(builder: (context, box) {
                    // Starts with the selected source in view, within the
                    // list's extent, so the hero lands where the item stays.
                    final at = sources
                        .indexWhere((s) => s.source.id == widget.selectedId);
                    final end =
                        sources.length * NotesScreen.itemExtent - box.maxHeight;
                    _viewport = box.maxHeight;
                    _count = sources.length;
                    if (_scroll == null) {
                      _scroll = ScrollController(
                        initialScrollOffset:
                            (NotesScreen.itemExtent * (at < 0 ? 0 : at))
                                .clamp(0.0, end < 0 ? 0.0 : end),
                      )..addListener(_followScroll);
                      // The selected source flies in, wherever the list's
                      // end puts it.
                      _heroIndex.value = at < 0 ? 0 : at;
                    }
                    return ListView.builder(
                      controller: _scroll,
                      physics: _zooming
                          ? const NeverScrollableScrollPhysics()
                          : null,
                      itemExtent: NotesScreen.itemExtent,
                      itemCount: sources.length,
                      itemBuilder: (context, i) => _NoteItem(
                        key: NotesScreen.itemKey(sources[i].source.id),
                        item: sources[i],
                        title: _title(sources, i),
                        preloader: preloader,
                        index: i,
                        heroIndex: _heroIndex,
                        interactive: !widget.preview,
                        openPdf: widget.openPdf,
                        openLink: widget.openLink,
                        onZooming: (zooming) {
                          if (zooming != _zooming) {
                            setState(() => _zooming = zooming);
                          }
                        },
                        lines: [
                          for (final r in sources[i].rows)
                            if (r < words.length)
                              (
                                index: r,
                                word: words[r].word,
                                detail: compactDetail(
                                  mode: mode,
                                  translation: words[r].translation,
                                  definition: words[r].definition,
                                ),
                              ),
                        ],
                      ),
                    );
                  }),
          ),
        ],
      ),
    );
  }

  /// The note's title when it has one; otherwise a photo is counted among
  /// the photos, and a set or a film is named.
  static String _title(List<SourceWithWords> sources, int i) {
    final source = sources[i].source;
    final title = source.title?.trim() ?? '';
    if (title.isNotEmpty) return title;
    if (source.kind != SourceKind.photo) return source.name ?? '';
    final n = sources.take(i + 1).where((s) => s.isPhoto).length;
    return 'Photo $n';
  }
}

/// Opens a web page's address outside the app.
typedef LinkOpen = Future<void> Function(Uri url);

/// Opens [url] in the browser app (words-from-link AC-14). Never throws.
Future<void> openLinkInBrowser(Uri url,
    {Future<bool> Function(Uri url, {LaunchMode mode}) launch =
        launchUrl}) async {
  try {
    await launch(url, mode: LaunchMode.externalApplication);
  } catch (_) {}
}

typedef _Line = ({int index, String word, String detail});

/// One source: its title and word count, then its three pages — note,
/// picture, words — with the neighbours peeking in at the sides.
class _NoteItem extends ConsumerStatefulWidget {
  const _NoteItem({
    super.key,
    required this.item,
    required this.title,
    required this.lines,
    required this.preloader,
    required this.index,
    required this.heroIndex,
    required this.interactive,
    required this.onZooming,
    required this.openPdf,
    required this.openLink,
  });

  final SourceWithWords item;
  final String title;
  final List<_Line> lines;
  final PhotoPreloader preloader;

  /// This item's place in the list, and the item whose picture flies.
  final int index;
  final ValueListenable<int> heroIndex;

  /// False while drawn inside the photo panel as a preview.
  final bool interactive;

  /// The picture is pinched or zoomed in (true), or back at its size.
  final ValueChanged<bool> onZooming;

  final PdfSourceViewerOpen openPdf;
  final LinkOpen openLink;

  @override
  ConsumerState<_NoteItem> createState() => _NoteItemState();
}

class _NoteItemState extends ConsumerState<_NoteItem>
    with AutomaticKeepAliveClientMixin {
  static const _picturePage = 1;

  final _pages = PageController(
      initialPage: _picturePage, viewportFraction: notesPageFraction);
  late final TextEditingController _title;
  late final TextEditingController _description;
  final _links = <TextEditingController>[];

  /// The picture is pinched or zoomed in: the pager stands still.
  bool _zooming = false;

  /// The viewer's decode of the photo, started when a finger touches it.
  Future<void>? _viewerReady;
  bool _openingPdf = false;

  @override
  bool get wantKeepAlive => true;

  String get _id => widget.item.source.id;

  WordsNotifier get _notifier =>
      ref.read(wordsProvider.notifier);

  @override
  void initState() {
    super.initState();
    final source = widget.item.source;
    _title = TextEditingController(text: source.title ?? '');
    _description = TextEditingController(text: source.description ?? '');
    // One empty field when there is no link yet.
    for (final link in source.links.isEmpty ? [''] : source.links) {
      _links.add(TextEditingController(text: link));
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    _title.dispose();
    _description.dispose();
    for (final c in _links) {
      c.dispose();
    }
    super.dispose();
  }

  /// A tag edit on this source: the collection takes a source's tags up to
  /// its limit, and each kind it refused is said once (AC-16).
  Future<void> _saveTags(TagKind kind, List<String> tags) async {
    final refused = await _notifier.updateSourceNote(
      _id,
      origin: kind == TagKind.origin ? tags : null,
      topic: kind == TagKind.topic ? tags : null,
    );
    if (!mounted || refused.isEmpty) return;
    final messenger = ScaffoldMessenger.of(context);
    for (final k in refused) {
      messenger.showSnackBar(SnackBar(
        content: Text('The collection already has 10 ${k.name} tags'
            ' — not added to it'),
      ));
    }
  }

  void _saveLinks() => _notifier.updateSourceNote(_id, links: [
        for (final c in _links)
          if (c.text.trim().isNotEmpty) c.text.trim(),
      ]);

  void _addLink() => setState(() => _links.add(TextEditingController()));

  void _removeLink(int i) {
    setState(() {
      final removed = _links.removeAt(i);
      // Disposed after the frame, once its field is gone.
      WidgetsBinding.instance.addPostFrameCallback((_) => removed.dispose());
      if (_links.isEmpty) _links.add(TextEditingController());
    });
    _saveLinks();
  }

  void _setZooming(bool zooming) {
    if (zooming == _zooming) return;
    setState(() => _zooming = zooming);
    widget.onZooming(zooming);
  }

  /// The page under the middle is full size; its neighbours a little smaller.
  Widget _scaled(int index, Widget child) => AnimatedBuilder(
        animation: _pages,
        builder: (context, child) {
          final page = _pages.hasClients && _pages.position.hasContentDimensions
              ? _pages.page ?? _picturePage.toDouble()
              : _picturePage.toDouble();
          final distance = (page - index).abs().clamp(0.0, 1.0);
          return Transform.scale(scale: 1 - 0.08 * distance, child: child);
        },
        child: child,
      );

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    final count = widget.lines.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  widget.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              Text(
                count == 1 ? '1 word' : '$count words',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
        Expanded(
          child: PageView(
            key: NotesScreen.pagerKey(_id),
            controller: _pages,
            physics: _zooming ? const NeverScrollableScrollPhysics() : null,
            children: [
              _scaled(0, _page(context, _note(context))),
              _scaled(1, _picture(context)),
              _scaled(2, _page(context, _words(context))),
            ],
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _page(BuildContext context, Widget child) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppDecor.of(context).panel,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppDecor.of(context).panelBorder),
          ),
          child:
              ClipRRect(borderRadius: BorderRadius.circular(12), child: child),
        ),
      );

  Widget _picture(BuildContext context) {
    final source = widget.item.source;
    final hero = SourceHero(
      id: source.id,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        // Decoded at this width by the panel ahead, so it is drawn in the
        // first frame.
        child: widget.item.isPhoto
            ? PhotoPreview(
                source: source,
                width: notesPictureWidth(MediaQuery.sizeOf(context).width),
                preloader: widget.preloader,
              )
            : SourceTile(
                source: source,
                wordCount: widget.item.rows.length,
                preloader: widget.preloader),
      ),
    );
    final picture = ValueListenableBuilder<int>(
      valueListenable: widget.heroIndex,
      builder: (context, heroIndex, child) =>
          HeroMode(enabled: heroIndex == widget.index, child: child!),
      child: hero,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: widget.item.isPhoto && widget.interactive
          ? _ZoomablePicture(
              key: NotesScreen.pictureKey(source.id),
              onZooming: _setZooming,
              // The large decode starts at the touch and is done before
              // the viewer opens, so nothing blinks.
              onPress: () => _viewerReady =
                  PhotoViewerScreen.precache(context, source, widget.preloader),
              onTap: () async {
                await (_viewerReady ??= PhotoViewerScreen.precache(
                    context, source, widget.preloader));
                _viewerReady = null;
                if (context.mounted) {
                  await PhotoViewerRoute(sourceId: source.id)
                      .push<void>(context);
                }
              },
              child: picture,
            )
          : source.kind == SourceKind.pdf && widget.interactive
              ? GestureDetector(
                  key: NotesScreen.pictureKey(source.id),
                  behavior: HitTestBehavior.opaque,
                  onTap: () async {
                    // A tap while the PDF is still opening is ignored.
                    if (_openingPdf) return;
                    _openingPdf = true;
                    try {
                      await widget.openPdf(context,
                          name: source.name ?? '', fileUrl: source.url);
                    } finally {
                      _openingPdf = false;
                    }
                  },
                  child: picture,
                )
              : source.kind == SourceKind.link &&
                      widget.interactive &&
                      (source.url ?? '').isNotEmpty
                  ? GestureDetector(
                      key: NotesScreen.pictureKey(source.id),
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        final url = Uri.tryParse(source.url!);
                        if (url != null) widget.openLink(url);
                      },
                      child: picture,
                    )
                  : picture,
    );
  }

  /// Tapped, the words open as on the main screen, to edit and add to.
  Widget _words(BuildContext context) {
    final list = widget.lines.isEmpty
        ? Center(
            child: Text('No words',
                style: TextStyle(color: AppDecor.of(context).muted)))
        : ListView(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
            children: [
              for (final line in widget.lines)
                CompactWordLine(
                  index: line.index,
                  word: line.word,
                  detail: line.detail,
                ),
            ],
          );
    if (!widget.interactive) return list;
    return GestureDetector(
      key: NotesScreen.wordsKey(_id),
      behavior: HitTestBehavior.opaque,
      onTap: () =>
          showSourceWordsDialog(context, sourceId: _id, title: widget.title),
      child: list,
    );
  }

  /// The note: a title, a description, links and tags, each change kept.
  Widget _note(BuildContext context) {
    final tags = effectiveSourceTagsOf(widget.item.source);
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        TextField(
          key: NotesScreen.titleKey,
          controller: _title,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (text) => _notifier.updateSourceNote(_id, title: text),
          decoration: const InputDecoration(
            labelText: 'Title',
            border: OutlineInputBorder(),
            isDense: true,
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          key: NotesScreen.descriptionKey,
          controller: _description,
          minLines: 2,
          maxLines: 4,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (text) =>
              _notifier.updateSourceNote(_id, description: text),
          decoration: const InputDecoration(
            labelText: 'Description',
            border: OutlineInputBorder(),
            isDense: true,
          ),
        ),
        for (var i = 0; i < _links.length; i++) ...[
          const SizedBox(height: 10),
          TextField(
            key: NotesScreen.linkFieldKey(i),
            controller: _links[i],
            keyboardType: TextInputType.url,
            onChanged: (_) => _saveLinks(),
            decoration: InputDecoration(
              labelText: 'Link',
              prefixIcon: const Icon(Icons.link),
              suffixIcon: _links.length > 1 || _links[i].text.isNotEmpty
                  ? IconButton(
                      tooltip: 'Remove link',
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () => _removeLink(i),
                    )
                  : null,
              border: const OutlineInputBorder(),
              isDense: true,
            ),
          ),
        ],
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: NotesScreen.addLinkKey,
            onPressed: _addLink,
            icon: const Icon(Icons.add_link, size: 18),
            label: const Text('Add link'),
          ),
        ),
        _typedTagFields(
          ref,
          origin: tags.origin,
          topic: tags.topic,
          originKey: NotesScreen.originTagFieldKey,
          topicKey: NotesScreen.tagFieldKey,
          onChanged: _saveTags,
        ),
      ],
    );
  }
}

/// A picture on the Notes pager that a pinch zooms in place. While two
/// fingers are down or it is zoomed in, the pager and the list stand still
/// and one finger pans; pinched back to its size, they move again. A tap
/// opens it full screen.
class _ZoomablePicture extends StatefulWidget {
  const _ZoomablePicture({
    super.key,
    required this.child,
    required this.onZooming,
    required this.onPress,
    required this.onTap,
  });

  final Widget child;
  final ValueChanged<bool> onZooming;

  /// A finger touched the picture.
  final VoidCallback onPress;
  final VoidCallback onTap;

  @override
  State<_ZoomablePicture> createState() => _ZoomablePictureState();
}

class _ZoomablePictureState extends State<_ZoomablePicture> {
  final _transform = TransformationController();
  int _pointers = 0;

  bool get _zoomed => _transform.value.getMaxScaleOnAxis() > 1.01;

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  void _report() => widget.onZooming(_pointers >= 2 || _zoomed);

  void _pointerUp() {
    _pointers = _pointers > 0 ? _pointers - 1 : 0;
    // Pinched back to its size: straighten it out.
    if (!_zoomed) _transform.value = Matrix4.identity();
    setState(() {});
    _report();
  }

  @override
  Widget build(BuildContext context) => Listener(
        onPointerDown: (_) {
          if (_pointers == 0) widget.onPress();
          _pointers++;
          _report();
        },
        onPointerUp: (_) => _pointerUp(),
        onPointerCancel: (_) => _pointerUp(),
        child: GestureDetector(
          onTap: widget.onTap,
          child: InteractiveViewer(
            transformationController: _transform,
            minScale: 1,
            maxScale: 5,
            // One finger moves the pager unless the picture is zoomed in.
            panEnabled: _zoomed,
            onInteractionEnd: (_) => setState(() {}),
            child: widget.child,
          ),
        ),
      );
}

/// The origin and topic tag fields of one place on the Notes page.
Widget _typedTagFields(
  WidgetRef ref, {
  required List<String> origin,
  required List<String> topic,
  required Key originKey,
  required Key topicKey,
  required void Function(TagKind kind, List<String> tags) onChanged,
}) {
  Widget field(TagKind kind, List<String> tags, Key key) => TypedTagField(
        fieldKey: key,
        kind: kind,
        tags: tags,
        suggestions: ref.watch(tagSuggestionsProvider(kind)),
        onChanged: (t) => onChanged(kind, t),
        onForget: (t) async {
          final store = await ref.read(collectionStoreProvider.future);
          await store.forgetTag(kind, t);
        },
      );
  return Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      field(TagKind.origin, origin, originKey),
      const SizedBox(height: 8),
      field(TagKind.topic, topic, topicKey),
    ],
  );
}
