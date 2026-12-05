import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum/liquidum.dart';
import 'package:mini_glass/app.dart';
import 'package:mini_glass/sections/bars_section.dart';
import 'package:mini_glass/sections/buttons_section.dart';
import 'package:mini_glass/sections/controls_section.dart';
import 'package:mini_glass/sections/date_section.dart';
import 'package:mini_glass/sections/glass_section.dart';
import 'package:mini_glass/sections/menus_section.dart';
import 'package:mini_glass/sections/search_section.dart';
import 'package:mini_glass/sections/settings_section.dart';
import 'package:mini_glass/sections/sheets_section.dart';
import 'package:mini_glass/sections/tab_bar_section.dart';
import 'package:mini_glass/widgets/tab_scope.dart';

import 'roboto.dart';

/// Culling: only the shown tab's page is built. The kit keeps every visited
/// tab's page mounted, offstage; ours unmount when hidden, and come back
/// where they were scrolled.
void main() {
  setUpAll(loadRoboto);

  const List<Type> sections = <Type>[
    GlassSection,
    ButtonsSection,
    ControlsSection,
    TabBarSection,
    BarsSection,
    MenusSection,
    DateSection,
    SheetsSection,
    SettingsSection,
    SearchSection,
  ];

  testWidgets('only the shown tab is mounted; scroll comes back', (
    WidgetTester tester,
  ) async {
    tester.view
      ..devicePixelRatio = 2.75
      ..physicalSize = const Size(1220, 2712);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MiniGlassApp());
    await tester.pump();
    final GlassTabController tabs = TabScope.of(
      tester.element(find.byType(GlassSection)),
    );
    for (var i = 0; i < sections.length; i++) {
      tabs.index = i;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      for (var j = 0; j < sections.length; j++) {
        expect(
          find.byType(sections[j], skipOffstage: false),
          i == j ? findsOneWidget : findsNothing,
          reason: 'tab $i shown: ${sections[j]}',
        );
      }
    }

    // Scroll the Glass page, leave it, come back: same place.
    tabs.index = 0;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final Finder list = find.descendant(
      of: find.byType(GlassSection),
      matching: find.byType(Scrollable),
    );
    final ScrollableState scroll = tester.state<ScrollableState>(list.first);
    scroll.position.jumpTo(400);
    await tester.pump();
    tabs.index = 1;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    tabs.index = 0;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      tester
          .state<ScrollableState>(
            find
                .descendant(
                  of: find.byType(GlassSection),
                  matching: find.byType(Scrollable),
                )
                .first,
          )
          .position
          .pixels,
      400,
    );

    // The jumpTo opened a flow window; drain it (a pending Timer fails
    // the test).
    await tester.pump(const Duration(seconds: 4));
  });
}
