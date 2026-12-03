import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum/liquidum.dart';
import 'package:mini_glass/main.dart';
import 'package:mini_glass/sections/glass_section.dart';

/// The POCO X6 Pro's screen in logical pixels (1220 x 2712 at 2.75), held
/// both ways: every section, scrolled to its end, lays out without
/// overflowing in portrait and in landscape.
void main() {
  const double ratio = 2.75;
  const Map<String, Size> screens = <String, Size>{
    'portrait': Size(1220 / ratio, 2712 / ratio),
    'landscape': Size(2712 / ratio, 1220 / ratio),
  };

  for (final MapEntry<String, Size> screen in screens.entries) {
    testWidgets('every section lays out in ${screen.key}', (
      WidgetTester tester,
    ) async {
      tester.view
        ..devicePixelRatio = ratio
        ..physicalSize = screen.value * ratio;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const MiniGlassApp());
      await tester.pump();
      final GlassTabController tabs = GlassTabScaffold.of(
        tester.element(find.byType(GlassSection)),
      );

      // Nine sections, then the search tab.
      for (var i = 0; i <= 9; i++) {
        tabs.index = i;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull, reason: 'tab $i');
        // Scroll the page to its end, building every row on the way.
        for (var k = 0; k < 12; k++) {
          final Finder list = find.byType(ListView).hitTestable();
          if (list.evaluate().isEmpty) {
            break;
          }
          await tester.drag(list.first, const Offset(0, -500));
          await tester.pump(const Duration(milliseconds: 100));
        }
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull, reason: 'tab $i scrolled');
      }
    });
  }
}
