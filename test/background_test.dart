import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum/liquidum.dart';
import 'package:mini_glass/app.dart';
import 'package:mini_glass/gradient/gradient.dart';
import 'package:mini_glass/sections/glass_section.dart';
import 'package:mini_glass/settings/app_settings.dart';
import 'package:mini_glass/widgets/tab_scope.dart';
import 'package:mini_glass/widgets/two_row_tab_scaffold.dart';

import 'roboto.dart';

/// The gradient is one background layer behind the whole app: drawn once,
/// under the tab scaffold, never inside a page or any glass's backdrop
/// (what glass reads its look from). The Settings toggle removes it.
void main() {
  setUpAll(loadRoboto);

  testWidgets('one gradient layer, outside every backdrop; toggle removes it', (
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
    for (var i = 0; i <= 9; i++) {
      tabs.index = i;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      final Finder gradients = find.byType(AnimatedGradient, skipOffstage: false);
      expect(gradients, findsOneWidget, reason: 'tab $i');
      expect(
        find.ancestor(of: gradients, matching: find.byType(GlassBackdrop)),
        findsNothing,
        reason: 'tab $i: the gradient is inside a backdrop',
      );
      expect(
        find.ancestor(of: gradients, matching: find.byType(GlassTabScaffold)),
        findsNothing,
        reason: 'tab $i: the gradient is inside the scaffold',
      );
      expect(
        find.ancestor(of: gradients, matching: find.byType(TwoRowTabScaffold)),
        findsNothing,
        reason: 'tab $i: the gradient is inside the two-row host',
      );
    }

    // The pages are clear over the gradient, but keep the kit's background
    // color for what `GlassPage`'s scroll-edge effect washes toward (its
    // shader reads the color without its alpha): white in light mode.
    tabs.index = 0;
    await tester.pump();
    final GlassPage page = tester.widget<GlassPage>(find.byType(GlassPage));
    expect(page.backgroundColor, const Color(0x00FFFFFF));

    settings.gradient = false;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(AnimatedGradient, skipOffstage: false), findsNothing);
    // The scaffold kept its place (and its tab).
    expect(tabs.index, 9);
    settings.gradient = true;
    await tester.pump();
    expect(find.byType(AnimatedGradient, skipOffstage: false), findsOneWidget);
  });
}
