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

  // Reused every frame: nothing is allocated in paint but the shaders.
  final Paint _base = Paint();
  final Paint _blob = Paint();

  // The blob's falloff: a soft, nearly Gaussian edge.
  static const List<double> _stops = <double>[0, 0.3, 0.6, 1];
  static const List<double> _alphas = <double>[1, 0.62, 0.22, 0];

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }
    final double t = clock.value;
    final GradientPalette palette = GradientPalette.lerp(from, to, mix.value);
    final Rect box = Offset.zero & size;

    // The base: a diagonal linear gradient whose angle sways slowly.
    final double angle = math.pi / 4 + 0.35 * math.sin(2 * math.pi * t);
    final Offset c = box.center;
    final Offset d =
        Offset(math.cos(angle), math.sin(angle)) * (size.longestSide / 2);
    _base.shader = ui.Gradient.linear(c - d, c + d, palette.base, <double>[
      for (var i = 0; i < palette.base.length; i++)
        i / (palette.base.length - 1),
    ]);
    canvas.drawRect(box, _base);

    // The blobs, each a radial gradient fading to nothing at its edge.
    for (var i = 0; i < blobs.length; i++) {
      final GradientBlob b = blobs[i];
      final Color color = palette.blobs[i % palette.blobs.length];
      final Offset center = b.center(size, t);
      final double r = b.radiusAt(size, t);
      _blob.shader = ui.Gradient.radial(
        center,
        r,
        <Color>[
          for (final double a in _alphas)
            color.withValues(alpha: color.a * b.opacity * a),
        ],
        _stops,
      );
      canvas.drawCircle(center, r, _blob);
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
