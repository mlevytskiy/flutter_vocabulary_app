import 'package:flutter/material.dart';

import '../../../core/models/session_source.dart';
import '../widgets/quizlet_logo_icon.dart';
import 'photo_preview.dart';

/// A source with words that has no picture, drawn in the photo panel where a
/// photo would be (side-panel-sources, spec AC-21): its kind's icon and, in
/// the half-open column, "N words" beside the icon and its name under them
/// (owner, 2026-10-15). A film with a poster is its poster instead of the
/// icon and the count, its name over it. A PDF is its kept first-page JPEG,
/// read like a photo, with the PDF badge and "N words" over its name
/// (words-from-pdf SCR-06, ADR-0007). A web page is the icon tile with the
/// link badge, no picture (words-from-link SCR-06). [mini] is the tab's small preview:
/// the icon only (a film's poster or a PDF's picture when it has one).
///
/// Each non-photo kind the panel lists (`panelSourceKinds`) needs a case in
/// [_icon] and in [semanticsLabel].
class SourceTile extends StatelessWidget {
  const SourceTile(
      {super.key,
      required this.source,
      this.mini = false,
      this.wordCount,
      this.preloader});

  final SessionSource source;
  final bool mini;

  /// The panel's read-ahead, so a PDF's picture is drawn in the first frame.
  final PhotoPreloader? preloader;

  /// How many word rows come from the source, shown beside its icon; null
  /// shows the icon alone.
  final int? wordCount;

  static String wordCountLabel(int count) =>
      count == 1 ? '1 word' : '$count words';

  /// What a screen reader says for this source in the half-open column.
  static String semanticsLabel(SessionSource source) => switch (source.kind) {
        SourceKind.set => 'Quizlet set ${source.name ?? ''}'.trim(),
        SourceKind.subtitles => 'Film ${source.name ?? ''}'.trim(),
        SourceKind.photo => 'Photo',
        SourceKind.pdf => 'PDF ${source.name ?? ''}'.trim(),
        SourceKind.link => 'Web page ${source.name ?? ''}'.trim(),
      };

  static Widget _icon(SessionSource source, double size, Color color) =>
      switch (source.kind) {
        SourceKind.set => QuizletLogoIcon(size: size, color: color),
        // A film without a poster is its icon (AC-22): subtitles, CC.
        SourceKind.subtitles =>
          Icon(Icons.closed_caption_outlined, size: size, color: color),
        SourceKind.photo =>
          Icon(Icons.photo_outlined, size: size, color: color),
        SourceKind.pdf => Icon(Icons.picture_as_pdf, size: size, color: color),
        SourceKind.link => Icon(Icons.link, size: size, color: color),
      };

  /// The film's poster address, or null for a set, a photo, or a film
  /// imported before posters were kept.
  String? get _poster =>
      source.kind == SourceKind.subtitles ? source.url : null;

  /// The poster filling the tile; the icon tile while it loads or when it
  /// fails, so a poster never leaves a broken image.
  Widget _posterTile(BuildContext context, String url, Widget iconTile) =>
      _pictureTile(
          Image.network(
            url,
            key: const Key('source-tile-poster'),
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            gaplessPlayback: true,
            errorBuilder: (context, _, __) => iconTile,
            frameBuilder: (context, child, frame, sync) =>
                frame == null && !sync ? iconTile : child,
          ),
          null);

  /// A PDF's kept first page filling the tile, read like a photo; the icon
  /// tile when the file is gone.
  Widget _pdfTile(BuildContext context, Widget iconTile) => _pictureTile(
      LayoutBuilder(
        builder: (context, box) => PhotoPreview(
          key: const Key('source-tile-pdf-picture'),
          source: source,
          width: box.maxWidth.isFinite ? box.maxWidth : 96,
          placeholder: (_) => iconTile,
          preloader: preloader,
        ),
      ),
      wordCount);

  /// [image] filling the tile; the name over its foot and, with [count], the
  /// kind's icon and "N words" over the name.
  Widget _pictureTile(Widget image, int? count) {
    if (mini) return ExcludeSemantics(child: image);
    final name = Text(
      source.name ?? '',
      key: const Key('source-tile-name'),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.center,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 11,
        fontWeight: FontWeight.w600,
        height: 1.2,
      ),
    );
    return ExcludeSemantics(
      child: Stack(
        fit: StackFit.expand,
        children: [
          image,
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x00000000), Color(0xB3000000)],
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(6, 14, 6, 5),
                child: count == null
                    ? name
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _iconAndCount(Colors.white, Colors.white),
                          const SizedBox(height: 2),
                          name,
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final poster = _poster;
    final iconTile = _iconTile(context);
    if (source.kind == SourceKind.pdf) return _pdfTile(context, iconTile);
    return poster == null ? iconTile : _posterTile(context, poster, iconTile);
  }

  Widget _iconTile(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = scheme.onSurfaceVariant;
    return ExcludeSemantics(
      child: ColoredBox(
        color: scheme.surfaceContainerHighest,
        child: SizedBox.expand(
          child: mini
              // The tab's mosaic draws minis smaller than the icon.
              ? LayoutBuilder(
                  builder: (context, box) => Center(
                      child: _icon(
                          source,
                          (box.biggest.shortestSide * 0.62).clamp(8.0, 22.0),
                          color)))
              : Padding(
                  padding: const EdgeInsets.all(6),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _iconAndCount(color, scheme.onSurface),
                      const SizedBox(height: 6),
                      Text(
                        source.name ?? '',
                        key: const Key('source-tile-name'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: scheme.onSurface,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  /// The kind's icon and, with [wordCount], "N words" beside it.
  Widget _iconAndCount(Color iconColor, Color textColor) {
    final count = wordCount;
    if (count == null) return _icon(source, 32, iconColor);
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _icon(source, 22, iconColor),
          const SizedBox(width: 4),
          Text(
            wordCountLabel(count),
            key: const Key('source-tile-count'),
            maxLines: 1,
            style: TextStyle(
              color: textColor,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
