import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Wraps a `popup_menu_2` `CustomPopupMenu` so its menu opens at its child.
///
/// The package reads where its child is with `localToGlobal` -- the position
/// on the screen -- and places the menu at that spot inside the overlay. The
/// two agree only while the overlay is drawn 1:1 on the screen. On a phone
/// narrower than 393 pt `LayoutScale` draws the whole app scaled down, so the
/// overlay's points are not the screen's and the menu drifted up and left of
/// the dots, the further the lower the row (owner, 2026-11-23).
///
/// Below this widget, "global" means the overlay's coordinates: it maps its
/// child to the screen through the overlay instead of through its parents.
/// Paint and hit tests are untouched, and with no scale (or no overlay) the
/// mapping is the plain one.
class PopupAnchor extends SingleChildRenderObjectWidget {
  const PopupAnchor({super.key, super.child});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderPopupAnchor(Overlay.maybeOf(context));

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderPopupAnchor).overlay = Overlay.maybeOf(context);
}

class _RenderPopupAnchor extends RenderProxyBox {
  _RenderPopupAnchor(this.overlay);

  OverlayState? overlay;

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    super.applyPaintTransform(child, transform);
    final overlayBox =
        overlay?.mounted == true ? overlay!.context.findRenderObject() : null;
    if (overlayBox is! RenderBox || !overlayBox.attached) return;
    final toScreen = getTransformTo(null);
    final screenToSelf = Matrix4.tryInvert(toScreen);
    if (screenToSelf == null) return;
    // child -> self -> overlay, read as if the overlay were the screen.
    transform.multiply(screenToSelf..multiply(getTransformTo(overlayBox)));
  }
}
