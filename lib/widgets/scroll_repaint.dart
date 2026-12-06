import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'section_page.dart';

/// A list item's repaint boundary that also repaints as its list scrolls.
///
/// The kit's glass is drawn by a shader that is given the glass's place on
/// screen, in pixels, when the glass is painted. A list normally puts each
/// item behind a repaint boundary and, as it scrolls, only moves the items'
/// layers: the glass in them kept being drawn where it was when last
/// painted, sliding apart from its content, over text and off photos. This
/// boundary repaints its item each time the scroll position moves, so the
/// glass is drawn where it is; at rest it still keeps each item's repaints
/// to itself, as the list's own boundaries do.
///
/// Use it for the items of a list built with `addRepaintBoundaries: false`.
class ScrollRepaintBoundary extends SingleChildRenderObjectWidget {
  const ScrollRepaintBoundary({super.key, super.child});

  /// Wraps a single lazy-list [child]: a plain [Block], a plain [Columns],
  /// an empty [SizedBox] (a gap) or a [PlainItem], which hold no glass or
  /// lens shader, gets a static [RepaintBoundary] (moved on scroll, not
  /// repainted); items with kit glass/lens shaders get a
  /// [ScrollRepaintBoundary] because `_RenderGlass`, `_RenderGlassGroup` and
  /// `RenderLiquidLens` pass `getTransformTo(null)` screen pixels to their
  /// fragment shaders during `paint()`.
  static Widget wrapOne(Widget child) =>
      (child is Block && child.plain) ||
          (child is Columns && child.plain) ||
          (child is SizedBox && child.child == null) ||
          child is PlainItem
      ? RepaintBoundary(child: child)
      : ScrollRepaintBoundary(child: child);

  /// [children], each wrapped via [wrapOne].
  static List<Widget> wrap(List<Widget> children) => <Widget>[
    for (final Widget child in children) wrapOne(child),
  ];

  @override
  RenderObject createRenderObject(BuildContext context) =>
      RenderScrollRepaintBoundary(Scrollable.maybeOf(context)?.position);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderScrollRepaintBoundary renderObject,
  ) {
    renderObject.position = Scrollable.maybeOf(context)?.position;
  }
}

/// The render object of a [ScrollRepaintBoundary].
class RenderScrollRepaintBoundary extends RenderRepaintBoundary {
  RenderScrollRepaintBoundary(this._position);

  ScrollPosition? _position;

  /// The scroll position whose moves repaint it.
  set position(ScrollPosition? value) {
    if (identical(value, _position)) {
      return;
    }
    if (attached) {
      _position?.removeListener(markNeedsPaint);
      value?.addListener(markNeedsPaint);
    }
    _position = value;
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _position?.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _position?.removeListener(markNeedsPaint);
    super.detach();
  }
}

/// A list item that holds nothing the kit draws where it is on screen (no
/// glass, no kit control): [ScrollRepaintBoundary.wrap] lets the list move
/// it as it scrolls instead of repainting it every frame.
class PlainItem extends StatelessWidget {
  const PlainItem({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}
