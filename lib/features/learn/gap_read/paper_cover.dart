import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_decor.dart';
import 'gap_read_plan.dart';
import 'paper_drag.dart';

/// Where the squirrel's sheet and the squirrel stand, in screen coordinates
/// (gap-read, owner 2026-11-25 sketch): the sheet is a tilted sheet of paper
/// whose inner edge crosses the sentence's middle line at [share] of its
/// width from [CoverSide]; the squirrel holds its outer part, peeking in
/// from the screen's edge, outside the card.
@immutable
class CoverGeometry {
  const CoverGeometry({
    required this.sheet,
    required this.squirrel,
    required this.innerX,
    required this.edge,
    required this.high,
    required this.scale,
  });

  /// The sheet's four corners: inner top, outer top, outer bottom, inner bottom.
  final List<Offset> sheet;

  /// The squirrel's bounds (it may run past the screen's edge).
  final Rect squirrel;

  /// Where the sheet's inner edge crosses the sentence's middle line.
  final double innerX;

  /// The screen edge the squirrel peeks from.
  final double edge;

  /// The squirrel sits above the sentence (else it stands below it).
  final bool high;

  /// The squirrel's size against [PaperCover.squirrelSize].
  final double scale;

  /// Fits in [area]: the sheet and the squirrel stay inside it vertically.
  bool fitsIn(Rect area) {
    final sheetBox = sheetBounds;
    return sheetBox.top >= area.top &&
        sheetBox.bottom <= area.bottom &&
        squirrel.top >= area.top &&
        squirrel.bottom <= area.bottom;
  }

  /// How far the sheet and the squirrel run out of [area] vertically.
  double overflowOf(Rect area) {
    final top = min(sheetBounds.top, squirrel.top), bottom = max(sheetBounds.bottom, squirrel.bottom);
    return max(0.0, area.top - top) + max(0.0, bottom - area.bottom);
  }

  Rect get sheetBounds {
    final xs = sheet.map((p) => p.dx), ys = sheet.map((p) => p.dy);
    return Rect.fromLTRB(xs.reduce(min), ys.reduce(min), xs.reduce(max), ys.reduce(max));
  }

  Path get sheetPath => Path()..addPolygon(sheet, true);
}

/// The squirrel and its sheet over part of a sentence (gap-read, owner
/// 2026-11-25). Drawn through an [OverlayPortal] above the route, like the
/// main screen's photo panel, following [child] (the sentence) as it moves.
/// [hidden] ("Please show full sentence") sends the squirrel and its sheet
/// off the screen's edge with a little hop, and the whole sentence shows.
/// The squirrel and its sheet can also be dragged with a finger (squirrel
/// drag, owner 2026-11-27, physics in [PaperDrag]): let go far enough or
/// flung away, they fly off and [onDragAway] says the sentence is shown;
/// else they spring back.
class PaperCover extends StatefulWidget {
  const PaperCover({
    super.key,
    required this.card,
    required this.child,
    this.hidden = false,
    this.areaKey,
    this.onDragAway,
    this.note,
    this.cardKey,
  });

  final ReadCard card;
  final bool hidden;
  final Widget child;

  /// The sheet was dragged or flung off: the sentence counts as shown.
  final VoidCallback? onDragAway;

  /// The widget whose box the sheet and the squirrel stay in (the space
  /// between the app bar and the buttons); none: the whole screen.
  final GlobalKey? areaKey;

  /// Shown on the side of the card away from the squirrel, past the card
  /// ([cardKey]'s box) and the sheet at rest, so the squirrel never covers it
  /// and it takes none of the squirrel's space (squirrel edit translation,
  /// owner 2026-11-27): the read card's translation. It stays when the
  /// squirrel has gone.
  final Widget? note;
  final GlobalKey? cardKey;

  /// Between [note] and the card or the sheet.
  static const noteGap = 10.0;

  /// [note]'s inset from the card's sides: in line with the sentence.
  static const noteInset = 24.0;

  static const coverKey = Key('gap-read-cover');

  /// How far the sheet reaches past the sentence's covered corners.
  static const bleed = 8.0;

  /// The squirrel's drawing box, before it is scaled by [squirrelScale].
  static const squirrelSize = Size(104, 112);
  static const squirrelScale = 1.25;

  static const hideDuration = Duration(milliseconds: 520);

  /// The sheet and squirrel for [sentence] on a screen [screenWidth] wide.
  ///
  /// [tilt] and [scale] default to the card's tilt and [squirrelScale].
  static CoverGeometry geometry(ReadCard card, Rect sentence, double screenWidth, {double? tilt, double? scale}) {
    final k = scale ?? squirrelScale;
    // Worked out as if the sheet came from the right; the left side is the
    // mirror image around the sentence's middle.
    final left = card.side == CoverSide.left;
    final cx = sentence.center.dx;
    double mirror(double x) => left ? 2 * cx - x : x;
    final edge = left ? 2 * cx : screenWidth;

    final theta = tilt ?? card.tilt;
    final x0 = sentence.right - card.share * sentence.width;
    final pivot = Offset(x0, sentence.center.dy);
    final reach = card.share * sentence.width;
    final half = sentence.height / 2 + bleed + reach * tan(theta.abs());
    final length = edge - x0 + 48;
    final c = cos(theta), s = sin(theta);
    Offset at(double u, double v) => Offset(pivot.dx + u * c - v * s, pivot.dy + u * s + v * c);
    final corners = [at(0, -half), at(length, -half), at(length, half), at(0, half)];

    // The paws hold the sheet near the screen's edge: below the card the
    // squirrel peeks from behind the sheet's bottom edge, paws up over its
    // head; above the card it sits behind the top edge, paws on it.
    final high = theta < 0;
    final pawX = edge - 60;
    final u = (pawX - pivot.dx) / c;
    final edgeY = pivot.dy + u * s + (high ? -half : half) / c;
    final pawY = edgeY + (high ? 6 : -6);
    final anchor = high ? highPaw : lowPaw;
    final box = Rect.fromLTWH(
        pawX - anchor.dx * k, pawY - anchor.dy * k, squirrelSize.width * k, squirrelSize.height * k);

    Offset m(Offset p) => Offset(mirror(p.dx), p.dy);
    final squirrel = left
        ? Rect.fromLTRB(mirror(box.right), box.top, mirror(box.left), box.bottom)
        : box;
    return CoverGeometry(
      sheet: [for (final p in corners) m(p)],
      squirrel: squirrel,
      innerX: mirror(x0),
      edge: left ? 0 : screenWidth,
      high: high,
      scale: k,
    );
  }

  /// [geometry] that fits in [area] (the space between the app bar and the
  /// buttons): the card's own tilt first, then the other way (the squirrel
  /// above instead of below, or back), then a smaller squirrel; with none
  /// fitting, the one that runs out least.
  static CoverGeometry place(ReadCard card, Rect sentence, double screenWidth, Rect area) {
    CoverGeometry? best;
    for (final scale in const [squirrelScale, 1.0, 0.8]) {
      for (final tilt in [card.tilt, -card.tilt]) {
        final g = geometry(card, sentence, screenWidth, tilt: tilt, scale: scale);
        if (g.fitsIn(area)) return g;
        if (best == null || g.overflowOf(area) < best.overflowOf(area)) best = g;
      }
    }
    return best!;
  }

  /// The paw that holds the sheet, in the squirrel's drawing.
  static const lowPaw = Offset(12, 20);
  static const highPaw = Offset(14, 96);

  /// The drag offset the cover [paint] (found by [coverKey]) is drawn at.
  @visibleForTesting
  static Offset dragOffsetOf(CustomPaint paint) => (paint.painter! as _CoverPainter).offset;

  @override
  State<PaperCover> createState() => _PaperCoverState();
}

class _PaperCoverState extends State<PaperCover> with TickerProviderStateMixin {
  final _link = LayerLink();
  final _portal = OverlayPortalController();
  late final AnimationController _hide = AnimationController(
    vsync: this,
    duration: PaperCover.hideDuration,
    value: widget.hidden ? 1 : 0,
  );

  /// The drag offset of the sheet and the squirrel, in screen pixels: set by
  /// the finger, then by the spring back or the throw.
  late final AnimationController _dx = AnimationController.unbounded(vsync: this);
  late final AnimationController _dy = AnimationController.unbounded(vsync: this);

  /// The distance thrown along [_throwDirection], once let go to leave.
  late final AnimationController _throw = AnimationController.unbounded(vsync: this)..addListener(_onThrow);
  Offset _throwFrom = Offset.zero, _throwDirection = Offset.zero;

  /// Dragged off (and thrown, or being thrown): the button's hop is not run.
  bool _thrown = false;

  /// The touch-down point and the offset the drag started from: the sheet
  /// follows the finger 1:1 from the touch, as the photo panel does.
  Offset _down = Offset.zero, _dragFrom = Offset.zero;

  /// The geometry last drawn, for the gestures.
  CoverGeometry? _geometry;
  Rect? _sentence;

  /// [PaperCover.areaKey]'s box: the sheet and the squirrel stay inside it,
  /// off the app bar and the buttons.
  Rect? _area;

  /// [PaperCover.cardKey]'s box.
  Rect? _card;

  @override
  void initState() {
    super.initState();
    _portal.show();
  }

  @override
  void didUpdateWidget(PaperCover old) {
    super.didUpdateWidget(old);
    if (widget.hidden && !old.hidden && !_thrown) _hide.forward();
    if (!widget.hidden && old.hidden) {
      _hide.value = 0;
      _throw.stop();
      _thrown = false;
      _dx.value = 0;
      _dy.value = 0;
    }
  }

  @override
  void dispose() {
    _hide.dispose();
    _dx.dispose();
    _dy.dispose();
    _throw.dispose();
    super.dispose();
  }

  Offset get _offset => Offset(_dx.value, _dy.value);

  void _onThrow() {
    final at = _throwFrom + _throwDirection * _throw.value;
    _dx.value = at.dx;
    _dy.value = at.dy;
  }

  void _onPanDown(DragDownDetails d) {
    _down = d.globalPosition;
    _dx.stop();
    _dy.stop();
    _dragFrom = _offset;
  }

  void _onPanUpdate(DragUpdateDetails d) {
    final at = _dragFrom + d.globalPosition - _down;
    _dx.value = at.dx;
    _dy.value = at.dy;
  }

  void _onPanEnd(DragEndDetails d) {
    final g = _geometry, sentence = _sentence;
    if (g == null || sentence == null) return;
    final screen = MediaQuery.sizeOf(context);
    final velocity = d.velocity.pixelsPerSecond;
    final calm = MediaQuery.disableAnimationsOf(context);
    if (!PaperDrag.leaves(g, sentence, _offset, velocity, screen.width)) {
      _dx.animateWith(PaperDrag.springBack(_dx.value, velocity.dx, calm: calm));
      _dy.animateWith(PaperDrag.springBack(_dy.value, velocity.dy, calm: calm));
      return;
    }
    // Off the screen: far enough for the sheet and the squirrel to clear
    // every edge from wherever they are.
    setState(() => _thrown = true);
    _throwFrom = _offset;
    _throwDirection = PaperDrag.throwDirection(g, sentence, _offset, velocity);
    final reach = g.sheetBounds.expandToInclude(g.squirrel);
    final distance = (Offset.zero & screen).longestSide * 1.5 + reach.longestSide + _offset.distance;
    final speed = velocity.dx * _throwDirection.dx + velocity.dy * _throwDirection.dy;
    _throw.value = 0;
    _throw.animateWith(PaperDrag.throwOf(speed, distance)).whenCompleteOrCancel(() {
      if (mounted && _thrown) _hide.value = 1;
    });
    widget.onDragAway?.call();
  }

  void _measure() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final box = context.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize) return;
      final rect = box.localToGlobal(Offset.zero) & box.size;
      final holder = widget.areaKey?.currentContext?.findRenderObject() as RenderBox?;
      final area = holder == null || !holder.hasSize ? null : holder.localToGlobal(Offset.zero) & holder.size;
      final cardBox = widget.cardKey?.currentContext?.findRenderObject() as RenderBox?;
      final card = cardBox == null || !cardBox.hasSize ? null : cardBox.localToGlobal(Offset.zero) & cardBox.size;
      if (rect != _sentence || area != _area || card != _card) {
        setState(() {
          _sentence = rect;
          _area = area;
          _card = card;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    _measure();
    return CompositedTransformTarget(
      link: _link,
      child: OverlayPortal(
        controller: _portal,
        overlayChildBuilder: _overlay,
        child: widget.child,
      ),
    );
  }

  Widget _overlay(BuildContext context) {
    final sentence = _sentence;
    if (sentence == null || sentence.isEmpty) return const SizedBox.shrink();
    final screen = MediaQuery.sizeOf(context);
    final area = _area;
    final geometry = area == null
        ? PaperCover.geometry(widget.card, sentence, screen.width)
        : PaperCover.place(widget.card, sentence, screen.width, area);
    _geometry = geometry;
    final scheme = Theme.of(context).colorScheme;
    final decor = AppDecor.of(context);
    // Moved, the sheet stays off the app bar and the buttons: it is cut at
    // the area's top and bottom (never where it stands at rest).
    final rest = geometry.sheetBounds.expandToInclude(geometry.squirrel);
    final clip = area == null
        ? null
        : Rect.fromLTRB(-1e5, min(area.top, rest.top), 1e5, max(area.bottom, rest.bottom));
    final draggable = !widget.hidden && !_thrown;
    final note = _note(geometry, sentence, screen);
    // The overlay is the screen: the follower's origin is put on the
    // screen's, so the geometry's screen coordinates draw as they are while
    // the sentence's box stays the anchor.
    return Positioned(
      left: 0,
      top: 0,
      width: screen.width,
      height: screen.height,
      child: CompositedTransformFollower(
        link: _link,
        showWhenUnlinked: false,
        offset: -sentence.topLeft,
        child: Stack(children: [
          if (note != null) note,
          IgnorePointer(
            ignoring: !draggable,
            child: AnimatedBuilder(
              animation: Listenable.merge([_hide, _dx, _dy]),
              builder: (context, _) {
                if (_hide.value >= 1) return const SizedBox.shrink();
                final offset = _offset;
                final painted = CustomPaint(
                  key: PaperCover.coverKey,
                  size: screen,
                  painter: _CoverPainter(
                    geometry: geometry,
                    card: widget.card,
                    hide: _hide.value,
                    offset: offset,
                    lean: PaperDrag.leanOf(offset, screen.width),
                    paper: scheme.surfaceContainerLowest,
                    paperLine: scheme.outlineVariant,
                    shadow: scheme.shadow,
                    decor: decor,
                  ),
                );
                // Only the sheet and the squirrel take the finger
                // ([_CoverPainter.hitTest]); a touch anywhere else goes on.
                final dragged = GestureDetector(
                  behavior: HitTestBehavior.deferToChild,
                  dragStartBehavior: DragStartBehavior.down,
                  onPanDown: _onPanDown,
                  onPanUpdate: _onPanUpdate,
                  onPanEnd: _onPanEnd,
                  onPanCancel: () => _onPanEnd(DragEndDetails()),
                  child: painted,
                );
                // Always the same tree, so a drag is never lost on its way.
                return ClipRect(
                  clipper: _RectClipper(clip == null || offset == Offset.zero ? Rect.largest : clip),
                  child: dragged,
                );
              },
            ),
          ),
        ]),
      ),
    );
  }

  /// [PaperCover.note] in screen coordinates: under the card when the
  /// squirrel sits above it, else above the card; past the sheet at rest too.
  Widget? _note(CoverGeometry g, Rect sentence, Size screen) {
    final child = widget.note;
    if (child == null) return null;
    final card = _card ?? sentence.inflate(PaperCover.noteInset);
    final sheet = g.sheetBounds;
    final left = card.left + PaperCover.noteInset, width = card.width - 2 * PaperCover.noteInset;
    final content = IgnorePointer(child: child);
    if (g.high) {
      return Positioned(
        left: left,
        width: width,
        top: max(card.bottom, sheet.bottom) + PaperCover.noteGap,
        child: content,
      );
    }
    return Positioned(
      left: left,
      width: width,
      bottom: screen.height - (min(card.top, sheet.top) - PaperCover.noteGap),
      child: content,
    );
  }
}

/// Clips to a fixed [rect] (the area the moved sheet stays in).
class _RectClipper extends CustomClipper<Rect> {
  const _RectClipper(this.rect);

  final Rect rect;

  @override
  Rect getClip(Size size) => rect;

  @override
  bool shouldReclip(_RectClipper old) => old.rect != rect;
}

class _CoverPainter extends CustomPainter {
  _CoverPainter({
    required this.geometry,
    required this.card,
    required this.hide,
    required this.offset,
    required this.lean,
    required this.paper,
    required this.paperLine,
    required this.shadow,
    required this.decor,
  });

  final CoverGeometry geometry;
  final ReadCard card;
  final double hide;

  /// The drag offset and the lean that goes with it (squirrel drag).
  final Offset offset;
  final double lean;
  final Color paper;
  final Color paperLine;
  final Color shadow;
  final AppDecor decor;

  @override
  void paint(Canvas canvas, Size size) {
    final left = card.side == CoverSide.left;
    final out = left ? -1.0 : 1.0;
    // Hiding: a small hop, then off past the screen's edge.
    final t = Curves.easeInBack.transform(hide);
    final travel = (geometry.edge - geometry.innerX).abs() + geometry.squirrel.width + 40;
    final hop = sin(hide * pi) * -18;
    canvas.save();
    canvas.translate(out * travel * t + offset.dx, hop + offset.dy);
    // Dragged, it leans a little around the sheet's middle.
    if (lean != 0) {
      final pivot = geometry.sheetBounds.center;
      canvas.translate(pivot.dx, pivot.dy);
      canvas.rotate(lean);
      canvas.translate(-pivot.dx, -pivot.dy);
    }
    // The squirrel behind the sheet, its paws in front holding it.
    _inSquirrel(canvas, _body);
    _sheet(canvas);
    _inSquirrel(canvas, _paws);
    canvas.restore();
  }

  void _sheet(Canvas canvas) {
    final path = geometry.sheetPath;
    canvas.drawShadow(path, shadow.withValues(alpha: 0.5), 6, false);
    canvas.drawPath(path, Paint()..color = paper);
    // Faint ruled lines, so it reads as a sheet of paper.
    canvas.save();
    canvas.clipPath(path);
    final s = geometry.sheet;
    final along = s[1] - s[0], down = s[3] - s[0];
    final lines = (down.distance / 18).floor();
    final line = Paint()
      ..color = paperLine.withValues(alpha: 0.55)
      ..strokeWidth = 1;
    for (var i = 1; i < lines; i++) {
      final a = s[0] + down * (i / lines);
      canvas.drawLine(a, a + along, line);
    }
    canvas.restore();
    canvas.drawPath(
      path,
      Paint()
        ..color = paperLine
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  bool get _high => geometry.high;

  /// Runs [draw] in the squirrel's drawing: [PaperCover.squirrelSize], facing
  /// left; mirrored when it peeks from the left.
  void _inSquirrel(Canvas canvas, void Function(Canvas) draw) {
    final box = geometry.squirrel;
    canvas.save();
    canvas.translate(box.left, box.top);
    if (card.side == CoverSide.left) {
      canvas.translate(box.width, 0);
      canvas.scale(-1, 1);
    }
    canvas.scale(geometry.scale);
    draw(canvas);
    canvas.restore();
  }

  Paint get _ink => Paint()
    ..color = decor.squirrelInk
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.8
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;

  void _shape(Canvas canvas, Path p, Color c, {double ink = 1.8}) {
    canvas.drawPath(p, Paint()..color = c);
    canvas.drawPath(p, _ink..strokeWidth = ink);
  }

  /// The arms run from the shoulders to these paws: up over the head below
  /// the card, down in front of the belly above it; one waves goodbye while
  /// the squirrel hides.
  List<(Offset, Offset)> get _arms {
    final w = hide == 0 ? Offset.zero : Offset(6 * sin(hide * pi * 3), -10 * sin(hide * pi));
    return _high
        ? [(const Offset(34, 68), PaperCover.highPaw), (const Offset(50, 70), const Offset(42, 98) + w)]
        : [(const Offset(26, 66), PaperCover.lowPaw), (const Offset(48, 64), const Offset(52, 16) + w)];
  }

  void _body(Canvas canvas) {
    final fur = decor.squirrelFur;
    // The big bushy tail, curling up behind the body.
    final tail = Path()
      ..moveTo(52, 92)
      ..cubicTo(98, 104, 112, 46, 92, 18)
      ..cubicTo(82, 2, 60, 2, 62, 20)
      ..cubicTo(64, 32, 80, 28, 78, 20)
      ..cubicTo(90, 40, 84, 70, 56, 76)
      ..close();
    _shape(canvas, tail, decor.squirrelTail);
    canvas.drawPath(
      Path()
        ..moveTo(88, 34)
        ..cubicTo(96, 56, 88, 80, 66, 88),
      Paint()
        ..color = fur
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );

    // Body, belly and feet.
    _shape(canvas, Path()..addOval(Rect.fromCenter(center: const Offset(50, 76), width: 46, height: 54)), fur);
    canvas.drawOval(
        Rect.fromCenter(center: const Offset(42, 80), width: 24, height: 34), Paint()..color = decor.squirrelBelly);
    for (final x in const [36.0, 56.0]) {
      _shape(canvas, Path()..addOval(Rect.fromCenter(center: Offset(x, 104), width: 16, height: 9)), fur);
    }

    // Raised arms go behind the head.
    if (!_high) _armsOf(canvas);

    // Ears with tufts.
    _shape(
        canvas,
        Path()
          ..moveTo(38, 30)
          ..lineTo(44, 6)
          ..lineTo(52, 30)
          ..close(),
        fur);
    _shape(
        canvas,
        Path()
          ..moveTo(20, 30)
          ..lineTo(22, 8)
          ..lineTo(34, 26)
          ..close(),
        fur);
    canvas.drawLine(const Offset(44, 6), const Offset(46, 0), _ink);
    canvas.drawLine(const Offset(22, 8), const Offset(20, 2), _ink);

    // Head.
    _shape(canvas, Path()..addOval(Rect.fromCenter(center: const Offset(34, 42), width: 42, height: 38)), fur);

    // Muzzle, nose and the two buck teeth.
    canvas.drawOval(
        Rect.fromCenter(center: const Offset(20, 51), width: 22, height: 15), Paint()..color = decor.squirrelBelly);
    canvas.drawOval(Rect.fromCenter(center: const Offset(11, 46), width: 8, height: 6), Paint()..color = decor.squirrelInk);
    for (final x in const [14.0, 18.5]) {
      _shape(canvas, Path()..addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, 54, 4.2, 6), const Radius.circular(1))),
          Colors.white,
          ink: 1);
    }

    // Blush.
    canvas.drawCircle(const Offset(38, 52), 4.5, Paint()..color = decor.squirrelCheek.withValues(alpha: 0.8));

    // Googly eyes, one a little bigger, looking at the sentence.
    for (final (c, r) in const [(Offset(24, 36), 7.0), (Offset(39, 35), 6.0)]) {
      canvas.drawCircle(c, r, Paint()..color = Colors.white);
      canvas.drawCircle(c, r, _ink);
      final pupil = c + Offset(-r * 0.35, _high ? r * 0.25 : -r * 0.25);
      canvas.drawCircle(pupil, r * 0.5, Paint()..color = decor.squirrelInk);
      canvas.drawCircle(pupil + Offset(-r * 0.15, -r * 0.2), r * 0.16, Paint()..color = Colors.white);
    }

    if (_high) _armsOf(canvas);
  }

  void _armsOf(Canvas canvas) {
    for (final (from, to) in _arms) {
      canvas.drawLine(from, to, _ink..strokeWidth = 7);
      canvas.drawLine(
        from,
        to,
        Paint()
          ..color = decor.squirrelFur
          ..strokeWidth = 4.4
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  /// The paws, in front of the sheet.
  void _paws(Canvas canvas) {
    for (final (_, p) in _arms) {
      _shape(canvas, Path()..addOval(Rect.fromCenter(center: p, width: 12, height: 10)), decor.squirrelFur);
      for (final dx in const [-2.5, 0.0, 2.5]) {
        canvas.drawLine(p + Offset(dx, 1), p + Offset(dx, 4), _ink..strokeWidth = 1);
      }
    }
  }

  /// The finger takes the sheet or the squirrel, where they are drawn now.
  @override
  bool hitTest(Offset position) {
    if (hide > 0) return false;
    final p = PaperDrag.unmove(position, offset, lean, geometry.sheetBounds.center);
    return geometry.sheetPath.contains(p) || geometry.squirrel.contains(p);
  }

  @override
  bool shouldRepaint(_CoverPainter old) =>
      old.hide != hide ||
      old.offset != offset ||
      old.lean != lean ||
      old.geometry.sheet != geometry.sheet ||
      old.card != card ||
      old.paper != paper;
}
