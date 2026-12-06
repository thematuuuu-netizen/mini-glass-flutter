// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum/liquidum.dart';
// ignore: implementation_imports
import 'package:liquidum/src/glass_backdrop.dart' show glassBackdropUnder;
import 'package:mini_glass/app.dart';
import 'package:mini_glass/sections/controls_section.dart';
import 'package:mini_glass/sections/glass_section.dart';
import 'package:mini_glass/sections/search_section.dart';
import 'package:mini_glass/sections/sheets_section.dart';
import 'package:mini_glass/settings/app_settings.dart';
import 'package:mini_glass/shell.dart';
import 'package:mini_glass/widgets/art.dart';
import 'package:mini_glass/widgets/section_page.dart';
import 'package:mini_glass/widgets/tab_scope.dart';
import 'package:mini_glass/widgets/two_row_tab_scaffold.dart';

import 'roboto.dart';

/// Paint-time probe that exercises `liquidum`'s `glassBackdropUnder` during
/// `PipelineOwner.flushPaint()` (before `BuildOwner.finalizeTree()`), matching
/// Impeller's `_RenderGlass.paint` -> `glassShareFor` -> `glassBackdropUnder`
/// timing on Android devices.
class _PaintBackdropLookupProbe extends CustomPainter {
  _PaintBackdropLookupProbe({
    required this.screenOf,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final Rect Function() screenOf;

  @override
  void paint(Canvas canvas, Size size) {
    glassBackdropUnder(screenOf());
  }

  @override
  bool shouldRepaint(_PaintBackdropLookupProbe oldDelegate) => false;
}

Future<void> _settleToRest(WidgetTester tester) async {
  for (var i = 0; i < 120; i++) {
    await tester.pump(const Duration(microseconds: 16667));
  }
  await tester.pump(const Duration(seconds: 4));
  for (var i = 0; i < 60 && SchedulerBinding.instance.hasScheduledFrame; i++) {
    await tester.pump(const Duration(microseconds: 16667));
  }
}

Finder _glassButton(String label) => find.byWidgetPredicate(
  (Widget w) => w is GlassButton && w.label == label,
);

Finder _alertField(String placeholder) => find.byWidgetPredicate(
  (Widget w) => w is CupertinoTextField && w.placeholder == placeholder,
);

Future<void> _scrollSectionTo(WidgetTester tester, Finder target) async {
  final ScrollPosition pos = tester
      .state<ScrollableState>(
        find
            .descendant(
              of: find.byType(PageInsets),
              matching: find.byWidgetPredicate(
                (Widget w) =>
                    w is Scrollable && w.axisDirection == AxisDirection.down,
              ),
            )
            .first,
      )
      .position;
  if (target.evaluate().isEmpty && pos.pixels > 0) {
    pos.jumpTo(0);
    await tester.pump();
  }
  for (var step = 0; step < 12 && target.evaluate().isEmpty; step++) {
    pos.jumpTo((pos.pixels + 240).clamp(0.0, pos.maxScrollExtent));
    await tester.pump();
  }
  await tester.ensureVisible(target);
  await tester.pump();
  final double screenH =
      tester.view.physicalSize.height / tester.view.devicePixelRatio;
  if (target.evaluate().isNotEmpty &&
      tester.getCenter(target.first).dy > screenH - 160 &&
      pos.pixels < pos.maxScrollExtent) {
    pos.jumpTo((pos.pixels + 180).clamp(0.0, pos.maxScrollExtent));
    await tester.pump();
  }
}

void main() {
  setUpAll(loadRoboto);

  testWidgets(
    'Phase 2: paint-phase backdrop lookup never touches an inactive element '
    'across tab switches, scroll detach, and route pop',
    (WidgetTester tester) async {
      const double dpr = 2.75;
      tester.view
        ..devicePixelRatio = dpr
        ..physicalSize = const Size(1220, 2712);
      addTearDown(tester.view.reset);

      final List<FlutterErrorDetails> errors = <FlutterErrorDetails>[];
      final FlutterExceptionHandler? previousOnError = FlutterError.onError;
      final ValueNotifier<int> paintTick = ValueNotifier<int>(0);
      addTearDown(paintTick.dispose);
      final AppSettings settings = AppSettings()..measurements = false;
      addTearDown(settings.dispose);

      Rect currentScreen() =>
          Offset.zero &
          (tester.view.physicalSize / tester.view.devicePixelRatio);

      FlutterError.onError = errors.add;
      try {
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                MiniGlassApp(settings: settings),
                IgnorePointer(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _PaintBackdropLookupProbe(
                        screenOf: currentScreen,
                        repaint: paintTick,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
        await tester.pump();

        final GlassTabController tabs = TabScope.of(
          tester.element(find.byType(GlassSection)),
        );

        // 1. Switch across tabs (Dormant unmounts each outgoing SectionPage +
        // GlassPage while the paint-phase probe calls glassBackdropUnder).
        for (final int nextTab in <int>[
          Tabs.buttons,
          Tabs.controls,
          Tabs.tabBar,
          Tabs.glass,
          Tabs.sheets,
          Tabs.bars,
        ]) {
          tabs.index = nextTab;
          paintTick.value++;
          await tester.pump();
          paintTick.value++;
          await tester.pump(const Duration(milliseconds: 50));
        }

        // 2. Push and pop Bars -> "A place" (_PlacePage owns both a GlassPage
        // backdrop and a card GlassBackdrop).
        await tester.tap(find.text('A place'));
        for (var i = 0; i < 35; i++) {
          paintTick.value++;
          await tester.pump(const Duration(milliseconds: 16));
        }
        final NavigatorState rootNav = tester.state<NavigatorState>(
          find.byType(Navigator).first,
        );
        rootNav.pop();
        for (var i = 0; i < 35; i++) {
          paintTick.value++;
          await tester.pump(const Duration(milliseconds: 16));
        }

        // 3. Landscape scroll on ButtonsSection: scroll FeaturedPhoto into view
        // and past the top edge (SliverList zero-cache-extent detach during
        // flushLayout before flushPaint).
        tester.view.physicalSize = const Size(2712, 1220);
        paintTick.value++;
        await tester.pump();
        final GlassTabController landscapeTabs = tester
            .widget<TabScope>(find.byType(TabScope))
            .controller;
        landscapeTabs.index = Tabs.buttons;
        paintTick.value++;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        for (var i = 0; i < 6; i++) {
          final Finder list = find.byType(ListView).hitTestable();
          if (list.evaluate().isEmpty) {
            break;
          }
          await tester.drag(list.first, const Offset(0, -350));
          paintTick.value++;
          await tester.pump(const Duration(milliseconds: 16));
        }

        await _settleToRest(tester);
      } finally {
        FlutterError.onError = previousOnError;
      }

      expect(
        errors,
        isEmpty,
        reason: errors.map((FlutterErrorDetails e) => e.toString()).join('\n'),
      );
      expect(SchedulerBinding.instance.hasScheduledFrame, isFalse);
    },
  );

  testWidgets(
    'Phase 3: keyboard viewInsets frames while Alert is open do not rebuild '
    'Shell, TwoRowTabScaffold, GlassTabBar, or SectionPage',
    (WidgetTester tester) async {
      tester.view
        ..devicePixelRatio = 2.75
        ..physicalSize = const Size(1220, 2712)
        ..viewPadding = const FakeViewPadding(top: 100, bottom: 90)
        ..padding = const FakeViewPadding(top: 100, bottom: 90);
      addTearDown(tester.view.reset);

      final AppSettings settings = AppSettings()..measurements = false;
      addTearDown(settings.dispose);
      await tester.pumpWidget(MiniGlassApp(settings: settings));
      await tester.pump();

      final GlassTabController tabs = TabScope.of(
        tester.element(find.byType(GlassSection)),
      );
      tabs.index = Tabs.sheets;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Open Sheets -> ALERTS -> Text field (_renameAlert).
      final Finder textFieldButton = _glassButton('Text field');
      await _scrollSectionTo(tester, textFieldButton);
      await tester.tap(textFieldButton);
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(_alertField('Name'), findsOneWidget);

      final List<Type> rebuilt = <Type>[];
      final RebuildDirtyWidgetCallback? previous = debugOnRebuildDirtyWidget;
      debugOnRebuildDirtyWidget = (Element e, bool _) {
        rebuilt.add(e.widget.runtimeType);
      };
      addTearDown(() => debugOnRebuildDirtyWidget = previous);

      // Simulate 15 frames of Android IME adjustResize viewInsets growth.
      for (var step = 1; step <= 15; step++) {
        tester.view.viewInsets = FakeViewPadding(bottom: step * 50.0);
        await tester.pump(const Duration(milliseconds: 16));
      }
      debugOnRebuildDirtyWidget = previous;

      int countOf(Type t) => rebuilt.where((Type x) => x == t).length;

      expect(countOf(Shell), 0);
      expect(countOf(TwoRowTabScaffold), 0);
      expect(countOf(GlassTabBar), 0);
      expect(countOf(SheetsSection), 0);
      expect(countOf(SectionPage), 0);

      await tester.tap(find.text('Cancel'));
      await _settleToRest(tester);
    },
  );

  testWidgets(
    'Phase 4: portrait flattens SectionSlot.pair off-fold second blocks, '
    'lazy-builds SearchSection, and skips FittedBox on short SegmentLabels',
    (WidgetTester tester) async {
      tester.view
        ..devicePixelRatio = 2.75
        ..physicalSize = const Size(1220, 2712);
      addTearDown(tester.view.reset);

      final AppSettings settings = AppSettings()..measurements = false;
      addTearDown(settings.dispose);
      await tester.pumpWidget(MiniGlassApp(settings: settings));
      await tester.pump();

      // 1. On POCO X6 Pro portrait (443.6 x 986.2 pt), GlassSection's
      // "SHOW AND HIDE" block (second half of its SectionSlot.pair) sits below
      // the fold and is deferred until scrolled, whereas on old Columns both
      // halves mounted eagerly together at frame 1.
      expect(find.text('PRESS'), findsOneWidget);
      expect(find.text('SHOW AND HIDE', skipOffstage: false), findsNothing);

      // On GlassSection, 'Small' (<= 5 chars, mixed case) omits FittedBox,
      // while 'Very Large' (10 chars) retains FittedBox scaleDown.
      final Finder small = find.widgetWithText(SegmentLabel, 'Small');
      expect(small, findsOneWidget);
      expect(
        find.descendant(of: small, matching: find.byType(FittedBox)),
        findsNothing,
      );
      final Finder veryLarge = find.widgetWithText(SegmentLabel, 'Very Large');
      expect(veryLarge, findsOneWidget);
      expect(
        find.descendant(of: veryLarge, matching: find.byType(FittedBox)),
        findsOneWidget,
      );

      await _scrollSectionTo(tester, find.text('SHOW AND HIDE'));
      expect(find.text('SHOW AND HIDE'), findsOneWidget);

      final GlassTabController tabs = tester
          .widget<TabScope>(find.byType(TabScope))
          .controller;

      // 2. SearchSection on a compact 375x480 viewport builds slivers lazily
      // instead of mounting all 9 section groups eagerly in one Column.
      tester.view
        ..devicePixelRatio = 2.0
        ..physicalSize = const Size(750, 960);
      await tester.pump();
      tabs.index = Tabs.search;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(SearchSection), findsOneWidget);
      expect(find.text('GLASS'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(SearchSection),
          matching: find.text('SETTINGS', skipOffstage: false),
          skipOffstage: false,
        ),
        findsNothing,
      );

      // 3. Wide landscape (>= 680pt) still pairs SectionSlot.pair side-by-side.
      tester.view
        ..devicePixelRatio = 2.0
        ..physicalSize = const Size(2048, 1536);
      await tester.pump();
      final GlassTabController wideTabs = tester
          .widget<TabScope>(find.byType(TabScope))
          .controller;
      wideTabs.index = Tabs.glass;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        tester.getTopLeft(find.text('MATERIALS')).dy,
        closeTo(tester.getTopLeft(find.text('SIZES')).dy, 0.5),
      );

      await _settleToRest(tester);
    },
  );

  testWidgets(
    'Phase 5: typing in Alerts text field and dragging Controls slider '
    'rebuild only leaf widgets',
    (WidgetTester tester) async {
      tester.view
        ..devicePixelRatio = 2.75
        ..physicalSize = const Size(1220, 2712);
      addTearDown(tester.view.reset);

      final AppSettings settings = AppSettings()..measurements = false;
      addTearDown(settings.dispose);
      await tester.pumpWidget(MiniGlassApp(settings: settings));
      await tester.pump();

      final GlassTabController tabs = TabScope.of(
        tester.element(find.byType(GlassSection)),
      );

      // Part A: Sheets -> Text field alert typing + Save result update.
      tabs.index = Tabs.sheets;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      final Finder textFieldButton = _glassButton('Text field');
      await _scrollSectionTo(tester, textFieldButton);
      await tester.tap(textFieldButton);
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      final Finder alertField = _alertField('Name');
      expect(alertField, findsOneWidget);

      final List<Type> typingRebuilds = <Type>[];
      final RebuildDirtyWidgetCallback? previous = debugOnRebuildDirtyWidget;
      debugOnRebuildDirtyWidget = (Element e, bool _) {
        typingRebuilds.add(e.widget.runtimeType);
      };
      addTearDown(() => debugOnRebuildDirtyWidget = previous);

      await tester.enterText(alertField, 'Aurora Mix');
      await tester.pump();
      await tester.tap(find.text('Save'));
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      debugOnRebuildDirtyWidget = previous;

      await _scrollSectionTo(tester, find.textContaining('Aurora Mix'));
      expect(find.textContaining('Aurora Mix'), findsOneWidget);
      expect(typingRebuilds.where((Type t) => t == SheetsSection), isEmpty);
      expect(typingRebuilds.where((Type t) => t == SectionPage), isEmpty);
      expect(typingRebuilds.where((Type t) => t == Shell), isEmpty);
      expect(typingRebuilds.where((Type t) => t == TwoRowTabScaffold), isEmpty);

      // Part B: Controls Brightness slider sub-pixel filter + leaf rebuilds.
      tabs.index = Tabs.controls;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await _scrollSectionTo(
        tester,
        find.descendant(
          of: find.byType(ControlsSection),
          matching: find.byIcon(CupertinoIcons.sun_max_fill),
        ),
      );

      final Finder brightnessRow = find
          .ancestor(
            of: find.descendant(
              of: find.byType(ControlsSection),
              matching: find.byIcon(CupertinoIcons.sun_max_fill),
            ),
            matching: find.byType(Row),
          )
          .first;
      final Finder brightnessSliderFinder = find.descendant(
        of: brightnessRow,
        matching: find.byType(GlassSlider),
      );
      expect(brightnessSliderFinder, findsOneWidget);
      GlassSlider slider = tester.widget<GlassSlider>(brightnessSliderFinder);
      expect(slider.value, closeTo(0.7, 0.001));
      expect(find.text('70% · warm'), findsOneWidget);

      final List<Type> dragRebuilds = <Type>[];
      debugOnRebuildDirtyWidget = (Element e, bool _) {
        dragRebuilds.add(e.widget.runtimeType);
      };

      // 1) Sub-pixel touch jitter (< 0.0005) triggers 0 rebuilds.
      slider.onChanged!(0.7002);
      await tester.pump();
      expect(dragRebuilds.where((Type t) => t == GlassSlider), isEmpty);

      // 2) Move within same rounded integer percent (0.700 -> 0.703, still
      // 70%): rebuilds ONLY the 1 active GlassSlider, 0 PanelTitles, and 0
      // sibling controls.
      dragRebuilds.clear();
      slider = tester.widget<GlassSlider>(brightnessSliderFinder);
      slider.onChanged!(0.703);
      await tester.pump();
      expect(dragRebuilds.where((Type t) => t == GlassSlider).length, 1);
      expect(dragRebuilds.where((Type t) => t == PanelTitle), isEmpty);
      expect(dragRebuilds.where((Type t) => t == ControlsSection), isEmpty);
      expect(dragRebuilds.where((Type t) => t == GlassSwitch), isEmpty);
      expect(
        dragRebuilds.where((Type t) => t == GlassSegmentedControl),
        isEmpty,
      );

      // 3) Real thumb drag across percent boundary updates subtitle without
      // rebuilding ControlsSection, SectionPage, or Panel.
      dragRebuilds.clear();
      slider = tester.widget<GlassSlider>(brightnessSliderFinder);
      final Rect rect = tester.getRect(brightnessSliderFinder);
      final Offset thumbCenter = Offset(
        rect.left + 18.5 + slider.value * (rect.width - 37),
        rect.center.dy,
      );
      final TestGesture gesture = await tester.startGesture(thumbCenter);
      for (var i = 0; i < 15; i++) {
        await gesture.moveBy(const Offset(-6, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await gesture.up();
      await tester.pump();
      debugOnRebuildDirtyWidget = previous;

      expect(dragRebuilds.where((Type t) => t == ControlsSection), isEmpty);
      expect(dragRebuilds.where((Type t) => t == SectionPage), isEmpty);
      expect(dragRebuilds.where((Type t) => t == Panel), isEmpty);
      expect(find.text('70% · warm'), findsNothing);

      await _settleToRest(tester);
    },
  );
}
