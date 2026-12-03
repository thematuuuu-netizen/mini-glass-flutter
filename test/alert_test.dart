import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
// The kit's spring, to replay the alert's own motion.
// ignore: implementation_imports
import 'package:liquidum/src/tab_bar/spring.dart' show GlassSpring;
import 'package:mini_glass/main.dart';

import 'roboto.dart';

/// The Glass section's (i) alert, in the whole app (its settings, its
/// MediaQuery, the moving gradient): its dismiss must be the kit's own, as
/// in the kit's showcase. The kit's alert fades away at its size, on a
/// critically damped spring (response 2π / 22.9 s, `_AlertMetrics`), its
/// dim easing out over 0.275s. Records the title's opacity frame by frame
/// as the alert is dismissed and compares it with the kit's spring, stepped
/// the same way. Results go to alert.txt, which CI reports as a notice.
void main() {
  setUpAll(loadRoboto);

  testWidgets('the (i) alert is dismissed with the kit\'s own motion', (
    WidgetTester tester,
  ) async {
    const double ratio = 2.75;
    tester.view
      ..devicePixelRatio = ratio
      ..physicalSize = const Size(1220, 2712);
    addTearDown(tester.view.reset);

    final SemanticsHandle semantics = tester.ensureSemantics();
    addTearDown(semantics.dispose);
    await tester.pumpWidget(const MiniGlassApp());
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('About'));
    // Shown, frame by frame (the alert's ticker steps its spring per frame).
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(microseconds: 16667));
    }
    expect(find.text('Liquid Glass'), findsOneWidget);

    double opacity() =>
        tester.widget<Text>(find.text('Liquid Glass')).style!.color!.a;
    final double full = opacity();

    await tester.tap(find.text('OK').last);
    const double frame = 1 / 60;
    final List<double> seen = <double>[];
    for (var i = 0; i < 30 && find.text('Liquid Glass').evaluate().isNotEmpty;
        i++) {
      await tester.pump(const Duration(microseconds: 16667));
      if (find.text('Liquid Glass').evaluate().isEmpty) {
        break;
      }
      seen.add(opacity() / full);
    }

    // The kit's alert spring, from shown to gone; its ticker starts again
    // on the dismiss, and its first frame only takes the time.
    final GlassSpring spring = GlassSpring(
      response: 2 * math.pi / 22.9,
      dampingRatio: 1,
      tolerance: 1e-3,
      value: 1,
    )..target = 0;
    final List<double> kit = <double>[];
    for (var i = 0; i < seen.length; i++) {
      if (i > 0) {
        spring.step(frame);
      }
      kit.add(spring.value.clamp(0.0, 1.0));
    }
    var worst = 0.0;
    for (var i = 0; i < seen.length; i++) {
      worst = math.max(worst, (seen[i] - kit[i]).abs());
    }

    String row(List<double> v) =>
        v.take(14).map((double x) => x.toStringAsFixed(3)).join(' ');
    final String report = <String>[
      'dismiss, title opacity per frame (60 Hz):',
      '  app: ${row(seen)}',
      '  kit: ${row(kit)}',
      'largest difference from the kit\'s spring: ${worst.toStringAsFixed(4)}',
    ].join('\n');
    File('alert.txt').writeAsStringSync('$report\n');

    expect(seen.length, greaterThan(5));
    expect(worst, lessThan(0.02), reason: report);
    // Gone after the route's 300ms.
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Liquid Glass'), findsNothing);
  });
}
