import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum/liquidum.dart';
// ignore: implementation_imports
import 'package:liquidum/src/frame_sampler.dart' show FrameSampler;
// ignore: implementation_imports
import 'package:liquidum/src/glass_backdrop.dart'
    show GlassBackdropState, GlassShare, glassBackdropUnder, glassShareFor;
import 'package:mini_glass/app.dart';
import 'package:mini_glass/sections/glass_section.dart';
import 'package:mini_glass/settings/app_settings.dart';
import 'package:mini_glass/widgets/art.dart';
import 'package:mini_glass/widgets/section_page.dart';
import 'package:mini_glass/widgets/tab_scope.dart';

import 'roboto.dart';

bool _isGlassPassRenderer(RenderObject object) {
  final String type = object.runtimeType.toString();
  return type == '_RenderGlass' || type == '_RenderGlassGroup';
}

/// Collects top-level `_RenderGlass` and `_RenderGlassGroup` render boxes
/// inside [root] whose bounds overlap [screen], stopping recursion at each
/// match so grouped children (drawn by their `_RenderGlassGroup`) and nested
/// glass-over-glass (drawn with their own read per UIKit) are not mixed with
/// top-level surfaces.
List<RenderBox> _topLevelGlassIn(
  RenderObject root,
  Rect screen, {
  RenderObject? excludingSubtree,
}) {
  final List<RenderBox> result = <RenderBox>[];

  void walk(RenderObject object) {
    if (identical(object, excludingSubtree)) {
      return;
    }
    if (_isGlassPassRenderer(object) && object is RenderBox && object.hasSize) {
      if (object.size.width > 0 && object.size.height > 0) {
        final Rect rect = object.localToGlobal(Offset.zero) & object.size;
        if (rect.overlaps(screen)) {
          result.add(object);
        }
      }
      return;
    }
    object.visitChildren(walk);
  }

  walk(root);
  return result;
}

/// Steps 60 Hz frames until springs and measurement timers come to rest.
Future<void> _settleToRest(WidgetTester tester) async {
  for (var i = 0; i < 240; i++) {
    await tester.pump(const Duration(microseconds: 16667));
  }
  await tester.pump(const Duration(seconds: 4));
  for (var i = 0; i < 60 && SchedulerBinding.instance.hasScheduledFrame; i++) {
    await tester.pump(const Duration(microseconds: 16667));
  }
}

void main() {
  setUpAll(loadRoboto);

  testWidgets(
    'Glass, Controls, and Buttons pages share a page backdrop across visible '
    'glass surfaces',
    (WidgetTester tester) async {
      const double dpr = 2.75;
      const Size physical = Size(1220, 2712);
      tester.view
        ..devicePixelRatio = dpr
        ..physicalSize = physical;
      addTearDown(tester.view.reset);
      final Rect screen = Offset.zero & (physical / dpr);
      await tester.runAsync(precacheShaders);

      final AppSettings settings = AppSettings();
      addTearDown(settings.dispose);

      await tester.pumpWidget(MiniGlassApp(settings: settings));
      await tester.pump(const Duration(microseconds: 16667));

      final GlassTabController tabs = TabScope.of(
        tester.element(find.byType(GlassSection)),
      );

      // 1. GlassSection: every visible top-level glass/group surface shares
      // the exact same GlassShare (one frostKey + one glassKey).
      final List<RenderBox> glassBoxes = _topLevelGlassIn(
        tester.renderObject(find.byType(PageInsets)),
        screen,
      );
      expect(glassBoxes.length, greaterThanOrEqualTo(10));
      GlassShare? glassPageShare;
      for (final RenderBox box in glassBoxes) {
        final Rect rect = box.localToGlobal(Offset.zero) & box.size;
        final GlassShare? share = glassShareFor(box, rect);
        expect(
          share,
          isNotNull,
          reason: 'Every visible GlassSection surface must share the page '
              'backdrop instead of creating a private capture',
        );
        final GlassShare resolved = share!;
        final GlassShare expected = glassPageShare ??= resolved;
        expect(resolved, same(expected));
        expect(resolved.frostKey, same(expected.frostKey));
        expect(resolved.glassKey, same(expected.glassKey));
      }

      // 2. ButtonsSection: all page-level buttons (outside FeaturedPhoto)
      // share the page's single GlassShare.
      tabs.index = Tabs.buttons;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      final RenderObject? featuredRender =
          find.byType(FeaturedPhoto).evaluate().isEmpty
              ? null
              : tester.renderObject(find.byType(FeaturedPhoto));
      final List<RenderBox> buttonBoxes = _topLevelGlassIn(
        tester.renderObject(find.byType(PageInsets)),
        screen,
        excludingSubtree: featuredRender,
      );
      expect(buttonBoxes.length, greaterThanOrEqualTo(12));
      GlassShare? buttonsPageShare;
      for (final RenderBox box in buttonBoxes) {
        final Rect rect = box.localToGlobal(Offset.zero) & box.size;
        final GlassShare? share = glassShareFor(box, rect);
        expect(
          share,
          isNotNull,
          reason: 'Every visible ButtonsSection button must share the page '
              'backdrop',
        );
        buttonsPageShare ??= share;
        expect(share, same(buttonsPageShare));
      }

      // 3. ControlsSection: visible Panel + interactive device tiles share the
      // page's single GlassShare.
      tabs.index = Tabs.controls;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      final List<RenderBox> controlBoxes = _topLevelGlassIn(
        tester.renderObject(find.byType(PageInsets)),
        screen,
      );
      expect(controlBoxes.length, greaterThanOrEqualTo(3));
      GlassShare? controlsPageShare;
      for (final RenderBox box in controlBoxes) {
        final Rect rect = box.localToGlobal(Offset.zero) & box.size;
        final GlassShare? share = glassShareFor(box, rect);
        expect(
          share,
          isNotNull,
          reason: 'Every visible ControlsSection glass surface must share the '
              'page backdrop',
        );
        controlsPageShare ??= share;
        expect(share, same(controlsPageShare));
      }

      await _settleToRest(tester);
    },
  );

  testWidgets(
    'FeaturedPhoto and PlacePage glass sample their own photo card backdrop',
    (WidgetTester tester) async {
      const double dpr = 2.75;
      const Size physical = Size(1220, 2712);
      tester.view
        ..devicePixelRatio = dpr
        ..physicalSize = physical;
      addTearDown(tester.view.reset);
      final Rect screen = Offset.zero & (physical / dpr);
      await tester.runAsync(precacheShaders);

      final AppSettings settings = AppSettings();
      addTearDown(settings.dispose);

      await tester.pumpWidget(MiniGlassApp(settings: settings));
      await tester.pump();

      final GlassTabController tabs = TabScope.of(
        tester.element(find.byType(GlassSection)),
      );

      // ButtonsSection -> FeaturedPhoto ("On a photo").
      tabs.index = Tabs.buttons;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.ensureVisible(find.byType(FeaturedPhoto));
      await tester.pump(const Duration(microseconds: 16667));

      final Finder pageBackdropFinder = find
          .descendant(
            of: find.byType(PageInsets),
            matching: find.byType(GlassBackdrop),
          )
          .first;
      final GlassBackdropState pageBackdrop =
          tester.state<GlassBackdropState>(pageBackdropFinder);

      final Finder cardFinder = find.byType(FeaturedPhoto);
      final Finder cardBackdropFinder = find.descendant(
        of: cardFinder,
        matching: find.byType(GlassBackdrop),
      );
      expect(cardBackdropFinder, findsOneWidget);
      expect(
        find.descendant(of: cardBackdropFinder, matching: find.byType(Photo)),
        findsOneWidget,
        reason: 'FeaturedPhoto wraps its Photo in a dedicated GlassBackdrop',
      );
      expect(
        find.descendant(of: cardBackdropFinder, matching: find.byType(Glass)),
        findsNothing,
        reason: 'Glass over FeaturedPhoto must sit beside its GlassBackdrop',
      );

      final GlassBackdropState cardBackdrop =
          tester.state<GlassBackdropState>(cardBackdropFinder);
      expect(cardBackdrop, isNot(same(pageBackdrop)));

      // Save button, bottom Glass panel, and nested Book button inside it all
      // resolve their backdrop luminance to the photo card, not the wallpaper.
      final Iterable<Element> cardGlass = find
          .descendant(of: cardFinder, matching: find.byType(Glass))
          .evaluate();
      expect(cardGlass.length, 3);
      for (final Element e in cardGlass) {
        final RenderBox box = e.renderObject! as RenderBox;
        final Rect rect = box.localToGlobal(Offset.zero) & box.size;
        expect(
          glassBackdropUnder(rect),
          same(cardBackdrop),
          reason: 'FeaturedPhoto glass must sample the photo card, not page',
        );
      }

      // The 2 top-level surfaces over FeaturedPhoto share cardShare (distinct
      // from page's GlassShare).
      final List<RenderBox> cardTopGlass = _topLevelGlassIn(
        tester.renderObject(cardFinder),
        screen,
      );
      expect(cardTopGlass.length, 2);
      GlassShare? cardShare;
      for (final RenderBox box in cardTopGlass) {
        final Rect rect = box.localToGlobal(Offset.zero) & box.size;
        final GlassShare? share = glassShareFor(box, rect);
        expect(share, isNotNull);
        cardShare ??= share;
        expect(share, same(cardShare));
      }

      // BarsSection -> push _PlacePage ("A place").
      tabs.index = Tabs.bars;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('A place'));
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(microseconds: 16667));
      }

      final Finder placeList = find.byType(ListView).last;
      final Finder heroBackdropFinder = find.descendant(
        of: placeList,
        matching: find.byType(GlassBackdrop),
      );
      expect(heroBackdropFinder, findsOneWidget);
      expect(
        find.descendant(of: heroBackdropFinder, matching: find.byType(Photo)),
        findsOneWidget,
      );
      final GlassBackdropState heroBackdrop =
          tester.state<GlassBackdropState>(heroBackdropFinder);
      final List<RenderBox> heroTopGlass = _topLevelGlassIn(
        tester.renderObject(placeList),
        screen,
      );
      expect(heroTopGlass.length, 3);
      GlassShare? heroShare;
      for (final RenderBox box in heroTopGlass) {
        final Rect rect = box.localToGlobal(Offset.zero) & box.size;
        expect(glassBackdropUnder(rect), same(heroBackdrop));
        final GlassShare? share = glassShareFor(box, rect);
        expect(share, isNotNull);
        heroShare ??= share;
        expect(share, same(heroShare));
      }

      await _settleToRest(tester);
    },
  );

  testWidgets(
    'Glass, Controls, and Buttons build rows lazily and detach scrolled-off '
    'glass items',
    (WidgetTester tester) async {
      const double dpr = 2.75;
      const Size physical = Size(1220, 2712);
      tester.view
        ..devicePixelRatio = dpr
        ..physicalSize = physical;
      addTearDown(tester.view.reset);
      final Rect screen = Offset.zero & (physical / dpr);
      await tester.runAsync(precacheShaders);

      final AppSettings settings = AppSettings();
      addTearDown(settings.dispose);

      await tester.pumpWidget(MiniGlassApp(settings: settings));
      await tester.pump();

      final GlassTabController tabs = TabScope.of(
        tester.element(find.byType(GlassSection)),
      );

      Future<void> scrollPageToEnd() async {
        final ScrollPosition pos = tester
            .state<ScrollableState>(
              find
                  .descendant(
                    of: find.byType(PageInsets),
                    matching: find.byWidgetPredicate(
                      (Widget w) =>
                          w is Scrollable &&
                          w.axisDirection == AxisDirection.down,
                    ),
                  )
                  .first,
            )
            .position;
        for (var i = 0; i < 4; i++) {
          pos.jumpTo(pos.maxScrollExtent);
          await tester.pump();
        }
      }

      // 1. GlassSection: bottom block ("TUNED IN SETTINGS") is not mounted at
      // frame 1.
      expect(
        find.text('TUNED IN SETTINGS', skipOffstage: false),
        findsNothing,
        reason: 'Off-screen GlassSection rows must not mount at frame 1',
      );
      final int initialMountedGlass =
          find.byType(Glass, skipOffstage: false).evaluate().length;
      await scrollPageToEnd();
      await tester.pump(const Duration(microseconds: 16667));
      expect(find.text('TUNED IN SETTINGS'), findsOneWidget);
      expect(
        find.text('MATERIALS', skipOffstage: false),
        findsNothing,
        reason: 'Scrolled-off top block detaches with zero cache extent',
      );
      expect(
        find.byType(Glass, skipOffstage: false).evaluate().length,
        lessThan(initialMountedGlass),
        reason: 'Detached top blocks unmount their Glass widgets immediately',
      );
      // Visible bottom glass surfaces still share the page backdrop.
      for (final RenderBox box in _topLevelGlassIn(
        tester.renderObject(find.byType(PageInsets)),
        screen,
      )) {
        final Rect rect = box.localToGlobal(Offset.zero) & box.size;
        expect(glassShareFor(box, rect), isNotNull);
      }

      // 2. ButtonsSection: bottom block ("Taps: 0") is not mounted at frame 1.
      tabs.index = Tabs.buttons;
      await tester.pump();
      expect(
        find.text('Taps: 0', skipOffstage: false),
        findsNothing,
        reason: 'Off-screen ButtonsSection rows must not mount at frame 1',
      );
      await scrollPageToEnd();
      expect(find.text('Taps: 0'), findsOneWidget);

      // 3. ControlsSection: bottom block ("STEPS AND DISABLED") is not mounted
      // at frame 1.
      tabs.index = Tabs.controls;
      await tester.pump();
      expect(
        find.text('STEPS AND DISABLED', skipOffstage: false),
        findsNothing,
        reason: 'Off-screen ControlsSection rows must not mount at frame 1',
      );
      await scrollPageToEnd();
      expect(find.text('STEPS AND DISABLED'), findsOneWidget);

      await _settleToRest(tester);
    },
  );

  testWidgets(
    'switching tabs leaves no hidden tab sampling, ticking, or holding '
    'backdrop layers',
    (WidgetTester tester) async {
      const double dpr = 2.75;
      const Size physical = Size(1220, 2712);
      tester.view
        ..devicePixelRatio = dpr
        ..physicalSize = physical;
      addTearDown(tester.view.reset);
      final Rect screen = Offset.zero & (physical / dpr);
      await tester.runAsync(precacheShaders);

      final AppSettings settings = AppSettings();
      addTearDown(settings.dispose);

      await tester.pumpWidget(MiniGlassApp(settings: settings));
      await tester.pump();

      final GlassTabController tabs = TabScope.of(
        tester.element(find.byType(GlassSection)),
      );

      for (final int tab in <int>[
        Tabs.buttons,
        Tabs.controls,
        Tabs.tabBar,
        Tabs.bars,
        Tabs.menus,
        Tabs.date,
        Tabs.sheets,
        Tabs.settings,
        Tabs.glass,
      ]) {
        tabs.index = tab;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
      }

      await _settleToRest(tester);

      // Only the active tab's SectionPage is mounted; hidden tabs hold zero
      // widgets and zero compositor layers.
      expect(
        find.byType(SectionPage, skipOffstage: false),
        findsOneWidget,
        reason: 'Hidden tabs must be unmounted by Dormant',
      );
      expect(SchedulerBinding.instance.hasScheduledFrame, isFalse);

      var samplesAtRest = 0;
      FrameSampler.debugOnSample = (_) => samplesAtRest++;
      addTearDown(() => FrameSampler.debugOnSample = null);

      for (var i = 0; i < 120; i++) {
        await tester.pump(const Duration(microseconds: 16667));
        expect(SchedulerBinding.instance.hasScheduledFrame, isFalse);
      }
      FrameSampler.debugOnSample = null;
      expect(samplesAtRest, 0);

      // Active GlassSection still shares a single GlassShare across all
      // visible top-level surfaces.
      final List<RenderBox> activeBoxes = _topLevelGlassIn(
        tester.renderObject(find.byType(PageInsets)),
        screen,
      );
      expect(activeBoxes, isNotEmpty);
      GlassShare? activeShare;
      for (final RenderBox box in activeBoxes) {
        final Rect rect = box.localToGlobal(Offset.zero) & box.size;
        final GlassShare? share = glassShareFor(box, rect);
        expect(share, isNotNull);
        activeShare ??= share;
        expect(share, same(activeShare));
      }
    },
  );

  test('backgroundAsset caps decode only when source exceeds display', () {
    // Source milky_way.jpg is 1000x2170: full AssetImage on 1220x2712 (portrait
    // and landscape), capped ResizeImage on smaller physical displays.
    expect(backgroundAsset(const Size(1220, 2712)), isA<AssetImage>());
    expect(backgroundAsset(const Size(2712, 1220)), isA<AssetImage>());

    final ImageProvider small = backgroundAsset(const Size(720, 1560));
    expect(small, isA<ResizeImage>());
    final ResizeImage resized = small as ResizeImage;
    expect(resized.width, 720);
    expect(resized.allowUpscaling, isFalse);
  });

  testWidgets(
    'precacheBackground warms ImageCache once for both cold and cached calls',
    (WidgetTester tester) async {
      tester.view
        ..devicePixelRatio = 2.75
        ..physicalSize = const Size(1220, 2712);
      addTearDown(tester.view.reset);

      final ImageCache cache = PaintingBinding.instance.imageCache
        ..clear()
        ..clearLiveImages();

      // Cold decode (sync == false), then warm hit (sync == true).
      await tester.runAsync(precacheBackground);
      await tester.runAsync(precacheBackground);
      expect(cache.currentSize, 1);

      final AppSettings settings = AppSettings();
      addTearDown(settings.dispose);
      await tester.pumpWidget(MiniGlassApp(settings: settings));
      // Frame 1 hits the warm cache synchronously with zero new pending decode.
      expect(cache.currentSize, 1);
      expect(cache.pendingImageCount, 0);
      await _settleToRest(tester);
    },
  );
}
