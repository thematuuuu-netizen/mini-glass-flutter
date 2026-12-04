import 'package:flutter/widgets.dart';

import '../../debug/rebuild_counter.dart';

import 'blob.dart';
import 'painter.dart';
import 'palette.dart';

/// One clock for every [AnimatedGradient] below it: a single
/// [AnimationController] that loops every `period / speed`.
///
/// Gradients under the same clock move in step, so switching between pages
/// that each show one is seamless. With Reduce Motion on (or [running]
/// off) the clock stops and the gradients hold still.
class GradientClock extends StatefulWidget {
  /// A clock for the gradients in [child].
  const GradientClock({
    super.key,
    this.period = const Duration(seconds: 60),
    this.speed = 1,
    this.running = true,
    required this.child,
  }) : assert(speed > 0);

  /// One loop at [speed] 1. Blobs go round their paths a whole number of
  /// times per loop (see [GradientBlob.cycles]).
  final Duration period;

  /// How fast time runs: 2 is twice as fast.
  final double speed;

  /// Whether the gradients move.
  final bool running;

  final Widget child;

  /// The closest clock's time (0 to 1 over a loop), if any.
  static Animation<double>? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_ClockScope>()?.clock;

  @override
  State<GradientClock> createState() => _GradientClockState();
}

class _GradientClockState extends State<GradientClock>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _duration,
  );

  Duration get _duration => Duration(
    microseconds: (widget.period.inMicroseconds / widget.speed).round(),
  );

  void _sync() {
    final bool still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _controller.duration = _duration;
    if (widget.running && !still) {
      // Continues from where it is, at the new pace.
      _controller.repeat();
    } else {
      _controller.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(GradientClock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.period != widget.period ||
        oldWidget.speed != widget.speed ||
        oldWidget.running != widget.running) {
      _sync();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    RebuildCounter.record(GradientClock);
    return _ClockScope(clock: _controller, child: widget.child);
  }
}

class _ClockScope extends InheritedWidget {
  const _ClockScope({required this.clock, required super.child});

  final Animation<double> clock;

  @override
  bool updateShouldNotify(_ClockScope oldWidget) => clock != oldWidget.clock;
}

/// A professional animated gradient: a base linear gradient with soft
/// radial [blobs] drifting and breathing over it, in a [palette].
///
/// ```dart
/// AnimatedGradient(palette: GradientPalette.aurora)
/// ```
///
/// It fills its box. It follows the closest [GradientClock], or runs a
/// clock of its own at [speed]. A change of [palette] crossfades to the new
/// colors. Each frame is only repainted: no widget is rebuilt.
class AnimatedGradient extends StatefulWidget {
  /// A gradient in [palette].
  const AnimatedGradient({
    super.key,
    this.palette = GradientPalette.ember,
    this.blobs = GradientBlob.defaults,
    this.speed = 1,
    this.paletteDuration = const Duration(milliseconds: 700),
  }) : assert(speed > 0);

  /// The colors.
  final GradientPalette palette;

  /// The blobs over the base gradient.
  final List<GradientBlob> blobs;

  /// How fast its own clock runs, when there is no [GradientClock] above.
  final double speed;

  /// How long a change of [palette] takes.
  final Duration paletteDuration;

  @override
  State<AnimatedGradient> createState() => _AnimatedGradientState();
}

class _AnimatedGradientState extends State<AnimatedGradient>
    with TickerProviderStateMixin {
  // Its own clock, only made when there is no GradientClock above.
  AnimationController? _own;
  late final AnimationController _mix = AnimationController(
    vsync: this,
    duration: widget.paletteDuration,
    value: 1,
  );
  late GradientPalette _from = widget.palette;
  late GradientPalette _to = widget.palette;

  Animation<double>? _clock;
  Listenable? _repaint;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final Animation<double> clock =
        GradientClock.maybeOf(context) ?? _ownClock();
    if (clock != _clock) {
      _clock = clock;
      _repaint = Listenable.merge(<Listenable>[clock, _mix]);
    }
  }

  Animation<double> _ownClock() => _own ??= AnimationController(
    vsync: this,
    duration: Duration(milliseconds: (60000 / widget.speed).round()),
  )..repeat();

  @override
  void didUpdateWidget(AnimatedGradient oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.palette != widget.palette) {
      // Crossfade from wherever the colors are now.
      _from = GradientPalette.lerp(_from, _to, _mix.value);
      _to = widget.palette;
      _mix
        ..duration = widget.paletteDuration
        ..forward(from: 0);
    }
    if (oldWidget.speed != widget.speed && _own != null) {
      _own!
        ..duration = Duration(milliseconds: (60000 / widget.speed).round())
        ..repeat();
    }
  }

  @override
  void dispose() {
    _own?.dispose();
    _mix.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        painter: GradientPainter(
          clock: _clock!,
          mix: _mix,
          from: _from,
          to: _to,
          blobs: widget.blobs,
          repaint: _repaint!,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}
