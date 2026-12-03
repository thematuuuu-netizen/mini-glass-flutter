/// A small, reusable animated-gradient engine in the spirit of Grabient:
/// a base linear gradient with soft radial blobs drifting over it on smooth
/// sine/cosine paths.
///
/// Its whole API is a palette, a speed and blobs:
///
/// ```dart
/// GradientClock(              // optional: one clock for every gradient
///   speed: 1,
///   child: AnimatedGradient(
///     palette: GradientPalette.aurora,
///     blobs: GradientBlob.defaults,
///   ),
/// )
/// ```
///
/// It depends on nothing but Flutter, so it can be lifted out into a
/// package of its own.
library;

export 'src/animated_gradient.dart' show AnimatedGradient, GradientClock;
export 'src/blob.dart' show GradientBlob;
export 'src/painter.dart' show GradientPainter;
export 'src/palette.dart' show GradientPalette;
