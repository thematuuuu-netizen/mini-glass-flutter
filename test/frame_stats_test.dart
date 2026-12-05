// Measurement-fix (2026-12-05): the frame numbers must be provable
// without a phone — averages, jank against the refresh budget, and the
// log-correctness bound. Pure arithmetic, no widgets.
import 'package:flutter_test/flutter_test.dart';
import 'package:mini_glass/debug/rebuild_counter.dart';

FrameSample sample({
  int seq = 1,
  double captureMs = 0,
  double ui = 5,
  double raster = 3,
  double total = 8,
}) {
  return FrameSample(
    seq: seq,
    captureMs: captureMs,
    uiMs: ui,
    rasterMs: raster,
    totalMs: total,
    buildStartUs: seq * 16667,
  );
}

void main() {
  setUp(RebuildCounter.reset);
  tearDown(RebuildCounter.reset);

  test('the live frame log keeps only the newest bounded window', () {
    final int capacity = RebuildCounter.liveFrameCapacity;
    expect(capacity, greaterThan(0));
    for (var i = 0; i < capacity + 3; i++) {
      RebuildCounter.debugAppendFrameSample(
        uiMs: 4,
        rasterMs: 3,
        totalMs: 7,
        buildStartUs: (i + 1) * 16667,
      );
    }
    expect(RebuildCounter.liveFrames, hasLength(capacity));
    expect(RebuildCounter.droppedLiveFrames, 3);
    expect(RebuildCounter.liveFrames.first.seq, 4);
    expect(RebuildCounter.liveFrames.last.seq, capacity + 3);
    final FrameStats stats = FrameStats.compute(
      RebuildCounter.liveFrames,
      hz: 120,
    );
    expect(stats.count, capacity);
    expect(stats.avgUiMs, closeTo(4, 0.0001));
    expect(stats.avgRasterMs, closeTo(3, 0.0001));
    expect(
      RebuildCounter.realtimeText(),
      contains('3 older samples dropped'),
    );
  });

  test('the live frame log exposes an immutable snapshot', () {
    RebuildCounter.debugAppendFrameSample(
      uiMs: 5,
      rasterMs: 2,
      totalMs: 7,
      buildStartUs: 16667,
    );
    final List<FrameSample> frames = RebuildCounter.liveFrames;
    expect(
      () => frames.add(sample()),
      throwsUnsupportedError,
      reason: 'a caller must not rewrite the captured window',
    );
    RebuildCounter.debugAppendFrameSample(
      uiMs: 6,
      rasterMs: 3,
      totalMs: 9,
      buildStartUs: 33334,
    );
    expect(frames, hasLength(1), reason: 'the snapshot must not be a view');
  });

  test('reset clears the bounded-window drop accounting', () {
    final int capacity = RebuildCounter.liveFrameCapacity;
    for (var i = 0; i < capacity + 1; i++) {
      RebuildCounter.debugAppendFrameSample(
        uiMs: 1,
        rasterMs: 1,
        totalMs: 2,
        buildStartUs: (i + 1) * 16667,
      );
    }
    expect(RebuildCounter.droppedLiveFrames, 1);
    RebuildCounter.reset();
    expect(RebuildCounter.liveFrames, isEmpty);
    expect(RebuildCounter.droppedLiveFrames, 0);
  });

  test('frame statistics are the DevTools quantities over a window', () {
    final FrameStats stats = FrameStats.compute(
      <FrameSample>[
        sample(seq: 1, ui: 4, raster: 2, total: 6),
        sample(seq: 2, ui: 8, raster: 4, total: 12),
        sample(seq: 3, ui: 6, raster: 6, total: 12),
      ],
      hz: 60,
    );
    expect(stats.count, 3);
    expect(stats.avgFrameMs, closeTo(10, 0.001));
    expect(stats.avgUiMs, closeTo(6, 0.001));
    expect(stats.avgRasterMs, closeTo(4, 0.001));
    expect(stats.worstUiMs, 8);
    expect(stats.worstRasterMs, 6);
    expect(stats.budgetMs, closeTo(1000 / 60, 0.001));
  });

  test('jank counts frames over the display budget, 60 Hz and 120 Hz', () {
    // 60 Hz: budget 16.667 ms — 17 is over, 16.6 is not.
    final FrameStats at60 = FrameStats.compute(
      <FrameSample>[
        sample(seq: 1, total: 16.6),
        sample(seq: 2, total: 17),
        sample(seq: 3, total: 8),
      ],
      hz: 60,
    );
    expect(at60.jankCount, 1);
    expect(at60.jankRate, closeTo(1 / 3, 0.001));

    // 120 Hz: budget 8.333 ms — a 9 ms frame is jank here and was not
    // at 60 Hz (this is the phone's own budget, the hardcoded 16.7 is
    // wrong on its 120 Hz display).
    final FrameStats at120 = FrameStats.compute(
      <FrameSample>[
        sample(seq: 1, total: 9),
        sample(seq: 2, total: 8.3),
      ],
      hz: 120,
    );
    expect(at120.budgetMs, closeTo(1000 / 120, 0.001));
    expect(at120.jankCount, 1);
    expect(at120.jankRate, closeTo(0.5, 0.001));
  });

  test('an empty window has no averages, not zero ones', () {
    final FrameStats stats = FrameStats.compute(
      const <FrameSample>[],
      hz: 60,
    );
    expect(stats.count, 0);
    expect(stats.avgFrameMs, isNull);
    expect(stats.avgUiMs, isNull);
    expect(stats.avgRasterMs, isNull);
    expect(stats.jankCount, 0);
    expect(stats.budgetMs, closeTo(1000 / 60, 0.001));
  });

  test('the log cannot hold more frames than the display produced', () {
    // 1.0 s at 60 Hz is 60 frames (one of slack for the boundary).
    expect(FrameStats.withinFrameBudget(60, 1000, 60), isTrue);
    expect(FrameStats.withinFrameBudget(62, 1000, 60), isTrue);
    expect(FrameStats.withinFrameBudget(63, 1000, 60), isFalse);
    // 100 frames in a second at 60 Hz means double-counting.
    expect(FrameStats.withinFrameBudget(100, 1000, 60), isFalse);
    // An empty capture is always consistent.
    expect(FrameStats.withinFrameBudget(0, 0, 60), isTrue);
  });

  test('engagement joins each frame to the classes that rebuilt in it',
      () {
    final List<FrameSample> samples = <FrameSample>[
      sample(seq: 1, ui: 10),
      sample(seq: 2, ui: 20),
      sample(seq: 3, ui: 30),
    ];
    final Map<int, Set<String>> frameTypes = <int, Set<String>>{
      1: <String>{'A'},
      2: <String>{'A', 'B'},
      3: <String>{'B'},
    };
    final Map<String, int> counts = <String, int>{'A': 5, 'B': 2};
    final List<EngagedStat> engaged = RebuildCounter.engageFor(
      samples,
      counts,
      frameTypes,
    );
    // Sorted by exact builds; cost = mean UI ms of exactly those frames.
    expect(engaged.first.type, 'A');
    expect(engaged.first.builds, 5);
    expect(engaged.first.frames, 2);
    expect(engaged.first.avgUiMs, closeTo(15, 0.001)); // (10 + 20) / 2
    expect(engaged.last.type, 'B');
    expect(engaged.last.builds, 2);
    expect(engaged.last.frames, 2);
    expect(engaged.last.avgUiMs, closeTo(25, 0.001)); // (20 + 30) / 2
  });

  test('a class counted outside any frame keeps its builds, no fake cost',
      () {
    final List<EngagedStat> engaged = RebuildCounter.engageFor(
      <FrameSample>[sample(seq: 1, ui: 10)],
      <String, int>{'NoFrame': 4},
      <int, Set<String>>{},
    );
    expect(engaged, hasLength(1));
    expect(engaged.single.builds, 4);
    expect(engaged.single.frames, 0);
    expect(engaged.single.avgUiMs, isNull);
  });

  test('the live text is honest before any frame exists', () {
    // (In widget tests the engine delivers no FrameTimings, so this is
    // also the state every test panel shows.)
    expect(
      RebuildCounter.realtimeText(),
      contains('no frame captured yet'),
    );
  });

  test('the report defines every field and prints no undefined "rest"',
      () {
    final RebuildRun run = RebuildRun(
      label: 'cold launch',
      finishedAt: DateTime(2026, 12, 5, 10, 30),
      counts: <String, int>{'MyWidget': 3},
      frameCount: 2,
      avgFrameMs: 10,
      avgUiMs: 6,
      avgRasterMs: 4,
      worstUiMs: 8,
      worstRasterMs: 6,
      jankCount: 1,
      budgetMs: 8.3,
      refreshHz: 120,
      firstFrameMs: 1520,
      windowMs: 4820,
      perFrame: <FrameSample>[
        sample(seq: 1, captureMs: 100, ui: 5, raster: 3, total: 8),
        sample(seq: 2, captureMs: 116, ui: 7, raster: 4, total: 11),
      ],
      startCaptureMs: 100,
      engaged: <EngagedStat>[
        const EngagedStat(
          type: 'MyWidget',
          builds: 3,
          frames: 2,
          avgUiMs: 6.5,
        ),
      ],
    );
    final String text = run.toText();
    // Every line the fix demands: window with its rule, averages, jank
    // with budget+Hz, first frame with its definition, the DevTools
    // rebuild source, engagement with its cost definition, and a
    // per-frame table.
    expect(text, contains('main() entry → settled'));
    expect(text, contains('avg UI'));
    expect(text, contains('budget'));
    expect(text, contains('Hz display'));
    expect(text, contains('first frame 1520 ms'));
    expect(text, contains('Track widget rebuilds'));
    expect(text, contains('engaged'));
    expect(text, contains('MyWidget: 3 builds · 2 frames · avg UI 6.5 ms'));
    expect(text, contains('per-frame'));
    // The undefined Round-8 field is gone from the output.
    expect(text, isNot(contains('rest ')));
  });
}
