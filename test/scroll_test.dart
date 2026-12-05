import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mini_glass/main.dart';
import 'package:mini_glass/sections/controls_section.dart';
import 'package:mini_glass/sections/glass_section.dart';
import 'package:mini_glass/widgets/tab_scope.dart';

import 'roboto.dart';

/// The kit's glass draws itself where it was on screen when it was last
/// painted (its shader is given its place on screen, in pixels). So glass
/// that scrolls must be painted again at each new place; if it is only
/// moved, it is drawn where it was, apart from its content.
///
/// Drags each page as a finger would, frame by frame, and counts the glass
/// on screen that were painted at their new place in each frame. Results go
/// to scroll.txt, which CI reports as a notice.
void main() {
  setUpAll(loadRoboto);
  final List<String> report = <String>[];
  tearDownAll(() => File('scroll.txt').writeAsStringSync('${report.join('\n')}\n'));

  for (final (String name, int tab, Type section) in <(String, int, Type)>[
    ('Glass', 0, GlassSection),
    ('Controls', 2, ControlsSection),
  ]) {
    testWidgets('$name page: glass is painted where it scrolls to', (
      WidgetTester tester,
    ) async {
      const double ratio = 2.75;
      tester.view
        ..devicePixelRatio = ratio
        ..physicalSize = const Size(1220, 2712);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const MiniGlassApp());
      await tester.pump();
      TabScope.of(tester.element(find.byType(GlassSection))).index =
          tab;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      final Finder list = find
          .descendant(of: find.byType(section), matching: find.byType(Viewport))
          .first;
      final RenderObject viewport = tester.renderObject(list);
      final Rect screen = Offset.zero & tester.view.physicalSize / ratio;

      bool inList(RenderObject o) {
        for (RenderObject? p = o; p != null; p = p.parent) {
          if (identical(p, viewport)) {
            return true;
          }
        }
        return false;
      }

      // The kit's glass and glass groups (the render objects that draw).
      bool draws(RenderObject o) {
        final String type = o.runtimeType.toString();
        return type == '_RenderGlass' || type == '_RenderGlassGroup';
      }

      Set<RenderObject> onScreen() {
        final Set<RenderObject> found = <RenderObject>{};
        void visit(RenderObject o) {
          if (draws(o) && o is RenderBox && o.hasSize) {
            final Rect r = MatrixUtils.transformRect(
              o.getTransformTo(null),
              Offset.zero & o.size,
            );
            if (r.overlaps(screen)) {
              found.add(o);
            }
          }
          o.visitChildren(visit);
        }

        visit(viewport);
        return found;
      }

      final Set<RenderObject> painted = <RenderObject>{};
      debugOnProfilePaint = (RenderObject o) {
        if (draws(o) && inList(o)) {
          painted.add(o);
        }
      };
      addTearDown(() => debugOnProfilePaint = null);

      // A finger on the list's left edge (clear of the glass), dragging up
      // 12pt a frame.
      final Offset start = tester.getTopLeft(list) + const Offset(8, 500);
      final TestGesture finger = await tester.startGesture(start);
      await tester.pump(const Duration(milliseconds: 16));
      var frames = 0;
      var shown = 0;
      var repainted = 0;
      for (var i = 0; i < 30; i++) {
        painted.clear();
        await finger.moveBy(const Offset(0, -12));
        await tester.pump(const Duration(milliseconds: 16));
        final Set<RenderObject> now = onScreen();
        if (now.isEmpty) {
          continue;
        }
        frames++;
        shown += now.length;
        repainted += now.intersection(painted).length;
      }
      await finger.up();
      await tester.pump(const Duration(seconds: 1));
      // The drag opened a flow window (3s); drain it (a pending Timer
      // fails the test).
      await tester.pump(const Duration(seconds: 4));
      debugOnProfilePaint = null;

      report.add(
        '$name page, $frames scroll frames: glass painted at its new place '
        '$repainted of $shown',
      );
      expect(frames, greaterThan(0));
      expect(repainted, shown, reason: report.last);
    });
  }
}
