import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum/liquidum.dart';
import 'package:mini_glass/app.dart';
import 'package:mini_glass/settings/app_settings.dart';

import 'roboto.dart';

/// The Glass page shows one size at a time: the kit's size comparison
/// (example/lib/native_glass.dart, `glassSets['sizes']`), capsules 300pt
/// wide and 30, 44, 62 or 100pt high, picked with a segmented control. The
/// kit's glass takes its child's size and does not animate it, so the new
/// size is there on the next frame.
void main() {
  setUpAll(loadRoboto);

  testWidgets('size switcher: one glass, the kit sizes, no animation', (
    WidgetTester tester,
  ) async {
    tester.view
      ..devicePixelRatio = 2.75
      ..physicalSize = const Size(1220, 2712);
    addTearDown(tester.view.reset);
    final AppSettings settings = AppSettings();
    addTearDown(settings.dispose);

    await tester.pumpWidget(MiniGlassApp(settings: settings));
    await tester.pump();

    final Finder control = find.byType(GlassSegmentedControl<int>);
    expect(control, findsOneWidget);
    Size sized() => tester.getSize(
      find.descendant(
        of: find.ancestor(
          of: find.byWidgetPredicate(
            (Widget w) =>
                w is SizedBox &&
                w.width == 300 &&
                <double>[30, 44, 62, 100].contains(w.height),
          ),
          matching: find.byType(Glass),
        ),
        matching: find.byType(SizedBox),
      ).first,
    );
    expect(sized(), const Size(300, 62), reason: 'starts at Large');
    for (final (String label, double height) in const <(String, double)>[
      ('Small', 30),
      ('Medium', 44),
      ('Very Large', 100),
      ('Large', 62),
    ]) {
      await tester.tap(find.descendant(of: control, matching: find.text(label)));
      await tester.pump();
      expect(sized(), Size(300, height), reason: label);
      // Exactly one piece of glass shows the size.
      expect(
        find.ancestor(
          of: find.byWidgetPredicate(
            (Widget w) => w is SizedBox && w.width == 300,
          ),
          matching: find.byType(Glass),
        ),
        findsOneWidget,
        reason: label,
      );
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(microseconds: 16667));
      }
    }
  });
}
