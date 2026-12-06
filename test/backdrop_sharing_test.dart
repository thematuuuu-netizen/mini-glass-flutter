import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum/liquidum.dart';
// ignore: implementation_imports
import 'package:liquidum/src/frame_sampler.dart' show FrameSampler;
// ignore: implementation_imports
import 'package:liquidum/src/glass_backdrop.dart'
    show GlassBackdropState, glassBackdropUnder;
import 'package:mini_glass/app.dart';
import 'package:mini_glass/sections/glass_section.dart';
import 'package:mini_glass/settings/app_settings.dart';
import 'package:mini_glass/widgets/art.dart';
import 'package:mini_glass/widgets/section_page.dart';
import 'package:mini_glass/widgets/tab_scope.dart';

import 'roboto.dart';

/// Collects every unique [BackdropFilterLayer] painted inside [root] and its
/// descendant render objects.
Set<BackdropFilterLayer> _filtersUnder(RenderObject root) {
  final Set<BackdropFilterLayer> found = Set<BackdropFilterLayer>.identity();

  void walkLayer(Layer layer) {
    if (layer is BackdropFilterLayer) {
      found.add(layer);
    }
    if (layer is ContainerLayer) {
      for (Layer? c = layer.firstChild; c != null; c = c.nextSibling) {
        walkLayer(c);
      }
    }
  }

  void walkRender(RenderObject object) {
    final ContainerLayer? layer = object.debugLayer;
    if (layer != null) {
      walkLayer(layer);
    }
    object.visitChildren(walkRender);
  }

  walkRender(root);
  return found;
}

/// Counts how many [BackdropFilterLayer]s in [filters] reference each
/// [BackdropKey].
Map<BackdropKey, int> _keyCounts(Iterable<BackdropFilterLayer> filters) {
  final Map<BackdropKey, int> counts = <BackdropKey, int>{};
  for (final BackdropFilterLayer layer in filters) {
    final BackdropKey? key = layer.backdropKey;
    if (key != null) {
      counts[key] = (counts[key] ?? 0) + 1;
    }
  }
  return counts;
}

void main() {
  setUpAll(loadRoboto);

  testWidgets(
    'Glass, Controls, and Buttons pages share a page backdrop across visible '
    'glass surfaces',
    (WidgetTester tester) async {
      tester.view
        ..devicePixelRatio = 2.75
        ..physicalSize = const Size(1220, 2712);
      addTearDown(tester.view.reset);
      await tester.runAsync(precacheShaders);

      final AppSettings settings = AppSettings();
      addTearDown(settings.dispose);

      await tester.pumpWidget(MiniGlassApp(settings: settings));
      await tester.pump();

      final GlassTabController tabs = TabScope.of(
        tester.element(find.byType(GlassSection)),
      );

      Set<BackdropFilterLayer> activePageFilters() =>
          _filtersUnder(tester.renderObject(find.byType(PageInsets)));

      // GlassSection: every in-page glass surface shares the page's frostKey
      // and glassKey — zero private unkeyed BackdropFilterLayers.
      final Set<BackdropFilterLayer> glassFilters = activePageFilters();
      expect(glassFilters.length, greaterThanOrEqualTo(30));
      expect(
        glassFilters.where((BackdropFilterLayer l) => l.backdropKey == null),
        isEmpty,
        reason: 'GlassSection must not leave private unkeyed glass captures',
      );
      final List<int> glassShared = _keyCounts(glassFilters)
          .values
          .where((int n) => n >= 10)
          .toList();
      expect(
        glassShared.length,
        2,
        reason: 'GlassSection glass shares one frostKey and one glassKey',
      );

      // ButtonsSection: page-level buttons share the page backdrop, and zero
      // glass filters fall back to unkeyed private captures.
      tabs.index = Tabs.buttons;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      final Set<BackdropFilterLayer> buttonFilters = activePageFilters();
      expect(buttonFilters.length, greaterThanOrEqualTo(36));
      expect(
        buttonFilters.where((BackdropFilterLayer l) => l.backdropKey == null),
        isEmpty,
        reason: 'ButtonsSection must not leave private unkeyed glass captures',
      );
      final List<int> buttonShared = _keyCounts(buttonFilters)
          .values
          .where((int n) => n >= 10)
          .toList();
      expect(
        buttonShared.length,
        2,
        reason: 'ButtonsSection buttons share one frostKey and one glassKey',
      );

      // ControlsSection: visible Panel + interactive device tiles share the
      // page backdrop, with zero unkeyed private captures.
      tabs.index = Tabs.controls;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      final Set<BackdropFilterLayer> controlFilters = activePageFilters();
      expect(controlFilters.length, greaterThanOrEqualTo(10));
      expect(
        controlFilters.where((BackdropFilterLayer l) => l.backdropKey == null),
        isEmpty,
        reason: 'ControlsSection must not leave private unkeyed glass captures',
      );
      final List<int> controlShared = _keyCounts(controlFilters)
          .values
          .where((int n) => n >= 3)
          .toList();
      expect(
        controlShared.length,
        2,
        reason: 'ControlsSection glass shares one frostKey and one glassKey',
      );

      await tester.pump(const Duration(seconds: 4));
    },
  );

  testWidgets(
    'FeaturedPhoto and PlacePage glass sample their own photo card backdrop',
    (WidgetTester tester) async {
      tester.view
        ..devicePixelRatio = 2.75
        ..physicalSize = const Size(1220, 2712);
      addTearDown(tester.view.reset);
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
      await tester.pump();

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
      final Iterable<Element> cardGlass = find
          .descendant(of: cardFinder, matching: find.byType(Glass))
          .evaluate();
      expect(cardGlass.length, 2);
      for (final Element e in cardGlass) {
        final RenderBox box = e.renderObject! as RenderBox;
        final Rect rect = box.localToGlobal(Offset.zero) & box.size;
        expect(
          glassBackdropUnder(rect),
          same(cardBackdrop),
          reason: 'FeaturedPhoto buttons must sample the photo card, not page',
        );
      }

      final Set<BackdropFilterLayer> cardFilters = _filtersUnder(
        tester.renderObject(cardFinder),
      );
      expect(cardFilters.length, 6);
      expect(
        cardFilters.where((BackdropFilterLayer l) => l.backdropKey == null),
        isEmpty,
      );
      final Map<BackdropKey, int> cardKeys = _keyCounts(cardFilters);
      expect(cardKeys.length, 2);
      expect(cardKeys.values.toSet(), <int>{2, 4});

      // BarsSection -> push _PlacePage ("A place").
      tabs.index = Tabs.bars;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('A place'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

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
      final Iterable<Element> heroGlass = find
          .descendant(of: placeList, matching: find.byType(Glass))
          .evaluate();
      expect(heroGlass.length, 3);
      for (final Element e in heroGlass) {
        final RenderBox box = e.renderObject! as RenderBox;
        final Rect rect = box.localToGlobal(Offset.zero) & box.size;
        expect(glassBackdropUnder(rect), same(heroBackdrop));
      }

      final Set<BackdropFilterLayer> heroFilters = _filtersUnder(
        tester.renderObject(placeList),
      );
      expect(heroFilters.length, 9);
      expect(
        heroFilters.where((BackdropFilterLayer l) => l.backdropKey == null),
        isEmpty,
      );
      expect(_keyCounts(heroFilters).values.toSet(), <int>{3, 6});

      await tester.pump(const Duration(seconds: 4));
    },
  );

  testWidgets(
    'Glass, Controls, and Buttons build rows lazily and detach scrolled-off '
    'frost layers',
    (WidgetTester tester) async {
      tester.view
        ..devicePixelRatio = 2.75
        ..physicalSize = const Size(1220, 2712);
      addTearDown(tester.view.reset);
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
              find.descendant(
                of: find.byType(PageInsets),
                matching: find.byType(Scrollable),
              ),
            )
            .position;
        for (var i = 0; i < 4; i++) {
          pos.jumpTo(pos.maxScrollExtent);
          await tester.pump();
        }
      }

      // 1. GlassSection: bottom block is not mounted at frame 1.
      expect(
        find.text('Tuned in Settings', skipOffstage: false),
        findsNothing,
        reason: 'Off-screen GlassSection rows must not mount at frame 1',
      );
      await scrollPageToEnd();
      expect(find.text('Tuned in Settings'), findsOneWidget);
      expect(
        find.text('Materials', skipOffstage: false),
        findsNothing,
        reason: 'Scrolled-off top block detaches with zero cache extent',
      );

      // Shared frost layers in the page GlassBackdrop match only the currently
      // attached glass surfaces (no stale frost slots from scrolled-off rows).
      final Finder pageBackdrop = find
          .descendant(
            of: find.byType(PageInsets),
            matching: find.byType(GlassBackdrop),
          )
          .first;
      final Set<BackdropFilterLayer> frostFilters = _filtersUnder(
        tester.renderObject(pageBackdrop),
      );
      final Set<BackdropFilterLayer> allPageFilters = _filtersUnder(
        tester.renderObject(find.byType(PageInsets)),
      );
      final int glassPassCount = allPageFilters.length - frostFilters.length;
      expect(
        frostFilters.length,
        lessThanOrEqualTo(glassPassCount * 2),
        reason: 'Detached rows must remove their frost slots from share.frosts',
      );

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

      // 3. ControlsSection: bottom block ("Steps and disabled") is not mounted
      // at frame 1.
      tabs.index = Tabs.controls;
      await tester.pump();
      expect(
        find.text('Steps and disabled', skipOffstage: false),
        findsNothing,
        reason: 'Off-screen ControlsSection rows must not mount at frame 1',
      );
      await scrollPageToEnd();
      expect(find.text('Steps and disabled'), findsOneWidget);

      await tester.pump(const Duration(seconds: 4));
    },
  );

  testWidgets(
    'switching tabs leaves no hidden tab sampling, ticking, or holding '
    'backdrop layers',
    (WidgetTester tester) async {
      tester.view
        ..devicePixelRatio = 2.75
        ..physicalSize = const Size(1220, 2712);
      addTearDown(tester.view.reset);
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

      // Let all pulse/settle animations finish.
      await tester.pump(const Duration(seconds: 4));

      // Only the active tab's SectionPage is mounted.
      expect(
        find.byType(SectionPage, skipOffstage: false),
        findsOneWidget,
        reason: 'Hidden tabs must be unmounted by Dormant',
      );
      expect(SchedulerBinding.instance.hasScheduledFrame, isFalse);

      var samplesAtRest = 0;
      FrameSampler.debugOnSample = (_) => samplesAtRest++;
      addTearDown(() => FrameSampler.debugOnSample = null);

      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        expect(SchedulerBinding.instance.hasScheduledFrame, isFalse);
      }
      FrameSampler.debugOnSample = null;
      expect(samplesAtRest, 0);

      // Active page still shares its backdrop cleanly with zero unkeyed layers.
      final Set<BackdropFilterLayer> pageFilters = _filtersUnder(
        tester.renderObject(find.byType(PageInsets)),
      );
      expect(
        pageFilters.where((BackdropFilterLayer l) => l.backdropKey == null),
        isEmpty,
      );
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
      await tester.pump(const Duration(seconds: 4));
    },
  );
}
