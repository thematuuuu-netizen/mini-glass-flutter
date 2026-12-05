import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum/liquidum.dart';
// The kit's hook, for tests, called as each backdrop sample starts.
// ignore: implementation_imports
import 'package:liquidum/src/frame_sampler.dart' show FrameSampler;
import 'package:mini_glass/app.dart';
import 'package:mini_glass/widgets/art.dart';

import 'roboto.dart';

/// The app's launch, as `main()` runs it, on the POCO X6 Pro's screen
/// (1220 x 2712 at 2.75): the first frame (its build, layout and paint, in
/// this debug test's time, so only to compare runs), what it builds, which
/// photos start decoding during the launch, and the frames the app draws on
/// its own after the first one until it rests, with their glass draws and
/// backdrop samples. Results go to startup.txt (a CI notice). It measures;
/// it does not time the phone.
void main() {
  setUpAll(loadRoboto);

  testWidgets('launch cost, first frame to rest', (WidgetTester tester) async {
    const double ratio = 2.75;
    tester.view
      ..devicePixelRatio = ratio
      ..physicalSize = const Size(1220, 2712);
    addTearDown(tester.view.reset);

    // What main() loads before runApp.
    await tester.runAsync(precacheShaders);

    var glassDraws = 0;
    debugOnProfilePaint = (RenderObject o) {
      final String type = o.runtimeType.toString();
      if (type == '_RenderGlass' || type == '_RenderGlassGroup') {
        glassDraws++;
      }
    };
    addTearDown(() => debugOnProfilePaint = null);
    var samples = 0;
    FrameSampler.debugOnSample = (_) => samples++;
    addTearDown(() => FrameSampler.debugOnSample = null);
    var rebuilds = 0;
    debugOnRebuildDirtyWidget = (Element e, bool builtOnce) => rebuilds++;
    addTearDown(() => debugOnRebuildDirtyWidget = null);

    final ImageCache images = PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();
    final Stopwatch first = Stopwatch()..start();
    await tester.pumpWidget(const MiniGlassApp());
    first.stop();
    final int firstWidgets = find
        .byWidgetPredicate((Widget w) => true, skipOffstage: false)
        .evaluate()
        .length;
    final int firstGlass = find
        .byType(Glass, skipOffstage: false)
        .evaluate()
        .length;
    final int firstDraws = glassDraws;
    // The first frame's compositor layers, and its backdrop filters: each
    // drawn glass, and each row of the tab bar once its shaders are in,
    // pushes its own (a bar still loading them draws nothing).
    var firstLayers = 0;
    var firstFilters = 0;
    void countLayers(Layer layer) {
      firstLayers++;
      if (layer is BackdropFilterLayer) {
        firstFilters++;
      }
      if (layer is ContainerLayer) {
        for (Layer? c = layer.firstChild; c != null; c = c.nextSibling) {
          countLayers(c);
        }
      }
    }

    countLayers(tester.binding.renderViews.first.debugLayer!);
    final int firstRebuilds = rebuilds;
    final int photosRequested = images.pendingImageCount + images.currentSize;

    // The frames the app asks for on its own after the first, until it
    // asks for none (at most 10 seconds of 60 Hz frames).
    glassDraws = 0;
    samples = 0;
    rebuilds = 0;
    var frames = 0;
    var photosDuringLaunch = photosRequested;
    while (SchedulerBinding.instance.hasScheduledFrame && frames < 600) {
      await tester.pump(const Duration(microseconds: 16667));
      frames++;
      if (SchedulerBinding.instance.hasScheduledFrame) {
        photosDuringLaunch = images.pendingImageCount + images.currentSize;
      }
    }
    final double settleMs = frames * 16.667;
    final int settleDraws = glassDraws;
    final int settleSamples = samples;
    final int settleRebuilds = rebuilds;

    // The photos decoded at launch, once their decodes (real, off the fake
    // clock) are done.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(seconds: 2)),
    );
    final double decodedMb = images.currentSizeBytes / (1024 * 1024);
    final int decoded = images.currentSize;
    debugOnProfilePaint = null;
    debugOnRebuildDirtyWidget = null;
    FrameSampler.debugOnSample = null;

    final String report = <String>[
      'first frame: ${first.elapsedMilliseconds} ms (debug test, to compare '
          'runs only); $firstWidgets widgets, $firstGlass glass built, '
          '$firstRebuilds builds, $firstDraws glass draws, $firstLayers '
          'layers, $firstFilters backdrop filters',
      'photos requested by the first frame: $photosRequested, while the '
          'launch frames run: $photosDuringLaunch; decoded once at rest: '
          '$decoded images, ${decodedMb.toStringAsFixed(1)} MB',
      'after the first frame, until rest: $frames frames '
          '(${settleMs.toStringAsFixed(0)} ms), $settleDraws glass draws, '
          '$settleSamples backdrop samples, $settleRebuilds builds',
    ].join('\n');
    File('startup.txt').writeAsStringSync('$report\n');
    // ignore: avoid_print
    print(report);

    expect(frames, lessThan(600), reason: 'the app must come to rest\n$report');
    // Round 8, Phase B: the first screen IS a photo — the background
    // (milky_way, full size) starts decoding with the first frame and
    // finishes during the launch. No OTHER photo decodes during it: the
    // content photos wait for the launch to come to rest (R6-1), and then
    // every one of them is decoded, before a tab shows it.
    expect(photosDuringLaunch, 1, reason: report);
    // +1: the background photo. Its thumbnail (thumbnailNames) is a
    // separate cache entry at a thumbnail's size.
    expect(
      decoded,
      photoNames.length + thumbnailNames.length + 1,
      reason: report,
    );
  });
}
