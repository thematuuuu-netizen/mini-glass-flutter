// Component tests for the parts a person actually touches — the sections,
// the tab bar, the segmented control, the settings switches, sheets and
// menus — written with Patrol's finders (skill 24).
//
// Run them on an emulator or device with the Patrol CLI:
//
//   flutter pub global activate patrol_cli   // once, on your machine
//   patrol doctor                            // checks adb/SDK
//   patrol test --target patrol_test/components_test.dart
//
// They CANNOT run in this workspace: there is no emulator here, and CI's
// plain `flutter test` only executes test/ (this directory is outside it;
// `flutter analyze` still compiles every line of it, which is the check
// this round's CI enforces).
//
// Every test starts by turning the master measurement switch OFF: on a
// device there is no FLUTTER_TEST, so a finished scenario run would
// auto-open the history panel over the very widgets these tests tap.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum/liquidum.dart';
import 'package:patrol/patrol.dart';

import 'package:mini_glass/app.dart';
import 'package:mini_glass/debug/rebuild_counter.dart';
import 'package:mini_glass/sections/controls_section.dart';
import 'package:mini_glass/sections/glass_section.dart';
import 'package:mini_glass/sections/sheets_section.dart';
import 'package:mini_glass/sections/settings_section.dart';
import 'package:mini_glass/settings/app_settings.dart';
import 'package:mini_glass/widgets/section_page.dart';
import 'package:mini_glass/widgets/tab_scope.dart';

void main() {
  /// The phone-sized screen every widget test in this repo uses
  /// (1220 x 2712 at 2.75 — the same as the settings flow test).
  void phone(PatrolIntegrationTester $) {
    $.tester.view
      ..devicePixelRatio = 2.75
      ..physicalSize = const Size(1220, 2712);
    addTearDown($.tester.view.reset);
  }

  /// The app pumped the way the tests here pump it — minus measurement,
  /// so no run auto-opens the history panel over the widgets under test.
  Future<AppSettings> pumpApp(PatrolIntegrationTester $) async {
    phone($);
    final AppSettings settings = AppSettings();
    addTearDown(settings.dispose);
    RebuildCounter.setMeasurementOn(false);
    await $.pumpWidgetAndSettle(MiniGlassApp(settings: settings));
    return settings;
  }

  /// Switches tab the way the repo's widget tests do — through the
  /// controller — so each component test isolates ITS component; the tab
  /// bar test below taps the bar itself.
  void goTab(PatrolIntegrationTester $, int index) {
    TabScope.of($.tester.element(find.byType(GlassSection))).index = index;
  }

  patrolTest('sections: each tab mounts only its own section', ($) async {
    await pumpApp($);
    expect($(GlassSection), findsOneWidget);

    goTab($, 2); // Controls
    await $.pumpAndSettle();
    expect($(ControlsSection), findsOneWidget);
    // The kit's culling: the tab that is not shown is not mounted.
    expect($(GlassSection), findsNothing);

    goTab($, 7); // Sheets
    await $.pumpAndSettle();
    expect($(SheetsSection), findsOneWidget);
    expect($(ControlsSection), findsNothing);
  });

  patrolTest('tab bar: tapping a label switches to its section', ($) async {
    await pumpApp($);

    // The bar's labels are on screen — "Controls" appears nowhere but
    // the bar while the Glass tab is shown.
    expect($('Controls'), findsOneWidget);

    // A real tap on the bar's own label — the navigation a person uses.
    await $('Controls').tap();
    await $.pumpAndSettle();
    expect($(ControlsSection), findsOneWidget);

    // The Controls page's segment says SETTINGS in capitals; the bar's
    // label is the only exact "Settings" while it is not the shown tab.
    await $('Settings').tap();
    await $.pumpAndSettle();
    expect($(SettingsSection), findsOneWidget);
  });

  patrolTest('segmented control: a tap moves the selection', ($) async {
    await pumpApp($);
    goTab($, 2); // Controls
    await $.pumpAndSettle();

    await $('PROJECT').tap();
    await $.pumpAndSettle();

    final GlassSegmentedControl<String> control =
        $.tester.widget<GlassSegmentedControl<String>>(
      find.byType(GlassSegmentedControl<String>).first,
    );
    expect(control.groupValue, 'PROJECT');
  });

  patrolTest('settings switches: a tap flips the stored setting', ($) async {
    final AppSettings settings = await pumpApp($);
    expect(settings.glassInteractive, isFalse);

    goTab($, 8); // Settings
    await $.pumpAndSettle();

    final Finder row = find.byWidgetPredicate(
      (Widget w) => w is SwitchRow && w.label == 'Interactive',
    );
    final Finder list = find.descendant(
      of: find.byType(SettingsSection),
      matching: find.byWidgetPredicate(
        (Widget w) => w is Scrollable && w.axisDirection == AxisDirection.down,
      ),
    );
    await $.scrollUntilVisible(finder: row, view: list, delta: 200);
    await Scrollable.ensureVisible($.tester.element(row), alignment: 0.5);
    await $.tester.pumpAndSettle();

    final Finder toggle = find.descendant(
      of: row,
      matching: find.byType(GlassSwitch),
    );
    expect($.tester.widget<GlassSwitch>(toggle).value, isFalse);

    await $(toggle).tap();
    expect(settings.glassInteractive, isTrue);
    expect($.tester.widget<GlassSwitch>(toggle).value, isTrue);
  });

  patrolTest('sheets: an alert opens from its button and dismisses', ($) async {
    await pumpApp($);
    goTab($, 7); // Sheets
    await $.pumpAndSettle();

    final Finder open = find.text('Two actions', findRichText: true);
    await $.scrollUntilVisible(finder: open, delta: 200);
    await $(open).tap();

    // The delete confirmation, named exactly as the section titles it.
    await $('Delete Photo?').waitUntilVisible();
    expect($('Delete Photo?'), findsOneWidget);

    await $('Cancel').tap();
    await $.pumpAndSettle();
    expect($('Delete Photo?'), findsNothing);
  });

  patrolTest('menus: the Sort menu opens, chooses, and closes', ($) async {
    await pumpApp($);
    goTab($, 5); // Menus
    await $.pumpAndSettle();

    // The page's status rows say "Sort order" and "Show" — the button
    // itself is the only exact "Sort".
    final Finder sortButton = find.text('Sort', findRichText: true);
    await $.scrollUntilVisible(finder: sortButton, delta: 200);
    await $(sortButton).tap();

    // Open: "Delete All" exists nowhere on the page until it is chosen,
    // and the submenu label adds a SECOND "Show" beside the status row.
    expect(find.text('Delete All', findRichText: true), findsOneWidget);
    expect(find.text('Show', findRichText: true), findsNWidgets(2));

    // Choose the item (unique while the menu is open — the tap lands on
    // it, the same way the kit's own tests tap menu items).
    await $(find.text('Delete All', findRichText: true)).tap();
    await $.pumpAndSettle();

    // Closed: only the page's own "Show" row remains, and the choice
    // landed in the "Last chosen" row.
    expect(find.text('Show', findRichText: true), findsOneWidget);
    final Finder lastRow = find.ancestor(
      of: find.text('Last chosen', findRichText: true),
      matching: find.byType(GroupRow),
    );
    expect(
      find.descendant(
        of: lastRow,
        matching: find.text('Delete All', findRichText: true),
      ),
      findsOneWidget,
    );
  });
}
