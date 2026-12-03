import 'package:flutter/widgets.dart';

/// Whether the user is doing something: a finger on the screen, or
/// something scrolling (a drag, or the glide after it).
///
/// The kit's rule (its AGENTS.md, "Rendering and performance"): nothing may
/// keep scheduling frames while nothing on screen changes; its backdrop
/// sampling follows drawn frames. The kit's own showcase draws no frames at
/// rest. The app's one continuous animation is the gradient, so the
/// gradient runs only while this reports activity: at rest no frame is
/// drawn, so the GPU does no work and no glass re-reads its backdrop.
///
/// It needs no timer and no polling: it listens to the pointer events and
/// scroll notifications that pass through it anyway.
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
  // Fingers on the screen.
  final Set<int> _pointers = <int>{};
  // What is scrolling (each scrollable between its start and end).
  final Set<BuildContext> _scrolling = <BuildContext>{};
  bool _active = false;

  void _update() {
    // A scrollable gone while it scrolled sends no end.
    _scrolling.removeWhere((BuildContext c) => !c.mounted);
    final bool active = _pointers.isNotEmpty || _scrolling.isNotEmpty;
    if (active != _active) {
      setState(() => _active = active);
    }
  }

  bool _onScroll(ScrollNotification n) {
    final BuildContext? context = n.context;
    if (context != null) {
      if (n is ScrollStartNotification) {
        _scrolling.add(context);
        _update();
      } else if (n is ScrollEndNotification) {
        _scrolling.remove(context);
        _update();
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (PointerDownEvent e) {
        _pointers.add(e.pointer);
        _update();
      },
      onPointerUp: (PointerUpEvent e) {
        _pointers.remove(e.pointer);
        _update();
      },
      onPointerCancel: (PointerCancelEvent e) {
        _pointers.remove(e.pointer);
        _update();
      },
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: widget.builder(context, _active, widget.child),
      ),
    );
  }
}
