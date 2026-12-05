import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum/liquidum.dart';
import 'package:mini_glass/app.dart';
import 'package:mini_glass/sections/glass_section.dart';
import 'package:mini_glass/settings/app_settings.dart';
import 'package:mini_glass/widgets/art.dart';
import 'package:mini_glass/widgets/tab_scope.dart';
import 'package:mini_glass/widgets/two_row_tab_scaffold.dart';

import 'roboto.dart';

/// The background is one static photo layer behind the whole app: drawn
/// once, under the tab scaffold, never inside a page or any glass's
/// backdrop (what glass reads its look from). Round 8, Phase B: the
/// animated gradient is gone (user order 2026-12-04); the photo is the
/// one the user picked (2026-12-05), laid out like liquidum's showcase
/// lays its photo.
void main() {
  setUpAll(loadRoboto);

  testWidgets('one background photo, outside every backdrop', (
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
    final GlassTabController tabs = TabScope.of(
      tester.element(find.byType(GlassSection)),
    );
    // The background is the only full-size image of the chosen photo: the
    // Bars row thumbnails use `Photo.thumbnail` (a resized decode), so
    // this predicate is exactly the background layer.
    Finder background() => find.byWidgetPredicate(
      (Widget w) =>
          w is Image &&
          w.image is AssetImage &&
          (w.image as AssetImage).assetName ==
              'assets/photos/$backgroundPhotoName.jpg',
      skipOffstage: false,
    );
    for (var i = 0; i <= 9; i++) {
      tabs.index = i;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      final Finder photo = background();
      expect(photo, findsOneWidget, reason: 'tab $i');
      expect(
        find.ancestor(of: photo, matching: find.byType(GlassBackdrop)),
        findsNothing,
        reason: 'tab $i: the photo is inside a backdrop',
      );
      expect(
        find.ancestor(of: photo, matching: find.byType(GlassTabScaffold)),
        findsNothing,
        reason: 'tab $i: the photo is inside the scaffold',
      );
      expect(
        find.ancestor(of: photo, matching: find.byType(TwoRowTabScaffold)),
        findsNothing,
        reason: 'tab $i: the photo is inside the two-row host',
      );
    }

    // The pages are clear over the photo, but keep the kit's background
    // color for what `GlassPage`'s scroll-edge effect washes toward (its
    // shader reads the color without its alpha): white in light mode.
    tabs.index = 0;
    await tester.pump();
    final GlassPage page = tester.widget<GlassPage>(find.byType(GlassPage));
    expect(page.backgroundColor, const Color(0x00FFFFFF));

    // The last tab switch opened a pulse window (600ms); drain it (a
    // pending Timer fails the test).
    await tester.pump(const Duration(seconds: 4));
  });
}
