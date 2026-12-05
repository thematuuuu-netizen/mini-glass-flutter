import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum/liquidum.dart';
import 'package:mini_glass/app.dart';
import 'package:mini_glass/debug/rebuild_counter.dart';
import 'package:mini_glass/sections/glass_section.dart';
import 'package:mini_glass/sections/settings_section.dart';
import 'package:mini_glass/settings/app_settings.dart';
import 'package:mini_glass/widgets/section_page.dart';
import 'package:mini_glass/widgets/tab_scope.dart';

import 'roboto.dart';

/// A switch row in the Settings section, used as a person uses it: tapping
/// its switch changes the live setting, and the row shows the new value.
void main() {
  setUpAll(loadRoboto);

  testWidgets('tapSettingsSwitch_turnsTheSettingOffAndShowsIt', (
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
    TabScope.of(tester.element(find.byType(GlassSection))).index = 8;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final Finder row = find.byWidgetPredicate(
      (Widget w) => w is SwitchRow && w.label == 'Badges',
    );
    // The page's own list (its swatches scroll sideways).
    final Finder list = find.descendant(
      of: find.byType(SettingsSection),
      matching: find.byWidgetPredicate(
        (Widget w) => w is Scrollable && w.axisDirection == AxisDirection.down,
      ),
    );
    await tester.scrollUntilVisible(row, 200, scrollable: list.first);
    // Mid-screen, clear of the floating bars over the list's ends.
    await Scrollable.ensureVisible(tester.element(row), alignment: 0.5);
    await tester.pump();
    final Finder toggle = find.descendant(
      of: row,
      matching: find.byType(GlassSwitch),
    );
    expect(settings.badges, isTrue);
    expect(tester.widget<GlassSwitch>(toggle).value, isTrue);

    await tester.tap(toggle);
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(microseconds: 16667));
    }

    expect(settings.badges, isFalse);
    expect(tester.widget<GlassSwitch>(toggle).value, isFalse);

    // The tab switch opened a pulse window (600ms); drain it (a pending
    // Timer fails the test).
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('the Measurements switch drives the master toggle', (
    WidgetTester tester,
  ) async {
    tester.view
      ..devicePixelRatio = 2.75
      ..physicalSize = const Size(1220, 2712);
    addTearDown(tester.view.reset);
    final AppSettings settings = AppSettings();
    addTearDown(settings.dispose);
    addTearDown(RebuildCounter.reset);

    await tester.pumpWidget(MiniGlassApp(settings: settings));
    await tester.pump();
    TabScope.of(tester.element(find.byType(GlassSection))).index = 8;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final Finder row = find.byWidgetPredicate(
      (Widget w) => w is SwitchRow && w.label == 'Record measurements',
    );
    final Finder list = find.descendant(
      of: find.byType(SettingsSection),
      matching: find.byWidgetPredicate(
        (Widget w) => w is Scrollable && w.axisDirection == AxisDirection.down,
      ),
    );
    await tester.scrollUntilVisible(row, 200, scrollable: list.first);
    await Scrollable.ensureVisible(tester.element(row), alignment: 0.5);
    await tester.pump();

    final Finder toggle = find.descendant(
      of: row,
      matching: find.byType(GlassSwitch),
    );
    expect(settings.measurements, isTrue);
    expect(RebuildCounter.measurementOn, isTrue);
    expect(tester.widget<GlassSwitch>(toggle).value, isTrue);

    await tester.tap(toggle);
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(microseconds: 16667));
    }

    // The stored setting and the counter's switch move together — the
    // path every later launch reads before recording anything.
    expect(settings.measurements, isFalse);
    expect(RebuildCounter.measurementOn, isFalse);
    expect(tester.widget<GlassSwitch>(toggle).value, isFalse);

    // Drain the tab switch's pulse window (a pending Timer fails the
    // test) — already cancelled by the OFF above, the pump is harmless.
    await tester.pump(const Duration(seconds: 4));
  });
}
