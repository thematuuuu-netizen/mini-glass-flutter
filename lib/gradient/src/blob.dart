import 'dart:math' as math;
import 'dart:ui' show Offset, Size;

import 'package:flutter/foundation.dart';

/// A soft radial blob that drifts over the base gradient on a smooth
/// sine/cosine path and gently breathes (grows and shrinks).
///
/// All motion is a whole number of [cycles] per loop of the clock, so the
/// animation loops without a seam.
@immutable
class GradientBlob {
  /// A blob centered at ([x], [y]), fractions of the box.
  const GradientBlob({
    required this.x,
    required this.y,
    required this.radius,
    this.driftX = 0.12,
    this.driftY = 0.12,
    this.cycles = 1,
    this.phase = 0,
    this.breathe = 0.08,
    this.opacity = 0.9,
  }) : assert(cycles >= 1);

  /// Where the blob rests, as fractions of the box's width and height.
  final double x;
  final double y;

  /// Its radius, as a fraction of the box's longest side.
  final double radius;

  /// How far it drifts from where it rests, as fractions of the box.
  final double driftX;
  final double driftY;

  /// How many times it goes round its path per loop of the clock.
  final int cycles;

  /// Where on its path it starts (radians).
  final double phase;

  /// How much its radius grows and shrinks, as a fraction of [radius].
  final double breathe;

  /// The opacity of its center; its edge fades to nothing.
  final double opacity;

  /// Its center in a box of [size] at time [t] (0 to 1 over a loop).
  Offset center(Size size, double t) {
    final double a = 2 * math.pi * cycles * t + phase;
    return Offset(
      (x + driftX * math.sin(a)) * size.width,
      // A different phase across and down makes the path a loop, not a line.
      (y + driftY * math.cos(a * 1.0 + phase * 0.7)) * size.height,
    );
  }

  /// Its radius in a box of [size] at time [t].
  double radiusAt(Size size, double t) {
    final double a = 2 * math.pi * cycles * t + phase * 1.3;
    return radius * size.longestSide * (1 + breathe * math.sin(a));
  }

  /// Six blobs spread over the box, with periods of a half and a third of
  /// the loop (with the default 60 s loop: 30 s and 20 s).
  static const List<GradientBlob> defaults = <GradientBlob>[
    GradientBlob(x: 0.12, y: 0.18, radius: 0.36, cycles: 2, phase: 0.0),
    GradientBlob(x: 0.52, y: 0.10, radius: 0.32, cycles: 3, phase: 1.9),
    GradientBlob(x: 0.88, y: 0.22, radius: 0.34, cycles: 2, phase: 3.7),
    GradientBlob(x: 0.30, y: 0.82, radius: 0.38, cycles: 3, phase: 0.9),
    GradientBlob(x: 0.74, y: 0.78, radius: 0.36, cycles: 2, phase: 5.1),
    GradientBlob(
      x: 0.50,
      y: 0.50,
      radius: 0.26,
      cycles: 3,
      phase: 2.6,
      driftX: 0.2,
      driftY: 0.18,
      opacity: 0.75,
    ),
  ];

  @override
  bool operator ==(Object other) =>
      other is GradientBlob &&
      other.x == x &&
      other.y == y &&
      other.radius == radius &&
      other.driftX == driftX &&
      other.driftY == driftY &&
      other.cycles == cycles &&
      other.phase == phase &&
      other.breathe == breathe &&
      other.opacity == opacity;

  @override
  int get hashCode => Object.hash(
    x,
    y,
    radius,
    driftX,
    driftY,
    cycles,
    phase,
    breathe,
    opacity,
  );
}
