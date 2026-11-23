import 'package:flutter/material.dart';
import 'package:popup_menu_2/popup_menu_2.dart';

import '../../../core/theme/app_theme.dart';

/// Opens a dots popup once the keyboard is out of the way.
///
/// `popup_menu_2` measures the anchor's position once, when the menu is shown,
/// and never re-measures it. Tapping the dots drops the keyboard ([onOpen]),
/// and as it slides away the list grows and a row below the top moves down --
/// so a menu shown in the same tap would stay pinned to where the dots used to
/// be. With the keyboard up we therefore wait for it to finish closing (plus
/// one frame, so the list has been laid out at its new size) and only then
/// show the menu. With the keyboard already down the menu opens at once, as
/// before.
void openDotsMenu(
  BuildContext context,
  CustomPopupMenuController controller,
  VoidCallback onOpen,
) {
  if (controller.menuIsShowing) return;
  if (_dotsClosedJustNow(controller)) return;
  final keyboardUp = View.of(context).viewInsets.bottom > 0;
  onOpen();
  if (!keyboardUp) {
    controller.showMenu();
    return;
  }

  // Safety net: if the inset never reaches zero (e.g. a floating keyboard),
  // open anyway rather than swallow the tap.
  Duration? start;
  var settledFrames = 0;
  void check(Duration frameTime) {
    if (!context.mounted || controller.menuIsShowing) return;
    start ??= frameTime;
    final keyboardGone = View.of(context).viewInsets.bottom == 0;
    settledFrames = keyboardGone ? settledFrames + 1 : 0;
    final timedOut = frameTime - start! > const Duration(milliseconds: 800);
    if (settledFrames >= 2 || timedOut) {
      controller.showMenu();
      return;
    }
    WidgetsBinding.instance
      ..addPostFrameCallback(check)
      ..scheduleFrame();
  }

  WidgetsBinding.instance
    ..addPostFrameCallback(check)
    ..scheduleFrame();
}

/// When each dots menu last closed. With the menu open, a tap anywhere but
/// the menu closes it on the finger going down -- a tap on the same dots too
/// -- and the dots' own tap then arrives on the finger going up and would
/// open it again. A tap on the dots of an open menu just closes it (owner,
/// 2026-11-23). The window is the package's own 300 ms for its tap.
final _dotsClosedAt = Expando<DateTime>('dotsClosedAt');
const _dotsReopenGuard = Duration(milliseconds: 300);

/// The dots buttons' `menuOnChange`: [onOpen] when the menu opens, and the
/// time it closes, so [openDotsMenu] does not reopen it in the same tap.
void Function(bool) dotsMenuOnChange(
  CustomPopupMenuController controller,
  VoidCallback onOpen,
) =>
    (isShowing) {
      if (isShowing) {
        onOpen();
      } else {
        _dotsClosedAt[controller] = DateTime.now();
      }
    };

bool _dotsClosedJustNow(CustomPopupMenuController controller) {
  final closed = _dotsClosedAt[controller];
  return closed != null && DateTime.now().difference(closed) < _dotsReopenGuard;
}

/// The dots popup's panel: the menu colour, rounded corners, at most 70 % of
/// the screen wide and 420 px high. Cut from the two dots buttons so Talk's
/// word popup shows the very same panel (talk-screen-b, owner 2026-10-24).
Widget dotsMenuPanel(BuildContext context, Widget child) {
  final maxWidth = MediaQuery.of(context).size.width * 0.7;

  return ClipRRect(
    borderRadius: BorderRadius.circular(8),
    child: Material(
      color: AppDecor.of(context).popup,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: maxWidth,
          maxHeight: 420,
        ),
        child: child,
      ),
    ),
  );
}
