import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Whether something the user does is moving: a finger moving on the screen,
/// or something scrolling (a drag that moves, or the glide after it). A
/// finger that touches, or rests, moves nothing.
///
/// The kit's rule (its AGENTS.md, "Rendering and performance"): nothing may
/// keep scheduling frames while nothing on screen changes; its backdrop
/// sampling follows drawn frames. The kit's own showcase draws no frames at
/// rest. The app's one continuous animation is the gradient, so the
/// gradient runs only while this reports activity: at rest, and under a
/// still finger, no frame is drawn for it, so the GPU does no work for it
/// and no glass re-reads its backdrop for it.
///
/// It needs no timer and no polling: it listens to the pointer moves and
/// scroll updates that pass through it anyway, and after each drawn frame
/// looks whether anything moved since the last one; when nothing did, it
/// reports rest (one frame after the last movement).
class Activity extends StatefulWidget {
  const Activity({super.key, required this.builder, required this.child});

  /// Builds with whether the user is active; [child] passed through as is.
  final Widget Function(BuildContext context, bool active, Widget child)
  builder;

  final Widget child;

  @override
  State<Activity> createState() => _ActivityState();
}

class _ActivityState extends State<Activity> {
  // Whether anything moved since the last drawn frame was checked.
  bool _moved = false;
  bool _active = false;
  bool _checking = false;

  void _move() {
    _moved = true;
    if (!_active) {
      setState(() => _active = true);
    }
    _watch();
  }

  // After the next drawn frame: rest if nothing moved since this check.
  void _watch() {
    if (_checking) {
      return;
    }
    _checking = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _checking = false;
      if (!mounted) {
        return;
      }
      if (_moved) {
        _moved = false;
        _watch();
      } else if (_active) {
        setState(() => _active = false);
      }
    });
  }

  bool _onScroll(ScrollNotification n) {
    if (n is ScrollUpdateNotification && (n.scrollDelta ?? 0) != 0) {
      _move();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerMove: (PointerMoveEvent e) {
        if (e.delta != Offset.zero) {
          _move();
        }
      },
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: widget.builder(context, _active, widget.child),
      ),
    );
  }
}
