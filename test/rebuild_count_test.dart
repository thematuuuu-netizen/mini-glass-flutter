// Round 7 / Fix Prompt 8, Phase 1: rebuild counts per widget type — the
// CI half of the profiling handoff. These tests count WORK (build calls),
// not milliseconds: the phone's DevTools numbers are collected with the
// runbook in docs/PROFILING.md. No performance claim rests on these alone.
//
// Portrait at the POCO's ratio: the phone scenarios run on the two-row
// portrait bar (TwoRowTabScaffold); landscape would exercise the kit's own
// scaffold, which is not instrumented.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum/liquidum.dart';

import 'package:mini_glass/debug/rebuild_counter.dart';
import 'package:mini_glass/main.dart';
import 'package:mini_glass/sections/bars_section.dart';
import 'package:mini_glass/sections/controls_section.dart';
import 'package:mini_glass/sections/glass_section.dart';
import 'package:mini_glass/shell.dart';
import 'package:mini_glass/widgets/dormant.dart';
import 'package:mini_glass/widgets/section_page.dart';
import 'package:mini_glass/widgets/tab_scope.dart';
import 'package:mini_glass/widgets/two_row_tab_scaffold.dart';

import 'roboto.dart';

/// The counts as CI reads them: total, types, then each type's builds.
String report(String scenario, Map<Type, int> counts) {
  final List<MapEntry<Type, int>> top = counts.entries.toList()
    ..sort(
      (MapEntry<Type, int> a, MapEntry<Type, int> b) =>
          b.value.compareTo(a.value),
    );
  final int total = top.fold<int>(0, (int n, MapEntry<Type, int> e) =>
      n + e.value);
  return <String>[
    '$scenario: $total builds across ${top.length} widget types',
    for (final MapEntry<Type, int> e in top) '  ${e.key}: ${e.value}',
  ].join('\n');
}

/// Counts never rebuilt a type as 0, not null (a missing key means zero).
int count(Map<Type, int> counts, Type type) => counts[type] ?? 0;

void main() {
  setUpAll(loadRoboto);

  testWidgets('tab switch rebuild counts (Bars -> Controls -> Bars)',
      (WidgetTester tester) async {
    tester.view
      ..devicePixelRatio = 2.75
      ..physicalSize = const Size(1220, 2712); // portrait, as the phone
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MiniGlassApp());
    await tester.pump();
    final GlassTabController tabs = TabScope.of(
      tester.element(find.byType(GlassSection)),
    );

    // Warm-up: Bars once before counting, so the measured switch is the
    // phone scenario's (Bars -> Controls), not a first-ever build of the
    // whole host.
    tabs.index = 4; // Bars
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Measured switch 1: Bars -> Controls.
    RebuildCounter.reset();
    tabs.index = 2; // Controls
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final Map<Type, int> toControls = RebuildCounter.snapshot();
    // ignore: avoid_print
    print(report('Bars -> Controls', toControls));

    // Measured switch 2: Controls -> Bars.
    RebuildCounter.reset();
    tabs.index = 4; // Bars
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final Map<Type, int> toBars = RebuildCounter.snapshot();
    // ignore: avoid_print
    print(report('Controls -> Bars', toBars));

    // Consume the counter's pulse window (a pending Timer fails the test).
    await tester.pump(const Duration(seconds: 1));

    // Structural invariants from the state-management audit (Phase 1): a
    // tab tap must not rebuild the shell; the incoming section and the
    // scaffold do rebuild; the outgoing section does not (Dormant culls
    // it). The counts are what the phone's DevTools must corroborate.
    for (final (String, Map<Type, int>) m in <(String, Map<Type, int>)>[
      ('to Controls', toControls),
      ('to Bars', toBars),
    ]) {
      expect(count(m.$2, Shell), 0,
          reason: '${m.$1}: Shell rebuilt on a tab tap — ${report(m.$1, m.$2)}');
    }
    expect(count(toControls, ControlsSection), greaterThanOrEqualTo(1),
        reason: report('to Controls', toControls));
    expect(count(toControls, BarsSection), 0,
        reason: 'the outgoing Bars section rebuilt — '
            '${report('to Controls', toControls)}');
    expect(count(toBars, BarsSection), greaterThanOrEqualTo(1),
        reason: report('to Bars', toBars));
    expect(count(toControls, TwoRowTabScaffold), greaterThanOrEqualTo(1),
        reason: report('to Controls', toControls));
    expect(count(toControls, Dormant), greaterThanOrEqualTo(1),
        reason: report('to Controls', toControls));
    // Ceiling pinned from the measured baseline: every mounted page's
    // Dormant builder runs once per tap (3 pages mounted here; up to 11
    // after every tab has been visited). A fix may lower it, never raise
    // it much.
    expect(count(toControls, Dormant), lessThanOrEqualTo(22),
        reason: report('to Controls', toControls));
  });

  testWidgets('brightness slider drag rebuild counts (3 seconds)',
      (WidgetTester tester) async {
    tester.view
      ..devicePixelRatio = 2.75
      ..physicalSize = const Size(1220, 2712); // portrait, as the phone
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MiniGlassApp());
    await tester.pump();
    final GlassTabController tabs = TabScope.of(
      tester.element(find.byType(GlassSection)),
    );
    tabs.index = 2; // Controls
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    // Consume the tab-switch pulse window before counting the drag.
    await tester.pump(const Duration(seconds: 1));

    // The Living room panel's Brightness — the phone scenario (c) drag.
    // Not `first`: the SONGS shelf's progress slider (value 0.32) and the
    // other panels' sliders sit elsewhere in the tree, and Brightness is
    // the only slider whose initial value is 0.7.
    final Finder sliders = find.byType(GlassSlider);
    expect(sliders, findsWidgets,
        reason: 'no GlassSlider mounted on the Controls page');
    final Finder brightness = find.byWidgetPredicate(
      (Widget w) => w is GlassSlider && w.value == 0.7,
      description: 'the Brightness GlassSlider (value 0.7)',
    );
    expect(brightness, findsOneWidget,
        reason: 'the Brightness slider (value 0.7) is not mounted');
    // Bring it on screen if the panel starts below the fold: a gesture
    // outside the screen hits nothing.
    final double screenH =
        tester.view.physicalSize.height / tester.view.devicePixelRatio;
    if (tester.getCenter(brightness).dy > screenH - 60) {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -250));
      await tester.pump();
    }
    final Offset center = tester.getCenter(brightness);
    expect(center.dy, inInclusiveRange(40, screenH - 40),
        reason: 'Brightness slider not on screen at $center');

    // The kit arms a drag only within the thumb's reach (slider.dart
    // `_down`/`_SliderMetrics`: thumb 37pt wide, its center at
    // 18.5 + value * (width - 37)), so press exactly on the thumb.
    final GlassSlider slider = tester.widget<GlassSlider>(brightness);
    final Rect rect = tester.getRect(brightness);
    final Offset press = Offset(
      rect.left + 18.5 + slider.value * (rect.width - 37),
      rect.center.dy,
    );
    expect(press.dx, inInclusiveRange(rect.left, rect.right),
        reason: 'press point $press outside slider $rect');

    RebuildCounter.reset();
    final TestGesture gesture = await tester.startGesture(press);
    // 3 seconds of movement in 16.7 ms steps, alternating direction so the
    // value keeps changing the whole time (past the kit's touch slop, the
    // slider's horizontal drag updates on every step).
    for (var i = 0; i < 180; i++) {
      await gesture.moveBy(Offset(i ~/ 60 % 2 == 0 ? 2 : -2, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    final Map<Type, int> counts = RebuildCounter.snapshot();
    // ignore: avoid_print
    print(report('brightness drag (3 s)', counts));

    // Consume the counter's flow window (3 s after the last change) and the
    // Activity linger, so no timer or ticker is left running.
    await tester.pump(const Duration(seconds: 4));

    // The audit's question, answered as work: one drag frame rebuilds the
    // whole Controls page scaffold (section + SectionPage), not a leaf —
    // the slider row alone cannot produce these counts.
    expect(count(counts, ControlsSection), greaterThanOrEqualTo(60),
        reason: report('brightness drag', counts));
    expect(count(counts, SectionPage), greaterThanOrEqualTo(60),
        reason: report('brightness drag', counts));
    // A slider drag must never reach the shell or the other sections.
    expect(count(counts, Shell), 0, reason: report('brightness drag', counts));
    expect(count(counts, BarsSection), 0,
        reason: report('brightness drag', counts));
    expect(count(counts, TwoRowTabScaffold), 0,
        reason: report('brightness drag', counts));
  });
}
