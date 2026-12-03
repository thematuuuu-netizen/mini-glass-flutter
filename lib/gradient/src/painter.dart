import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

import 'blob.dart';
import 'palette.dart';

/// Paints the base linear gradient and the drifting blobs, at the clock's
/// time. Repaints when the clock ticks without rebuilding any widget.
class GradientPainter extends CustomPainter {
  /// A painter driven by [clock] (0 to 1 over a loop), showing the palette
  /// [mix] of the way from [from] to [to].
  GradientPainter({
    required this.clock,
    required this.mix,
    required this.from,
    required this.to,
    required this.blobs,
    required Listenable repaint,
  }) : super(repaint: repaint);

  /// The time, 0 to 1 over a loop.
  final ValueListenable<double> clock;

  /// How far the palette has moved from [from] to [to].
  final ValueListenable<double> mix;

  final GradientPalette from;
  final GradientPalette to;
  final List<GradientBlob> blobs;

  // Reused every frame. The shaders are made once for the colors at unit
  // size around the origin, and each frame only moves, turns and scales
  // the canvas under them: the same gradients, with nothing allocated per
  // frame (but while the palette crossfades, when the colors change).
  final Paint _base = Paint();
  final List<Paint> _blobs = <Paint>[];
  double? _shadersMix;

  // The blob's falloff: a soft, nearly Gaussian edge.
  static const List<double> _stops = <double>[0, 0.3, 0.6, 1];
  static const List<double> _alphas = <double>[1, 0.62, 0.22, 0];

  void _makeShaders(GradientPalette palette) {
    // Along x from -1 to 1: the base gradient's axis before it is turned.
    _base.shader = ui.Gradient.linear(
      const Offset(-1, 0),
      const Offset(1, 0),
      palette.base,
      <double>[
        for (var i = 0; i < palette.base.length; i++)
          i / (palette.base.length - 1),
      ],
    );
    _blobs.clear();
    for (var i = 0; i < blobs.length; i++) {
      final GradientBlob b = blobs[i];
      final Color color = palette.blobs[i % palette.blobs.length];
      _blobs.add(
        Paint()
          ..shader = ui.Gradient.radial(
            Offset.zero,
            1,
            <Color>[
              for (final double a in _alphas)
                color.withValues(alpha: color.a * b.opacity * a),
            ],
            _stops,
          ),
      );
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }
    final double t = clock.value;
    final double m = mix.value;
    if (_shadersMix != m) {
      _shadersMix = m;
      _makeShaders(GradientPalette.lerp(from, to, m));
    }
    final Rect box = Offset.zero & size;

    // The base: a diagonal linear gradient whose angle sways slowly, from
    // c - d to c + d (d: half the longest side, at the angle).
    final double angle = math.pi / 4 + 0.35 * math.sin(2 * math.pi * t);
    final double half = size.longestSide / 2;
    canvas
      ..save()
      ..clipRect(box, doAntiAlias: false)
      ..translate(box.center.dx, box.center.dy)
      ..rotate(angle)
      ..scale(half)
      // Covers the box however it is turned (its corners are within
      // sqrt(2) half-sides of the center).
      ..drawRect(const Rect.fromLTRB(-1.5, -1.5, 1.5, 1.5), _base)
      ..restore();

    // The blobs, each a radial gradient fading to nothing at its edge.
    for (var i = 0; i < blobs.length; i++) {
      final GradientBlob b = blobs[i];
      final Offset center = b.center(size, t);
      final double r = b.radiusAt(size, t);
      if (r <= 0) {
        continue;
      }
      canvas
        ..save()
        ..translate(center.dx, center.dy)
        ..scale(r)
        ..drawCircle(Offset.zero, 1, _blobs[i])
        ..restore();
    }
  }

  @override
  bool shouldRepaint(GradientPainter oldDelegate) =>
      oldDelegate.clock != clock ||
      oldDelegate.mix != mix ||
      oldDelegate.from != from ||
      oldDelegate.to != to ||
      !listEquals(oldDelegate.blobs, blobs);
}
