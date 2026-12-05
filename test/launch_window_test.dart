// Measurement-fix 1 + 3 (2026-12-05): the cold-launch window starts at
// main()'s first line and ends when the app settles — touching the app
// mid-launch must NOT cut it short (Round 8's bug: the first tap killed
// the launch run and the panel never came up). The launch keeps its own
// buffers while the user's scenario runs alongside.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mini_glass/debug/rebuild_counter.dart';

class _WidgetA extends StatelessWidget {
  const _WidgetA();

  @override
  Widget build(BuildContext context) => const SizedBox();
}

class _WidgetB extends StatelessWidget {
  const _WidgetB();

  @override
  Widget build(BuildContext context) => const SizedBox();
}

void main() {
  setUp(RebuildCounter.reset);
  tearDown(RebuildCounter.reset);

  testWidgets(
      'an interaction during the launch neither cuts its window nor '
      'steals its counts', (WidgetTester tester) async {
    RebuildCounter.startLaunch();
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: SizedBox(width: 400, height: 300, child: _WidgetA()),
      ),
    );
    RebuildCounter.record(_WidgetA);
    // The user touches the app: a scenario starts. Under Round 8 this
    // finished (cut) the launch run.
    RebuildCounter.flow('scroll');
    // …and a build happens after the touch. It still belongs to the
    // launch window: the launch's buffers are its own.
    RebuildCounter.record(_WidgetB);
    await tester.pump(const Duration(milliseconds: 100));
    // The scenario ends (3 s quiet) and the launch settles (1 s quiet) —
    // both land as their own entries, in order.
    await tester.pump(const Duration(seconds: 4));
    await tester.pump();

    final List<String> labels =
        RebuildCounter.history.map((RebuildRun r) => r.label).toList();
    expect(labels, contains('scroll'));
    expect(labels, contains('cold launch'));

    final RebuildRun launch = RebuildCounter.history
        .firstWhere((RebuildRun r) => r.label == 'cold launch');
    expect(launch.counts, contains('_WidgetA'));
    // The proof the window was not cut: a build after the user's touch is
    // still inside the launch's counts (Round 8 dropped it).
    expect(launch.counts, contains('_WidgetB'));
    // The window is the stated one: main() entry → settled, and it
    // really elapsed (in widget tests the settle timer runs on the fake
    // clock, the window clock on the real one — both are non-zero).
    expect(launch.windowMs, isNotNull);
    expect(launch.windowMs!, greaterThan(0));
    expect(launch.firstFrameMs, isNotNull);
    expect(launch.frameCount, 0); // widget tests deliver no FrameTimings
    expect(
      RebuildCounter.historyText(),
      contains('main() entry → settled'),
    );
  });
}
