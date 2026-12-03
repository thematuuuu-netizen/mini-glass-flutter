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

import 'roboto.dart';

/// Measures, at rest, after every tab has been visited (the kit keeps each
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
    final GlassTabController tabs = GlassTabScaffold.of(
      tester.element(find.byType(GlassSection)),
    );
    for (var i = 1; i <= 9; i++) {
      tabs.index = i;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }
    tabs.index = 0;
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    // Frames asked for over two seconds at rest, in 60 Hz steps, and the
    // backdrop samples started meanwhile (each one reads the backdrop).
    var samples = 0;
    FrameSampler.debugOnSample = (_) => samples++;
    addTearDown(() => FrameSampler.debugOnSample = null);
    var asked = 0;
    const int steps = 120;
    for (var i = 0; i < steps; i++) {
      await tester.pump(const Duration(microseconds: 16667));
      if (SchedulerBinding.instance.hasScheduledFrame) {
        asked++;
      }
    }
    final double framesPerSecond = asked / 2;
    FrameSampler.debugOnSample = null;
    final double samplesPerSecond = samples / 2;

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
      'frames asked for at rest: ${framesPerSecond.toStringAsFixed(1)}/s',
      'backdrop samples at rest: ${samplesPerSecond.toStringAsFixed(1)}/s',
      'glass that sample a backdrop: $sampling '
          '(on hidden tabs: $hiddenSampling)',
      'visible Glass-page glass sampling its own page: '
          '$visibleOwnPage of $visibleGlass',
    ].join('\n');
    File('perf.txt').writeAsStringSync('$report\n');
    // ignore: avoid_print
    print(report);
  });
}
