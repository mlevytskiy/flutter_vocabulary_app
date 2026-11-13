import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import '../../../core/theme/app_theme.dart';
import '../../learn/entry/companion_button.dart';

/// The Words screen's top bar: the back arrow on the left, the title in the
/// middle of the screen, Share centred between the arrow and the title, Learn
/// centred between the title and the right edge (owner, 2026-11-04: Learn's
/// split is the wider button, and that side has no arrow, so more room).
///
/// The layout is chosen by measuring the width actually available at the
/// current text scale (no fixed breakpoints): normal, compact (smaller padding,
/// labels kept) or icon-only (a Tooltip names each button).
///
/// Learn is a split button (learn-split-button, owner 2026-11-04): one shape
/// as tall as Share with the "Learn with" mode part first, a thin divider,
/// then the school icon and a bold "Learn". It is never scaled down, so it
/// stays as tall as Share; when its space is tight it gets narrower instead
/// (compact padding, then, only on a very narrow bar, the school icon alone
/// with a "Learn" tooltip).
class LearnShareBar extends StatelessWidget implements PreferredSizeWidget {
  const LearnShareBar({
    super.key,
    required this.title,
    required this.onLearn,
    required this.onShare,
    this.isSharing = false,
  });

  final String title;
  final VoidCallback onLearn;

  /// Null disables Share (as today while a publish is in flight).
  final VoidCallback? onShare;

  /// Shows Share's progress spinner instead of its icon.
  final bool isSharing;

  @override
  Size get preferredSize => const Size.fromHeight(barHeight);

  /// The bar's height.
  static const double barHeight = kToolbarHeight;

  /// The Learn split button's height: Share's.
  static const double splitHeight = _buttonHeight;

  static const double _leadingWidth = 56.0; // AppBar's back arrow
  static const double _iconLabelPadding = 16.0 + 24.0; // ElevatedButton.icon
  static const double _compactButtonPadding = 8.0 + 8.0;
  static const double _iconSize = 18.0;
  static const double _iconGap = 8.0;
  static const double _iconOnlySize = 48.0;

  /// The full-size button's own height, so every layout is as tall as Share
  /// at full size. The tap target is still padded to 48 by Material.
  static const double _buttonHeight = 40.0;
  static const double _margin = 8.0; // measuring slack

  // Learn's part of the split: padding either side of the school icon and
  // label, normal and compact.
  static const double _learnIconSize = _iconSize;
  static const double _learnGap = 6.0;
  // Extra room on the left keeps "Learn" clear of the mode part.
  static const double _learnPadding = 16.0 + 16.0;
  static const double _learnCompactPadding = 10.0 + 10.0;
  static const double _dividerWidth = 1.0;

  static TextStyle? learnLabelStyle(BuildContext context) => Theme.of(context)
      .textTheme
      .labelLarge
      ?.copyWith(fontWeight: FontWeight.w700);

  double _text(BuildContext context, String s, TextStyle? style) {
    final painter = TextPainter(
      text: TextSpan(text: s, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    return painter.width;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final canPop = Navigator.maybeOf(context)?.canPop() ?? false;
    return LayoutBuilder(builder: (context, constraints) {
      final titleStyle =
          AppBarTheme.of(context).titleTextStyle ?? theme.textTheme.titleLarge;
      final labelStyle = theme.textTheme.labelLarge;
      final words = _text(context, title, titleStyle);
      final learn = _text(context, 'Learn', learnLabelStyle(context));
      final share = _text(context, 'Share', labelStyle);
      // Material's own padding shrinks as the text scale grows, so using the
      // 100 % padding here is on the safe side.
      double button(double label, double padding) =>
          padding + _iconSize + _iconGap + label;
      // Arrow | Share's space | Words in the middle of the screen | Learn's
      // space up to the right edge: each button has to fit in its space.
      final side = canPop ? _leadingWidth : 0.0;
      final right = (constraints.maxWidth - words - _margin) / 2;
      final left = right - side;
      // Each button picks its own layout, so Learn keeps the full padding in
      // its wider space even when Share has to shrink.
      _Layout pick(double label, double space) {
        if (button(label, _iconLabelPadding) <= space) return _Layout.normal;
        if (button(label, _compactButtonPadding) <= space) {
          return _Layout.compact;
        }
        return _Layout.iconOnly;
      }

      // The split's width: the mode part, the divider, then Learn's part in
      // the layout it can have (its label stays on every phone).
      double split(_Layout l) =>
          (l == _Layout.iconOnly
              ? CompanionButton.narrowWidth
              : CompanionButton.width) +
          _dividerWidth +
          switch (l) {
            _Layout.normal =>
              _learnPadding + _learnIconSize + _learnGap + learn,
            _Layout.compact =>
              _learnCompactPadding + _learnIconSize + _learnGap + learn,
            _Layout.iconOnly => _iconOnlySize,
          };
      // The split takes the widest layout that fits its space, so it is not
      // scaled (that would make it shorter than Share); only a bar too narrow
      // even for the icon-only split scales it down.
      final learnLayout = split(_Layout.normal) <= right
          ? _Layout.normal
          : split(_Layout.compact) <= right
              ? _Layout.compact
              : _Layout.iconOnly;

      return AppBar(
        centerTitle: true,
        toolbarHeight: barHeight,
        // Its own Back room, which the layout above counts on.
        leadingWidth: _leadingWidth,
        titleSpacing: 0,
        title: Row(
          children: [
            SizedBox(
              width: left < 0 ? 0 : left,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: _button(
                      context, pick(share, left), 'Share', _shareIcon, onShare),
                ),
              ),
            ),
            Expanded(child: Center(child: Text(title, softWrap: false))),
            SizedBox(
              width: right,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: _learnSplit(context, learnLayout),
                ),
              ),
            ),
          ],
        ),
        backgroundColor: theme.colorScheme.inversePrimary,
      );
    });
  }

  /// Learn as one split shape: the mode drop-down, a divider, then Learn.
  /// The shape and elevation follow the theme's ElevatedButton, so it matches
  /// Share in every theme.
  Widget _learnSplit(BuildContext context, _Layout layout) {
    final decor = AppDecor.of(context);
    final color = decor.onBarButtonOf(context);
    final themeStyle = Theme.of(context).elevatedButtonTheme.style;
    final shape = themeStyle?.shape?.resolve(const <WidgetState>{}) ??
        const StadiumBorder();
    final icon = Icon(Icons.school, size: _learnIconSize, color: color);
    final Widget learnPart = switch (layout) {
      _Layout.iconOnly => Tooltip(
          message: 'Learn',
          child: SizedBox(
              width: _iconOnlySize,
              height: splitHeight,
              child: Center(child: icon)),
        ),
      _ => Padding(
          padding: layout == _Layout.normal
              ? const EdgeInsets.only(left: 16, right: 16)
              : const EdgeInsets.only(left: 10, right: 10),
          child: SizedBox(
            height: splitHeight,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              icon,
              const SizedBox(width: _learnGap),
              Text('Learn',
                  style: learnLabelStyle(context)?.copyWith(color: color)),
            ]),
          ),
        ),
    };
    return _TapPadding(
        child: Material(
      key: const ValueKey('learn-split'),
      color: decor.barButton,
      shape: shape,
      elevation: 1,
      shadowColor: Theme.of(context).colorScheme.shadow,
      surfaceTintColor: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        CompanionButton(narrow: layout == _Layout.iconOnly),
        Container(
          width: _dividerWidth,
          height: 24,
          color: color.withValues(alpha: 0.2),
        ),
        InkWell(onTap: onLearn, child: learnPart),
      ]),
    ));
  }

  Widget get _shareIcon => isSharing
      ? const SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        )
      : const Icon(Icons.share);

  Widget _button(BuildContext context, _Layout layout, String name, Widget icon,
      VoidCallback? onPressed) {
    final style = ElevatedButton.styleFrom(
      backgroundColor: AppDecor.of(context).barButton,
      foregroundColor: AppDecor.of(context).onBarButtonOf(context),
    );
    switch (layout) {
      case _Layout.iconOnly:
        return Tooltip(
          message: name,
          child: ElevatedButton(
            onPressed: onPressed,
            style: style.copyWith(
              minimumSize: const WidgetStatePropertyAll(
                  Size(_iconOnlySize, _buttonHeight)),
              padding: const WidgetStatePropertyAll(EdgeInsets.zero),
            ),
            child: icon,
          ),
        );
      case _Layout.compact:
        return ElevatedButton.icon(
          onPressed: onPressed,
          icon: icon,
          label: Text(name),
          style: style.copyWith(
            padding: const WidgetStatePropertyAll(
              EdgeInsets.symmetric(horizontal: 8),
            ),
            minimumSize: const WidgetStatePropertyAll(Size(48, _buttonHeight)),
          ),
        );
      case _Layout.normal:
        return ElevatedButton.icon(
          onPressed: onPressed,
          icon: icon,
          label: Text(name),
          style: style,
        );
    }
  }
}

enum _Layout { normal, compact, iconOnly }

/// Makes the 40 px split answer taps across 48 px of height, as Material pads
/// Share's tap target: a tap above or below the shape goes to the part under
/// it.
class _TapPadding extends SingleChildRenderObjectWidget {
  const _TapPadding({required Widget super.child});

  static const double minHeight = 48.0;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderTapPadding();
}

class _RenderTapPadding extends RenderShiftedBox {
  _RenderTapPadding() : super(null);

  @override
  void performLayout() {
    final child = this.child!;
    child.layout(constraints.loosen(), parentUsesSize: true);
    size = constraints.constrain(Size(child.size.width,
        child.size.height.clamp(_TapPadding.minHeight, double.infinity)));
    (child.parentData! as BoxParentData).offset =
        Alignment.center.alongOffset(size - child.size as Offset);
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (super.hitTest(result, position: position)) return true;
    if (!size.contains(position)) return false;
    final child = this.child!;
    final offset = (child.parentData! as BoxParentData).offset;
    // The nearest point of the shape, at the same distance along it.
    final inside = Offset(
      (position.dx - offset.dx).clamp(0.0, child.size.width),
      child.size.height / 2,
    );
    return result.addWithRawTransform(
      transform: MatrixUtils.forceToPoint(inside),
      position: inside,
      hitTest: (result, _) => child.hitTest(result, position: inside),
    );
  }
}
