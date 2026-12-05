// Round 8, Phase D (Fix Prompt 9): the Albums list is a real list —
// Delete removes a row (the toolbar's and the menu's), Add appends one.
// The test comes first and is the only claim: "delete works" is said
// nowhere until this passes.
//
// The demo list has no selection (nowhere to tap to pick a row), so
// Delete takes the top row of what is shown — noted in the checklist.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum/liquidum.dart';
import 'package:mini_glass/app.dart';
import 'package:mini_glass/sections/glass_section.dart';
import 'package:mini_glass/widgets/tab_scope.dart';

import 'roboto.dart';

void main() {
  setUpAll(loadRoboto);

  testWidgets('Delete removes the top album row — toolbar and menu', (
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
    tabs.index = 4; // Bars
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // Push Albums.
    await tester.tap(find.text('Albums'));
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('Album 1'), findsOneWidget);
    expect(find.text('Album 2'), findsOneWidget);

    // The toolbar's Delete: the top row is gone, the rest stay.
    await tester.tap(find.bySemanticsLabel('Delete'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Album 1'), findsNothing, reason: 'toolbar Delete');
    expect(find.text('Album 2'), findsOneWidget);
    expect(find.text('Album 3'), findsOneWidget);

    // The `...` menu's Delete: the new top row is gone too.
    await tester.tap(find.bySemanticsLabel('More'));
    // The kit's own bar-menu tests settle the menu's spring before they
    // tap an item — a fixed pump can catch it mid-flight.
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Album 2'), findsNothing, reason: 'menu Delete');
    expect(find.text('Album 3'), findsOneWidget);
    expect(find.text('Album 4'), findsOneWidget);

    // Let the menu finish closing — its overlay would sit over the
    // toolbar's Add.
    await tester.pumpAndSettle();

    // Add appends: the new album is the list's last row, and the list
    // builds its rows lazily — scroll it into view before looking.
    await tester.tap(find.bySemanticsLabel('Add'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final Finder added = find.text('Album 41');
    await tester.scrollUntilVisible(
      added,
      400,
      scrollable: find.byType(Scrollable).last,
    );
    expect(added, findsOneWidget, reason: 'Add appends');
  });
}
