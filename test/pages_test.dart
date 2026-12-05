import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum/liquidum.dart';
// The kit's hook, for tests, called as each backdrop sample starts.
// ignore: implementation_imports
import 'package:liquidum/src/frame_sampler.dart' show FrameSampler;
import 'package:mini_glass/main.dart';
import 'package:mini_glass/sections/glass_section.dart';
import 'package:mini_glass/widgets/scroll_repaint.dart';
import 'package:mini_glass/widgets/tab_scope.dart';

import 'roboto.dart';

/// Per page, on a phone in portrait (the POCO X6 Pro's 1220 x 2712 at
/// 2.75): how much glass is built and on screen, how many light-or-dark
/// labels read the backdrop, and, while a finger drags the page, how many
/// glass draws (shader passes) each frame takes, how many list items are
/// repainted each frame and how many of those hold no glass, and the
/// backdrop samples a second. Results go to pages.txt (a CI notice).
void main() {
  setUpAll(loadRoboto);

  testWidgets('per-page glass, labels, draws and repaints', (
    WidgetTester tester,
  ) async {
    const double ratio = 2.75;
    tester.view
      ..devicePixelRatio = ratio
      ..physicalSize = const Size(1220, 2712);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MiniGlassApp());
    await tester.pump();
    final GlassTabController tabs = TabScope.of(
      tester.element(find.byType(GlassSection)),
    );
    final Rect screen = Offset.zero & tester.view.physicalSize / ratio;

    bool isGlass(RenderObject o) {
      final String type = o.runtimeType.toString();
      return type == '_RenderGlass' || type == '_RenderGlassGroup';
    }

    bool holdsGlass(RenderObject o) {
      var found = false;
      void visit(RenderObject c) {
        if (found) {
          return;
        }
        if (isGlass(c)) {
          found = true;
          return;
        }
        c.visitChildren(visit);
      }

      visit(o);
      return found;
    }

    var glassDraws = 0;
    var barDraws = 0;
    var items = 0;
    var plainItems = 0;
    debugOnProfilePaint = (RenderObject o) {
      if (isGlass(o)) {
        glassDraws++;
      }
      // The kit's tab bar renderer (each row of the portrait bar is one).
      if (o.runtimeType.toString() == '_RenderGlassTabBar') {
        barDraws++;
      }
      if (o is RenderScrollRepaintBoundary) {
        items++;
        if (!holdsGlass(o)) {
          plainItems++;
        }
      }
    };
    addTearDown(() => debugOnProfilePaint = null);
    var rebuilds = 0;
    debugOnRebuildDirtyWidget = (Element e, bool builtOnce) => rebuilds++;
    addTearDown(() => debugOnRebuildDirtyWidget = null);
    var samples = 0;
    FrameSampler.debugOnSample = (_) => samples++;
    addTearDown(() => FrameSampler.debugOnSample = null);

    const List<String> names = <String>[
      'Glass',
      'Buttons',
      'Controls',
      'Tab Bar',
      'Bars',
      'Menus',
      'Date',
      'Sheets',
      'Settings',
      'Search',
    ];
    final List<String> report = <String>[
      'page: glass built / on screen; labels reading the backdrop; '
          'compositor layers at rest; per drag '
          'frame: glass draws, list items repainted (holding no glass), '
          'widgets rebuilt, tab bar paints; samples/s while dragging',
    ];
    for (var tab = 0; tab < names.length; tab++) {
      tabs.index = tab;
      await tester.pump();
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(microseconds: 16667));
      }

      var built = 0;
      var shown = 0;
      for (final Element e in find.byType(Glass).evaluate()) {
        built++;
        final RenderObject? box = e.renderObject;
        if (box is RenderBox && box.attached && box.hasSize) {
          final Rect r = MatrixUtils.transformRect(
            box.getTransformTo(null),
            Offset.zero & box.size,
          );
          if (r.overlaps(screen)) {
            shown++;
          }
        }
      }
      final int labels = find.byType(GlassBrightness).evaluate().length;
      // Compositor layers in the drawn scene (each repaint boundary,
      // backdrop filter, clip and offset is one).
      var layers = 0;
      void countLayers(Layer layer) {
        layers++;
        if (layer is ContainerLayer) {
          for (Layer? c = layer.firstChild; c != null; c = c.nextSibling) {
            countLayers(c);
          }
        }
      }

      countLayers(tester.binding.renderViews.first.debugLayer!);

      // A finger on the left edge, dragging up 4pt a frame for a second.
      final TestGesture finger = await tester.startGesture(
        const Offset(6, 620),
      );
      await tester.pump(const Duration(microseconds: 16667));
      glassDraws = 0;
      barDraws = 0;
      items = 0;
      plainItems = 0;
      rebuilds = 0;
      samples = 0;
      const int frames = 60;
      for (var i = 0; i < frames; i++) {
        await finger.moveBy(const Offset(0, -4));
        await tester.pump(const Duration(microseconds: 16667));
      }
      final double draws = glassDraws / frames;
      final double repainted = items / frames;
      final double plain = plainItems / frames;
      final double rebuilt = rebuilds / frames;
      final double bars = barDraws / frames;
      final int sampled = samples;
      await finger.up();
      for (var i = 0; i < 120; i++) {
        await tester.pump(const Duration(microseconds: 16667));
      }
      report.add(
        '${names[tab]}: $built / $shown; $labels; $layers layers; '
        '${draws.toStringAsFixed(1)}, ${repainted.toStringAsFixed(1)} '
        '(${plain.toStringAsFixed(1)}), ${rebuilt.toStringAsFixed(1)}, '
        '${bars.toStringAsFixed(1)}; '
        '$sampled/s',
      );
    }
    debugOnProfilePaint = null;
    debugOnRebuildDirtyWidget = null;
    FrameSampler.debugOnSample = null;
    File('pages.txt').writeAsStringSync('${report.join('\n')}\n');
    // ignore: avoid_print
    print(report.join('\n'));

    // The tab switch and the scrolls opened run windows; drain them (a
    // pending Timer fails the test).
    await tester.pump(const Duration(seconds: 4));
  });
}
