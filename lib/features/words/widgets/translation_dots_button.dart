import 'package:flutter/material.dart';
import 'package:popup_menu_2/popup_menu_2.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/models/translation_result.dart';
import '../../../core/models/word_origin.dart';
import 'translation_options_content.dart';
import 'open_dots_menu.dart';
import 'popup_anchor.dart';

/// Translation dots button: unlike the Translation icon, this sits
/// *outside* the Translation field (a plain sibling in the outer Row, not
/// overlaid via Positioned) and is always visible -- no focus or length
/// gating, and no loading state of its own.
///
/// Its appearance tracks the dictionary it can actually show: full (solid)
/// dots when [options] holds a block, empty (outlined) dots when it does not.
/// The state is derived here from [options] rather than passed in as a second
/// flag, so solid dots can never disagree with an empty popup -- see
/// docs/lightning_icon_rules.md.
///
/// Tapping always opens the "more options" popup, including on empty dots: the
/// popup shows the block when there is one and an update icon that loads it
/// when there is not. Empty dots used to be a no-op, which left no way to reach
/// that popup from a row whose cached block had been dropped.
class TranslationDotsButton extends StatelessWidget {
  /// Google's dictionary block for this row, if the last translate left one.
  final TranslationResult? options;

  /// The row's context, shown read-only in the popup (word-context AC-13).
  final String rowContext;
  final ContextKind rowContextKind;

  /// Whether the row's Word field holds enough text to look a block up.
  final bool canLoadOptions;

  final CustomPopupMenuController controller;
  final ValueChanged<String> onSelectTranslation;

  /// Fetches the block for the row's current Word field. Owned by the screen.
  final Future<TranslationResult?> Function() onLoadTranslations;

  /// Fired at the moment the popup opens, before its overlay is laid out. The
  /// screen uses it to drop the keyboard so the popup gets the full height
  /// between the app bar and the bottom of the screen (otherwise its body --
  /// including the close button at the bottom -- can be squeezed under the
  /// keyboard). Only the dots use this; the lightning icons must keep focus.
  final VoidCallback onOpen;

  /// Fired by the popup's own close icon. The screen hides that row's menu, at
  /// the same predictable point the open path uses, rather than leaving the tap
  /// to the package's outside-tap detection -- which keys off a menu rectangle
  /// the package only refreshes during layout. Owned by the screen.
  final VoidCallback onClose;

  const TranslationDotsButton({
    super.key,
    required this.controller,
    required this.onSelectTranslation,
    required this.onLoadTranslations,
    required this.onOpen,
    required this.onClose,
    this.options,
    this.rowContext = '',
    this.rowContextKind = ContextKind.none,
    this.canLoadOptions = true,
  });

  @override
  Widget build(BuildContext context) {
    final isFilled = options?.hasDictionary ?? false;
    final dotIcon = isFilled ? Icons.circle : Icons.circle_outlined;
    final decor = AppDecor.of(context);
    final dotColor = decor.rowIcon;
    final dotsIcon = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(dotIcon, size: 6, color: dotColor),
        const SizedBox(height: 3),
        Icon(dotIcon, size: 6, color: dotColor),
        const SizedBox(height: 3),
        Icon(dotIcon, size: 6, color: dotColor),
      ],
    );

    // Same 22px-wide footprint and zero extra padding around the dots in both
    // appearances, so the solid/outlined flip never shifts the row's layout.
    return SizedBox(
      width: 22,
      // Opens the menu at the dots on a scaled-down phone too.
      child: PopupAnchor(
        child: CustomPopupMenu(
          // The package binds its controller once, in initState. Keying on the
          // controller rebuilds it when the screen hands this row a new one, so
          // the menu openDotsMenu shows is the one this widget listens to.
          key: ObjectKey(controller),
          controller: controller,
          pressType: PressType.singleClick,
          // Fires on every visibility change; unfocus only when opening, so the
          // keyboard is already gone before the overlay measures its height.
          menuOnChange: dotsMenuOnChange(controller, onOpen),
          showArrow: true,
          arrowColor: decor.popup,
          arrowSize: 10,
          barrierColor: Colors.transparent,
          verticalMargin: 6,
          menuBuilder: () => dotsMenuPanel(
            context,
            TranslationOptionsContent(
              options: options,
              contextText: rowContext,
              contextKind: rowContextKind,
              canLoad: canLoadOptions,
              onLoadTranslations: onLoadTranslations,
              onSelectTranslation: (text) {
                onClose();
                onSelectTranslation(text);
              },
              onClose: onClose,
            ),
          ),
          // The tap is handled here rather than by the package's own InkWell, so
          // the menu can wait for the keyboard to finish closing -- see
          // openDotsMenu.
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => openDotsMenu(context, controller, onOpen),
            child: Center(child: dotsIcon),
          ),
        ),
      ),
    );
  }
}
