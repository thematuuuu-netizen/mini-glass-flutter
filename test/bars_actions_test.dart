// Round 8, Phase C (Fix Prompt 9): the Bars toolbar's Sort + Add capsule
// must be whole again after popping Albums — the phone showed it half-
// clipped on its left. Reproduced here FIRST, as the prompt orders; the
// workaround comes only after this test shows the defect.
//
// The measurement is design_test's: a box's rectangle cut by its
// ancestors' paint clips (`describeApproximatePaintClip`), so a capsule
// painted past a clip reads as a smaller `seen` rectangle even though
// its layout rect is unchanged.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum/liquidum.dart';
import 'package:mini_glass/app.dart';
import 'package:mini_glass/sections/glass_section.dart';
import 'package:mini_glass/widgets/tab_scope.dart';

import 'roboto.dart';

void main() {
  setUpAll(loadRoboto);

  testWidgets('the Bars Sort + Add capsule is whole again after popping Albums', (
    WidgetTester tester,
  ) async {
    tester.view
      ..devicePixelRatio = 2.75
      ..physicalSize = const Size(1220, 2712);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MiniGlassApp());
    await tester.pump();
    // The Bars tab is not mounted until we switch to it: read the
    // controller off the tab that IS showing.
    final GlassTabController tabs = TabScope.of(
      tester.element(find.byType(GlassSection)),
    );
    tabs.index = 4; // Bars
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    Rect rectOf(RenderBox box) => MatrixUtils.transformRect(
      box.getTransformTo(null),
      Offset.zero & box.size,
    );

    // What of the box survives its ancestors' paint clips.
    Rect seen(RenderBox box) {
      Rect rect = rectOf(box);
      RenderObject child = box;
      for (RenderObject? parent = box.parent;
          parent != null;
          parent = parent.parent) {
        final Rect? clip = parent.describeApproximatePaintClip(child);
        if (clip != null && parent is RenderBox && parent.attached) {
          rect = rect.intersect(
            MatrixUtils.transformRect(parent.getTransformTo(null), clip),
          );
        }
        child = parent;
      }
      return rect;
    }

    // The Sort + Add capsule: the platter of glass around the Sort item.
    Finder capsule() => find
        .ancestor(
          of: find.bySemanticsLabel('Sort'),
          matching: find.byType(Glass),
        )
        .first;
    String describe(String when) {
      final RenderBox box = tester.renderObject<RenderBox>(capsule());
      final Rect rect = rectOf(box);
      final Rect visible = seen(box);
      return '$when: capsule $rect, visible $visible';
    }

    // Whole before the push: the baseline the pop must restore.
    final String baseline = describe('before push');
    final Rect beforeRect = rectOf(
      tester.renderObject<RenderBox>(capsule()),
    );
    {
      final RenderBox box = tester.renderObject<RenderBox>(capsule());
      final Rect rect = rectOf(box);
      final Rect visible = seen(box);
      expect(
        visible.left,
        lessThanOrEqualTo(rect.left + 0.01),
        reason: 'baseline: the capsule starts clipped\n$baseline',
      );
      expect(
        visible.right,
        greaterThanOrEqualTo(rect.right - 0.01),
        reason: 'baseline: the capsule ends clipped\n$baseline',
      );
    }

    // Push Albums (root navigator, over the tab bar).
    await tester.tap(find.text('Albums'));
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    // Back to Bars.
    await tester.tap(find.bySemanticsLabel('Back'));
    // The pop's slide, then the bar springs the bottom page adopts —
    // two seconds of 50ms frames is longer than any of them.
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    final String after = describe('after pop');
    final RenderBox box = tester.renderObject<RenderBox>(capsule());
    final Rect rect = rectOf(box);
    final Rect visible = seen(box);

    // Nothing of the capsule is cut by any ancestor clip …
    expect(
      visible.left,
      lessThanOrEqualTo(rect.left + 0.01),
      reason: 'the capsule is clipped on its left\n$baseline\n$after',
    );
    expect(
      visible.right,
      greaterThanOrEqualTo(rect.right - 0.01),
      reason: 'the capsule is clipped on its right\n$baseline\n$after',
    );
    expect(
      visible.top,
      lessThanOrEqualTo(rect.top + 0.01),
      reason: 'the capsule is clipped on its top\n$baseline\n$after',
    );
    expect(
      visible.bottom,
      greaterThanOrEqualTo(rect.bottom - 0.01),
      reason: 'the capsule is clipped on its bottom\n$baseline\n$after',
    );
    // … and it sits where it sat before the push (same slot, same width).
    expect(
      rect.left,
      closeTo(beforeRect.left, 0.5),
      reason: 'the capsule moved on the bar\n$baseline\n$after',
    );
    expect(
      rect.width,
      closeTo(beforeRect.width, 0.5),
      reason: 'the capsule changed width\n$baseline\n$after',
    );
  });
}
