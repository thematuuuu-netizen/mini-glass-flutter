// measurement-fix 3: the master toggle. OFF is ZERO measurement work —
// no recording, no callbacks, no launch window, no entries landing — and
// ON resumes everything. The history that already landed stays either
// way (append-only).
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mini_glass/debug/rebuild_counter.dart';

class _W extends StatelessWidget {
  const _W();

  @override
  Widget build(BuildContext context) => const SizedBox();
}

void main() {
  setUp(RebuildCounter.reset);
  tearDown(RebuildCounter.reset);

  testWidgets('OFF records nothing; a run in flight is cancelled; ON resumes',
      (WidgetTester tester) async {
    RebuildCounter.setMeasurementOn(false);
    expect(RebuildCounter.measurementOn, isFalse);
    // The live section says what is true instead of showing stale numbers.
    expect(RebuildCounter.realtimeText(), contains('measurements OFF'));

    // Nothing records while OFF: no counts, no runs, no launch window.
    RebuildCounter.record(_W);
    expect(RebuildCounter.snapshot(), isEmpty);
    RebuildCounter.startLaunch();
    RebuildCounter.flow('scroll');
    await tester.pump(const Duration(seconds: 4));
    expect(RebuildCounter.history, isEmpty);

    // A run in flight when the switch flips is cancelled WITHOUT
    // landing — its window never completed, so it has no defined end.
    RebuildCounter.setMeasurementOn(true);
    RebuildCounter.flow('scroll');
    RebuildCounter.record(_W);
    await tester.pump(const Duration(milliseconds: 100));
    RebuildCounter.setMeasurementOn(false);
    await tester.pump(const Duration(seconds: 4));
    expect(RebuildCounter.history, isEmpty);

    // ON again: the hooks record, the window lands with its counts.
    RebuildCounter.setMeasurementOn(true);
    RebuildCounter.flow('scroll');
    RebuildCounter.record(_W);
    await tester.pump(const Duration(seconds: 4));
    expect(RebuildCounter.history, hasLength(1));
    expect(RebuildCounter.history.single.label, 'scroll');
    expect(RebuildCounter.history.single.counts, contains('_W'));

    // Landed history survives a later OFF (append-only).
    RebuildCounter.setMeasurementOn(false);
    expect(RebuildCounter.history, hasLength(1));
    expect(
      RebuildCounter.historyText(),
      contains('scroll'),
    );
  });
}
