import 'dart:math';
import 'dart:ui';

import 'package:flutter/physics.dart';

import 'paper_cover.dart';

/// The physics of dragging the squirrel and its sheet off a read card
/// (squirrel drag, owner 2026-11-27). Like the Words screen's photo panel
/// (`settle` in photo_panel_stops.dart), the sheet follows the finger 1:1 and the release
/// velocity decides; unlike it, what moves after the release is a
/// simulation started with that velocity: a spring back to the sheet's
/// place, or a throw past the screen's edge. Pure: no widgets, no state.
abstract final class PaperDrag {
  /// Under this share of its first overlap with the sentence the sheet no
  /// longer hides it: released there, it goes.
  static const leaveShare = 0.35;

  /// A release at least this fast (px/s) away from the sentence throws the
  /// sheet off when it would come to rest past [leaveShare].
  static const flingSpeed = 700.0;

  /// How far ahead (s) a fling's velocity is followed to see where it lands.
  static const flingLookahead = 0.25;

  /// The slowest a thrown sheet leaves (px/s), and how much faster it gets.
  static const throwSpeed = 1600.0;
  static const throwAcceleration = 2400.0;

  /// The lean (radians) per screen width of drag: a slight swing as the
  /// squirrel is pulled sideways.
  static const lean = 0.12;

  /// The spring back: a little overshoot; with reduced motion none.
  static const spring = SpringDescription(mass: 1, stiffness: 420, damping: 26);
  static final calmSpring = SpringDescription.withDampingRatio(mass: 1, stiffness: 420, ratio: 1);

  /// The lean for a drag [offset] on a screen [screenWidth] wide.
  static double leanOf(Offset offset, double screenWidth) =>
      (offset.dx / max(screenWidth, 1)).clamp(-1.0, 1.0) * lean;

  /// Where a point [p] of the moved sheet was before the move: [offset],
  /// turned by [angle] around [pivot] (the sheet's middle at rest).
  static Offset unmove(Offset p, Offset offset, double angle, Offset pivot) {
    final q = p - offset - pivot;
    final c = cos(-angle), s = sin(-angle);
    return Offset(q.dx * c - q.dy * s, q.dy * c + q.dx * s) + pivot;
  }

  /// How much of [sentence] the sheet of [g] covers, moved by [offset]
  /// (and leaning with it), against how much it covers at rest; 1 at rest.
  static double coverShare(CoverGeometry g, Rect sentence, Offset offset, double screenWidth) {
    final path = g.sheetPath;
    final pivot = g.sheetBounds.center;
    final angle = leanOf(offset, screenWidth);
    const cols = 32, rows = 8;
    var rest = 0, moved = 0;
    for (var i = 0; i < cols; i++) {
      for (var j = 0; j < rows; j++) {
        final p = Offset(sentence.left + sentence.width * (i + 0.5) / cols,
            sentence.top + sentence.height * (j + 0.5) / rows);
        if (path.contains(p)) rest++;
        if (path.contains(unmove(p, offset, angle, pivot))) moved++;
      }
    }
    return rest == 0 ? 0 : moved / rest;
  }

  /// A release at [offset] with [velocity] (px/s): true when the sheet goes
  /// (it hides under [leaveShare] of the sentence, or a fling would take it
  /// there), false when it springs back.
  static bool leaves(CoverGeometry g, Rect sentence, Offset offset, Offset velocity, double screenWidth) {
    if (coverShare(g, sentence, offset, screenWidth) < leaveShare) return true;
    if (velocity.distance < flingSpeed) return false;
    // Only a fling away from the sentence: one across it springs back.
    final away = g.sheetBounds.center + offset - sentence.center;
    if (away.dx * velocity.dx + away.dy * velocity.dy <= 0) return false;
    final landing = offset + velocity * flingLookahead;
    return coverShare(g, sentence, landing, screenWidth) < leaveShare;
  }

  /// The way a leaving sheet is thrown: along a fast release, else straight
  /// out from the sentence towards where the sheet is.
  static Offset throwDirection(CoverGeometry g, Rect sentence, Offset offset, Offset velocity) {
    if (velocity.distance >= flingSpeed) return velocity / velocity.distance;
    var away = g.sheetBounds.center + offset - sentence.center;
    if (away.distance < 1) away = Offset(g.edge > sentence.center.dx ? 1 : -1, 0);
    return away / away.distance;
  }

  /// The throw along its direction: from 0, at least [throwSpeed] (more
  /// with a faster release), speeding up, done after [distance].
  static Simulation throwOf(double releaseSpeed, double distance) =>
      GravitySimulation(throwAcceleration, 0, distance, max(releaseSpeed, throwSpeed));

  /// One axis of the spring back from [from] to 0 with [velocity]; [calm]
  /// (reduced motion) drops the velocity, so it only moves back.
  static Simulation springBack(double from, double velocity, {required bool calm}) =>
      SpringSimulation(calm ? calmSpring : spring, from, 0, calm ? 0 : velocity, snapToEnd: true);
}
