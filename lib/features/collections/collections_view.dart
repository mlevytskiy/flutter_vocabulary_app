import 'package:flutter/material.dart';

import 'collection_icon.dart';
import 'collection_pictures.dart';
import '../../core/theme/app_theme.dart';

/// One item of a Collections level, as the grid shows it.
@immutable
class CollectionItemView {
  const CollectionItemView({
    required this.id,
    required this.isFolder,
    required this.name,
    this.wordCount = 0,
    this.isCurrent = false,
    this.badges = const [],
  });

  final String id;
  final bool isFolder;
  final String name;
  final int wordCount;
  final bool isCurrent;

  /// A collection's kinds of source, as its icon's corner badges.
  final List<SourceBadge> badges;
}

/// One part of the path: [id] is null for the top level ("Collections").
@immutable
class PathPart {
  const PathPart(this.id, this.name);

  final String? id;
  final String name;
}

/// Up, in the top bar's leading slot inside a folder (owner, 2026-10-18:
/// with the path, on the bar's one line).
class CollectionsUpButton extends StatelessWidget {
  const CollectionsUpButton({
    super.key,
    required this.enabled,
    required this.onUp,
    this.wrapper,
  });

  final bool enabled;
  final VoidCallback onUp;

  /// Wraps the button, e.g. in a drop target (T17).
  final Widget Function(BuildContext context, Widget child)? wrapper;

  @override
  Widget build(BuildContext context) {
    final up = IconButton(
      onPressed: enabled ? onUp : null,
      tooltip: 'Up',
      icon: const Icon(Icons.arrow_upward),
    );
    return wrapper?.call(context, up) ?? up;
  }
}

/// The tappable path "Collections › English course › Unit 3" as the top
/// bar's title, on one line (owner, 2026-10-18). The open folder is in the
/// bar's title style, the levels above it smaller and quieter; a path too
/// long for the bar scrolls sideways and opens at its end, so the open
/// folder always shows.
class CollectionsPathBar extends StatelessWidget {
  const CollectionsPathBar({
    super.key,
    required this.parts,
    required this.onPart,
    this.partWrapper,
  });

  final List<PathPart> parts;
  final ValueChanged<String?> onPart;

  /// Wraps each path part, e.g. in a drop target (T17).
  final Widget Function(BuildContext context, PathPart part, Widget child)?
      partWrapper;

  @override
  Widget build(BuildContext context) {
    final title = DefaultTextStyle.of(context).style;
    final above = title.copyWith(
      fontSize: 15,
      fontWeight: FontWeight.normal,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        // Opens at the end: the open folder is what must show.
        reverse: true,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: constraints.maxWidth),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              for (var i = 0; i < parts.length; i++) ...[
                if (i > 0)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Text('›', style: above),
                  ),
                _part(context, parts[i], i == parts.length - 1 ? title : above),
              ],
              const SizedBox(width: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _part(BuildContext context, PathPart part, TextStyle style) {
    final child = InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: () => onPart(part.id),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
        child: Text(part.name, style: style, maxLines: 1, softWrap: false),
      ),
    );
    return partWrapper?.call(context, part, child) ?? child;
  }
}

/// The icons of one level in the learner's order. [items] null = loading.
///
/// Remembers each level's scroll offset by [levelKey] (the open folder's id,
/// '' for the top) and puts it back when the learner returns to that level
/// with Up, and shows a scrollbar whenever the list is long enough to scroll
/// (owner Maksym, 2026-11-27).
class CollectionsGrid extends StatefulWidget {
  const CollectionsGrid({
    super.key,
    required this.items,
    this.levelKey = '',
    required this.onTap,
    this.itemWrapper,
    this.padding = const EdgeInsets.all(8),
    this.onBin,
    this.hidden = const {},
    this.nameEditorFor,
    this.onPress,
    this.editorShowsError = false,
    this.progressOf,
  });

  final List<CollectionItemView>? items;

  /// Which level [items] is: the open folder's id, '' for the top level.
  final String levelKey;

  /// The learning progress (0–1) of an item's tile line; null, or a null
  /// answer, draws none (learning-progress).
  final double? Function(CollectionItemView item)? progressOf;
  final ValueChanged<CollectionItemView> onTap;

  /// Wraps each item's icon, e.g. in a `LongPressDraggable` (T17).
  final Widget Function(
      BuildContext context, CollectionItemView item, Widget icon)? itemWrapper;

  /// Room around the grid, e.g. below it for the screen's round buttons.
  final EdgeInsets padding;

  /// Delete mode: every item but the current collection gets a small bin
  /// button; this gets the item and its picture's global rectangle.
  final void Function(CollectionItemView item, Rect picture)? onBin;

  /// Items drawn invisible but still taking their place, e.g. while their
  /// picture flies to the recycle bin.
  final Set<String> hidden;

  /// The in-place name field of the item being renamed, null for the others
  /// (collection inline rename); that item's tap does nothing.
  final Widget? Function(CollectionItemView item)? nameEditorFor;

  /// The name field shows an error: its tile drops "N words" for the room.
  final bool editorShowsError;

  /// A pointer went down on an item; true when it was on the name.
  final void Function(CollectionItemView item, bool onName)? onPress;

  static const emptyText = 'This folder is empty';

  @override
  State<CollectionsGrid> createState() => _CollectionsGridState();
}

class _CollectionsGridState extends State<CollectionsGrid> {
  final _controller = ScrollController();

  /// The offset each level had when the learner left it.
  final _saved = <String, double>{};
  double? _pending;
  int _tries = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(CollectionsGrid old) {
    super.didUpdateWidget(old);
    if (old.levelKey != widget.levelKey) {
      if (_controller.hasClients) _saved[old.levelKey] = _controller.offset;
      _pending = _saved[widget.levelKey] ?? 0;
      _tries = 0;
    }
  }

  void _restore() {
    final target = _pending;
    if (target == null || !mounted) return;
    // Wait until the level's items are there to scroll over.
    if (!_controller.hasClients || widget.items == null) return;
    final max = _controller.position.maxScrollExtent;
    _controller.jumpTo(target.clamp(0.0, max));
    // The extent may still be the previous level's for a frame: while the
    // target is out of reach, try again after the next frame (a few times).
    if (target > max && _tries++ < 3) {
      WidgetsBinding.instance
        ..addPostFrameCallback((_) => _restore())
        ..scheduleFrame();
    } else {
      _pending = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_pending != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _restore());
    }
    final items = widget.items;
    final padding = widget.padding;
    final onBin = widget.onBin;
    final hidden = widget.hidden;
    final nameEditorFor = widget.nameEditorFor;
    final onPress = widget.onPress;
    final editorShowsError = widget.editorShowsError;
    final progressOf = widget.progressOf;
    final onTap = widget.onTap;
    final itemWrapper = widget.itemWrapper;
    final list = items;
    if (list == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (list.isEmpty) {
      return Center(
        child: Text(CollectionsGrid.emptyText,
            style: TextStyle(fontSize: 18, color: AppDecor.of(context).muted)),
      );
    }
    return Scrollbar(
        controller: _controller,
        thumbVisibility: true,
        child: GridView.builder(
          controller: _controller,
          padding: padding,
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 110,
            mainAxisExtent: 160,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
          ),
          itemCount: list.length,
          itemBuilder: (context, i) {
            final item = list[i];
            final editor = nameEditorFor?.call(item);
            // The full cell width, also under a wrapper's loose constraints, so
            // every picture sits in its cell's middle whatever the name's width.
            final icon = SizedBox(
              width: double.infinity,
              child: CollectionIcon(
                kind: item.isFolder
                    ? CollectionIconKind.folder
                    : CollectionIconKind.collection,
                name: item.name,
                wordCount: item.wordCount,
                isCurrent: item.isCurrent,
                badges: item.badges,
                onTap: editor != null ? null : () => onTap(item),
                onBin: onBin == null ? null : (rect) => onBin(item, rect),
                nameEditor: editor,
                showDetails: editor == null || !editorShowsError,
                onPress:
                    onPress == null ? null : (onName) => onPress(item, onName),
                progress: progressOf?.call(item),
              ),
            );
            final shown = itemWrapper?.call(context, item, icon) ?? icon;
            return hidden.contains(item.id)
                ? Opacity(opacity: 0, child: shown)
                : shown;
          },
        ));
  }
}
