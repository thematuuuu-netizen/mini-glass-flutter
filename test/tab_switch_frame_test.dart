// Round 10 / Fix Prompt 10, Phase 4: the first showing of a tab is the wide
// frame. This is a regression test for the two expensive parts of that frame:
// the tab icons were recreated by Shell, and every already-built tab rebuilt
// its Navigator. The phone trace also showed an external invalidation in the
// same frame, so the test toggles one Shell-read setting immediately before
// the first tap; that makes the test fail on the old code instead of passing
// merely because a widget test did not reproduce the phone's extra invalidate.
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum/liquidum.dart';

import 'package:mini_glass/main.dart';
import 'package:mini_glass/sections/settings_section.dart';
import 'package:mini_glass/settings/app_settings.dart';
import 'package:mini_glass/shell.dart';
import 'package:mini_glass/widgets/dormant.dart';
import 'package:mini_glass/widgets/tab_scope.dart';
import 'package:mini_glass/widgets/two_row_tab_scaffold.dart';

import 'roboto.dart';

void main() {
  setUpAll(loadRoboto);

  testWidgets('first tab showing reuses tab icons and hidden Navigators', (
    WidgetTester tester,
  ) async {
    tester.view
      ..devicePixelRatio = 2.75
      ..physicalSize = const Size(1220, 2712); // POCO X6 Pro, portrait
    addTearDown(tester.view.reset);

    final AppSettings settings = AppSettings()..measurements = false;
    addTearDown(settings.dispose);
    await tester.pumpWidget(MiniGlassApp(settings: settings));
    await tester.pump();

    final GlassTabController tabs = TabScope.of(
      tester.element(find.byType(TwoRowTabScaffold)),
    );

    // Build tabs 0..7, leaving Settings (8) and Search (9) unvisited. The
    // measured first showing of Settings therefore has nine built tab
    // Navigators and ten scaffold wrapper instances.
    for (var i = 1; i <= 7; i++) {
      tabs.index = i;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(find.byType(SettingsSection), findsNothing);

    final List<Element> rebuilt = <Element>[];
    final RebuildDirtyWidgetCallback? previous = debugOnRebuildDirtyWidget;
    debugOnRebuildDirtyWidget = (Element e, bool builtOnce) => rebuilt.add(e);
    addTearDown(() => debugOnRebuildDirtyWidget = previous);

    // Reproduce the phone frame's coincident invalidation. Shell reads
    // `boldLabels`, so this dirties Shell once without changing the selected
    // tab or the tab bar's widget-tree shape.
    settings.boldLabels = !settings.boldLabels;
    // liquidum draws a tab's label in more than one content layer, but only
    // one tappable Semantics widget identifies the Settings tab itself.
    final Finder settingsTab = find.descendant(
      of: find.byType(GlassTabBar),
      matching: find.byWidgetPredicate(
        (Widget widget) =>
            widget is Semantics &&
            widget.properties.label == 'Settings' &&
            widget.properties.onTap != null,
      ),
    );
    expect(settingsTab, findsOneWidget);
    await tester.tap(settingsTab);
    await tester.pump();
    debugOnRebuildDirtyWidget = previous;
    await tester.pump(const Duration(milliseconds: 300));

    expect(tabs.index, Tabs.settings);
    expect(find.byType(SettingsSection), findsOneWidget);

    int countWhere(bool Function(Element e) predicate) =>
        rebuilt.where(predicate).length;

    // The tab bar's IconData values are the only Icons that belong to the
    // Shell's tab strip. Icons in the newly shown Settings page do not have
    // a GlassTabBar ancestor and are intentionally excluded.
    final Set<int> tabIconCodePoints = <int>{
      CupertinoIcons.circle_grid_hex_fill.codePoint,
      CupertinoIcons.capsule_fill.codePoint,
      CupertinoIcons.slider_horizontal_3.codePoint,
      CupertinoIcons.rectangle_split_3x1.codePoint,
      CupertinoIcons.macwindow.codePoint,
      CupertinoIcons.ellipsis_circle_fill.codePoint,
      CupertinoIcons.calendar.codePoint,
      CupertinoIcons.rectangle_stack_fill.codePoint,
      CupertinoIcons.gear_alt.codePoint,
    };
    bool underTabBar(Element e) {
      bool found = false;
      e.visitAncestorElements((Element ancestor) {
        if (ancestor.widget is GlassTabBar) {
          found = true;
          return false;
        }
        return true;
      });
      return found;
    }

    final int tabIconBuilds = countWhere(
      (Element e) =>
          e.widget is Icon &&
          tabIconCodePoints.contains((e.widget as Icon).icon?.codePoint) &&
          underTabBar(e),
    );
    final int shellBuilds = countWhere((Element e) => e.widget is Shell);
    final int navigatorBuilds = countWhere((Element e) => e.widget is Navigator);
    final int popHandlerBuilds = countWhere(
      (Element e) => e.widget is NavigatorPopHandler<Object?>,
    );

    expect(
      tabIconBuilds,
      0,
      reason: 'tab icons rebuilt on the first-show frame: $tabIconBuilds',
    );
    expect(
      shellBuilds,
      lessThanOrEqualTo(1),
      reason: 'Shell built $shellBuilds times in one tab-switch frame',
    );
    expect(
      navigatorBuilds,
      1,
      reason: 'only the newly shown tab may build its Navigator; '
          'the eight hidden Navigators must be reused',
    );
    // Round 14, Phase 3: unchanged offstage tab slots are cached on
    // TwoRowTabScaffold, so only the outgoing tab (7) and newly shown tab (8)
    // rebuild their NavigatorPopHandler (down from 9, while all 9 mounted
    // instances remain present below).
    expect(popHandlerBuilds, 2);

    // The instance counts remain the correct ten wrappers / nine built
    // Navigators; the fix lowers build cost, not the number of tabs.
    // Each built Navigator also contributes two Flutter OverlayEntry
    // TickerModes, so count only the scaffold's direct Offstage children.
    bool isPageTickerMode(Element element) {
      if (element.widget is! TickerMode) return false;
      bool directOffstageChild = false;
      element.visitAncestorElements((Element ancestor) {
        directOffstageChild = ancestor.widget is Offstage;
        return false;
      });
      return directOffstageChild;
    }

    final Finder scaffold = find.byType(TwoRowTabScaffold);
    expect(
      find.descendant(
        of: scaffold,
        matching: find.byElementPredicate(
          isPageTickerMode,
          skipOffstage: false,
        ),
        skipOffstage: false,
      ),
      findsNWidgets(10),
    );
    expect(
      find.descendant(
        of: scaffold,
        matching: find.byType(
          NavigatorPopHandler<Object?>,
          skipOffstage: false,
        ),
        skipOffstage: false,
      ),
      findsNWidgets(9),
    );
    expect(
      find.descendant(
        of: scaffold,
        matching: find.byType(Navigator, skipOffstage: false),
        skipOffstage: false,
      ),
      findsNWidgets(9),
    );
    expect(
      find.descendant(
        of: scaffold,
        matching: find.byType(Dormant, skipOffstage: false),
        skipOffstage: false,
      ),
      findsNWidgets(9),
    );

    await tester.pumpWidget(const SizedBox());
  });
}
