import 'dart:io';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum/liquidum.dart';
// The kit's own lookup of the backdrop a glass reads (what its adaptive
// light or dark look samples), to measure which glass would sample what.
// ignore: implementation_imports
import 'package:liquidum/src/glass_backdrop.dart' show glassBackdropUnder;
// The kit's hook, for tests, called as each backdrop sample starts.
// ignore: implementation_imports
import 'package:liquidum/src/frame_sampler.dart' show FrameSampler;
import 'package:mini_glass/main.dart';
import 'package:mini_glass/sections/glass_section.dart';
import 'package:mini_glass/widgets/tab_scope.dart';

import 'roboto.dart';

/// Measures, after every tab has been visited (the kit keeps each
/// visited tab's page mounted, offstage):
/// - how many frames a second the app asks for (each one redraws every
///   glass on screen and lets every glass's backdrop sampler run);
/// - how many glass, on every built page, find a backdrop to sample;
/// - whether the visible page's glass samples its own page.
/// Results go to perf.txt, which CI reports as a notice.
void main() {
  setUpAll(loadRoboto);

  testWidgets('rest cost after visiting every tab', (WidgetTester tester) async {
    const double ratio = 2.75;
    tester.view
      ..devicePixelRatio = ratio
      ..physicalSize = const Size(2712, 1220);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MiniGlassApp());
    await tester.pump();
    final GlassTabController tabs = TabScope.of(
      tester.element(find.byType(GlassSection)),
    );
    for (var i = 1; i <= 9; i++) {
      tabs.index = i;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }
    tabs.index = 0;
    await tester.pump();
    // Lets the photos' decodes (real, off the fake clock) finish, so the
    // image cache holds what visiting every tab decoded.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(seconds: 2)),
    );
    final ImageCache images = PaintingBinding.instance.imageCache;
    final double decodedMb = images.currentSizeBytes / (1024 * 1024);
    final int decodedImages = images.currentSize;
    // Let every spring settle (they step frame by frame).
    for (var i = 0; i < 240; i++) {
      await tester.pump(const Duration(microseconds: 16667));
    }

    // Frames asked for over two seconds, in 60 Hz steps, and the backdrop
    // samples started meanwhile (each one reads the backdrop).
    var samples = 0;
    FrameSampler.debugOnSample = (_) => samples++;
    addTearDown(() => FrameSampler.debugOnSample = null);
    Future<(double, double)> measure({TestGesture? moving}) async {
      samples = 0;
      var asked = 0;
      const int steps = 120;
      for (var i = 0; i < steps; i++) {
        await moving?.moveBy(const Offset(0, -1));
        await tester.pump(const Duration(microseconds: 16667));
        if (SchedulerBinding.instance.hasScheduledFrame) {
          asked++;
        }
      }
      return (asked / 2, samples / 2);
    }

    final (double framesPerSecond, double samplesPerSecond) = await measure();
    // A finger resting on the page (on its left edge, off any glass):
    // nothing moves, so nothing is drawn.
    final TestGesture finger = await tester.startGesture(const Offset(4, 300));
    final (double stillFrames, double stillSamples) = await measure();
    // The same finger dragging the page: the app runs at the full rate.
    final (double activeFrames, double activeSamples) = await measure(
      moving: finger,
    );
    // The finger stops, still down: with the animated gradient gone
    // (Round 8, Phase B) nothing keeps drawing — at most a kit spring
    // settles. Frames counted until none is asked.
    var lingerFrames = 0;
    for (var i = 0; i < 120; i++) {
      await tester.pump(const Duration(microseconds: 16667));
      if (!SchedulerBinding.instance.hasScheduledFrame) {
        break;
      }
      lingerFrames++;
    }
    final double lingerMs = lingerFrames * 16.667;
    final (double stoppedFrames, _) = await measure();
    await finger.up();
    for (var i = 0; i < 240; i++) {
      await tester.pump(const Duration(microseconds: 16667));
    }
    final (double afterFrames, double afterSamples) = await measure();
    FrameSampler.debugOnSample = null;

    final int mountedGlass = find
        .byType(Glass, skipOffstage: false)
        .evaluate()
        .length;
    final int mountedWidgets = find
        .byWidgetPredicate((Widget w) => true, skipOffstage: false)
        .evaluate()
        .length;

    // Which glass finds a backdrop to sample.
    final Rect screen = Offset.zero & tester.view.physicalSize / ratio;
    var sampling = 0;
    var hiddenSampling = 0;
    var visibleGlass = 0;
    var visibleOwnPage = 0;
    for (final Element e in find.byType(Glass, skipOffstage: false).evaluate()) {
      final RenderObject? box = e.renderObject;
      if (box is! RenderBox || !box.attached || !box.hasSize) {
        continue;
      }
      final Rect rect = MatrixUtils.transformRect(
        box.getTransformTo(null),
        Offset.zero & box.size,
      );
      final bool onstage = find
          .byElementPredicate((Element x) => identical(x, e))
          .evaluate()
          .isNotEmpty;
      final backdrop = glassBackdropUnder(rect);
      if (backdrop != null) {
        sampling++;
        if (!onstage) {
          hiddenSampling++;
        }
      }
      if (onstage && rect.overlaps(screen)) {
        visibleGlass++;
        final bool own =
            backdrop != null &&
            backdrop.context.findAncestorWidgetOfExactType<GlassSection>() !=
                null;
        if (own) {
          visibleOwnPage++;
        }
      }
    }

    final String report = <String>[
      'at rest: frames asked for ${framesPerSecond.toStringAsFixed(1)}/s, '
          'backdrop samples ${samplesPerSecond.toStringAsFixed(1)}/s',
      'finger resting: frames ${stillFrames.toStringAsFixed(1)}/s, '
          'samples ${stillSamples.toStringAsFixed(1)}/s',
      'finger dragging: frames ${activeFrames.toStringAsFixed(1)}/s, '
          'samples ${activeSamples.toStringAsFixed(1)}/s',
      'finger stopped, still down: frames for '
          '${lingerMs.toStringAsFixed(0)}ms, then '
          '${stoppedFrames.toStringAsFixed(1)}/s',
      'at rest again: frames ${afterFrames.toStringAsFixed(1)}/s, '
          'samples ${afterSamples.toStringAsFixed(1)}/s',
      'mounted after visiting every tab: $mountedGlass glass, '
          '$mountedWidgets widgets',
      'photos decoded after visiting every tab: $decodedImages images, '
          '${decodedMb.toStringAsFixed(1)} MB',
      'glass that sample a backdrop: $sampling '
          '(on hidden tabs: $hiddenSampling)',
      'visible Glass-page glass sampling its own page: '
          '$visibleOwnPage of $visibleGlass',
    ].join('\n');
    File('perf.txt').writeAsStringSync('$report\n');
    // ignore: avoid_print
    print(report);

    // The kit's rule: no frames while nothing on screen changes.
    expect(framesPerSecond, 0, reason: report);
    expect(afterFrames, 0, reason: report);
    expect(stillFrames, lessThanOrEqualTo(1), reason: report);
    expect(activeFrames, greaterThan(50), reason: report);
    // No gradient tail: the app stops with the movement (the old
    // gradient's ~300ms linger is gone with it).
    expect(lingerMs, lessThan(250), reason: report);
    expect(stoppedFrames, 0, reason: report);
    expect(hiddenSampling, 0, reason: report);
  });
}
