import 'dart:async';
import 'dart:io' show Platform;
import 'dart:ui' show FlutterView, FramePhase, PlatformDispatcher;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'device_probe.dart';
import 'vm_recorder.dart';

// `main()` starts the timeline recorder beside the counter, so one import
// covers both halves of the launch recording.
export 'vm_recorder.dart';

/// Counts `build()` calls per widget type, and keeps every measurement run
/// as its own entry in an append-only history (Fix Prompt 9, Phase A —
/// extends the Round 7 counter; still ONE counter, not two).
///
/// Two measurements (measurement-fix note, 2026-12-05):
/// - **entry** — the cold launch: the window starts at `main()`'s first
///   line (armed before anything else) and ends when the app *settles* —
///   the first moment with [launchIdle] (1.0 s) without a produced frame
///   after the first one, hard-capped by [launchCap] (30 s). DevTools
///   defines no fixed startup window (its Performance page records until
///   you press Stop), so this is the standard startup practice: launch
///   until idle, stated exactly. The window is NOT cut short by touching
///   the app: scenario runs are separate and never steal the launch's
///   samples. When the window ends the panel opens by itself.
/// - **realtime** — every frame the app draws is captured while the
///   system is on ([frameLog]), so averages (frame / UI / raster, jank
///   rate over the refresh-rate budget) can be reported during use the
///   way DevTools' frame chart does.
///
/// Definitions follow DevTools (every field says so in [RebuildRun.toText]):
/// frame = one engine frame, UI = build+layout+paint (FrameTiming's
/// buildDuration), raster = FrameTiming's rasterDuration, total =
/// FrameTiming's totalSpan; jank = total over the display budget
/// (1000/refresh Hz: 16.7 ms at 60 Hz, 8.3 ms at 120 Hz); first frame =
/// window start → first rendered frame (DevTools/`--trace-startup`
/// `timeToFirstFrameMicros` measures engine start → first frame; ours
/// starts at Dart `main()`, which excludes engine init — said so in the
/// report); rebuild counts = build() calls per widget class (DevTools:
/// Track widget rebuilds).
///
/// Debug and profile only: [enabled] is `false` in release, `record`, the
/// scenario hooks and the panel are no-ops there, and [wrap] returns its
/// child unchanged, so a release build carries neither the counts nor the
/// history nor the overlay. It never changes a widget's behaviour — it
/// only observes builds that happen anyway.
///
/// The rules of the history (A5):
/// - every run is a separate labelled entry with its own timestamp;
/// - nothing is ever overwritten; entries are only appended;
/// - counts restart from zero at the start of each run — a run interrupted
///   by another one is finished first, with what it had.
///
/// Each run's console line still prints to `flutter run`'s terminal
/// (`[rebuilds] …`), and the panel in `history_panel.dart` shows the whole
/// history on screen, with Copy and Save.
class RebuildCounter {
  RebuildCounter._();

  /// Never in release (and the release tree-shaken path changes nothing).
  static bool get enabled => !kReleaseMode;

  // ---- the master toggle (measurement-fix 3) ---------------------------

  /// The persisted master switch (AppSettings.measurements): while false
  /// there is ZERO measurement work — no frame callback, no scenario
  /// hooks, no launch window, no auto-open. Set only through
  /// [setMeasurementOn]; `AppSettings._set` calls it on every change, so
  /// the stored setting and the recording can never disagree.
  static bool _measurementOn = true;

  /// The switch's current position (the panel's toggle and tests read it).
  static bool get measurementOn => _measurementOn;

  /// Whether the engine frame callback is currently attached — [OFF]
  /// removes it, [ON] puts it back (the scope may already be mounted).
  static bool _timingsRegistered = false;

  /// Flips the master switch. OFF cancels every live window WITHOUT
  /// landing it — a window that never completed has no defined end, and
  /// the spec for OFF is zero recording — and keeps every entry already
  /// in the history (append-only; the panel still shows them). ON
  /// re-arms the frame capture from here; the launch window does not
  /// come back (a launch happens once per process).
  static void setMeasurementOn(bool on) {
    if (!enabled || on == _measurementOn) {
      return;
    }
    _measurementOn = on;
    if (on) {
      _captureWatch ??= (Stopwatch()..start());
      _registerTimings();
      debugPrint('[history] measurements ON');
    } else {
      _unregisterTimings();
      _timer?.cancel();
      _timer = null;
      _scenario = '';
      _counts.clear();
      _runSamples.clear();
      _pendingBattery = null;
      _launchIdleTimer?.cancel();
      _launchIdleTimer = null;
      _launchCapTimer?.cancel();
      _launchCapTimer = null;
      _launchTickScheduled = false;
      _launchLive = false;
      _launchCounts.clear();
      _launchSamples.clear();
      _launchBattery = null;
      _pendingTypes.clear();
      _frameTypes.clear();
      _frameLog.clear();
      _frameSeq = 0;
      _droppedLiveFrames = 0;
      _allCounts.clear();
      debugPrint('[history] measurements OFF — no recording, no callbacks');
    }
  }

  /// Attaches the engine frame callback once (idempotent).
  static void _registerTimings() {
    if (!enabled || !_measurementOn || _timingsRegistered) {
      return;
    }
    try {
      SchedulerBinding.instance.addTimingsCallback(_onFrameTimings);
      _timingsRegistered = true;
    } catch (_) {
      // No binding yet — a pure unit test flipping the toggle. The
      // scope's initState attaches the callback when the tree mounts.
    }
  }

  /// Detaches it (idempotent) — OFF's "no callbacks" made concrete.
  static void _unregisterTimings() {
    if (!_timingsRegistered) {
      return;
    }
    SchedulerBinding.instance.removeTimingsCallback(_onFrameTimings);
    _timingsRegistered = false;
  }

  // ---- the two measurement windows, stated in every report -------------

  /// The entry window's settle rule: the app is settled after this long
  /// with no produced frame (after the first frame). Chosen as the
  /// standard "launch until idle" startup practice; DevTools has no fixed
  /// startup window to copy.
  static const Duration launchIdle = Duration(seconds: 1);

  /// Hard cap on the entry window, so a never-idle app still lands an
  /// entry. Stated in the report alongside the settle rule.
  static const Duration launchCap = Duration(seconds: 30);

  // ---- scenario state (a pulse or a flow, one live at a time) ----------

  static final Map<Type, int> _counts = <Type, int>{};

  /// Every `build()` since the capture started — the realtime window's
  /// exact per-class build counts (entries use their own run counts).
  static final Map<String, int> _allCounts = <String, int>{};
  static String _scenario = '';
  static Timer? _timer;
  static final List<FrameSample> _runSamples = <FrameSample>[];

  /// The battery/thermal reading taken when the live run started, resolved
  /// when the entry is written.
  static Future<DeviceReading?>? _pendingBattery;

  /// Capture-clock offsets (monotonic ms) of the live run's start, so the
  /// per-frame lines can say "ms from the run's start".
  static double _runStartCaptureMs = 0;

  static final List<RebuildRun> _history = <RebuildRun>[];

  /// Bumped once per appended entry; the panel rebuilds on it.
  static final ValueNotifier<int> revision = ValueNotifier<int>(0);

  /// Whether the panel is on screen; set on every entry, cleared by
  /// [dismissReport] and when a fresh app tree mounts.
  static final ValueNotifier<bool> panelVisible = ValueNotifier<bool>(false);

  // ---- the frame capture (one path, every frame exactly once) ----------

  /// Every frame the app has drawn since the capture clock started — the
  /// realtime measurement's data and the source both entries slice from.
  /// The live window is bounded, like [_frameTypes]: a long session must
  /// not retain forever (and recompute engagement over) every frame.
  static final List<FrameSample> _frameLog = <FrameSample>[];
  static const int _maxFrames = 20000;
  static int _frameSeq = 0;

  /// How many old live samples the bounded log has dropped. Debug-only;
  /// landed scenario/launch entries keep their own complete sample lists.
  static int _droppedLiveFrames = 0;

  /// Read-only count of live samples discarded by the bounded window.
  static int get droppedLiveFrames => _droppedLiveFrames;

  /// Test seam: feed one engine sample through the same append/trim path
  /// as [_onFrameTimings]. Returns the sample that was appended. Never
  /// changes a widget or records a frame that did not exist.
  @visibleForTesting
  static FrameSample debugAppendFrameSample({
    required double uiMs,
    required double rasterMs,
    required double totalMs,
    required int buildStartUs,
  }) {
    final FrameSample sample = FrameSample(
      seq: ++_frameSeq,
      captureMs: _captureMs,
      uiMs: uiMs,
      rasterMs: rasterMs,
      totalMs: totalMs,
      buildStartUs: buildStartUs,
    );
    _frameLog.add(sample);
    _trimFrameLog();
    return sample;
  }

  /// A copy of the live frames, for tests and diagnostics. The panel uses
  /// [realtimeText], which reads the bounded log without copying it.
  static List<FrameSample> get liveFrames =>
      List<FrameSample>.unmodifiable(_frameLog);

  /// Drops samples beyond the newest [_maxFrames]. The live text reports
  /// the running total; the console says so once, not on every later frame.
  /// This is a live-window bound, not a correction to engine timings.
  static void _trimFrameLog() {
    if (_frameLog.length <= _maxFrames) {
      return;
    }
    final int excess = _frameLog.length - _maxFrames;
    final bool firstDrop = _droppedLiveFrames == 0;
    _frameLog.removeRange(0, excess);
    _droppedLiveFrames += excess;
    if (firstDrop) {
      debugPrint(
        '[history] live log bounded to the newest $_maxFrames frames; '
        'older samples will be dropped from the live window only',
      );
    }
  }

  /// Monotonic capture clock: armed at `main()`'s first line (the entry
  /// window's start), at [startLaunch], or when the app tree attaches the
  /// capture — whichever comes first. Never wall-clock: the log-correctness
  /// rules demand monotonic timestamps.
  static Stopwatch? _captureWatch;

  /// Widget classes whose `record()` ran since the last delivered frame
  /// batch — attributed to the batch's latest frame (see [_frameTypes]).
  static final Set<String> _pendingTypes = <String>{};

  /// frame seq → the widget classes that called build() in that frame
  /// (batched deliveries attribute to the batch's latest frame — the one
  /// whose build was current when the records ran).
  static final Map<int, Set<String>> _frameTypes = <int, Set<String>>{};

  // ---- the cold-launch entry (A4 / measurement-fix 1) ------------------

  static Stopwatch? _launchWatch;
  static DateTime? _launchWall;
  static double _launchStartCaptureMs = 0;
  static bool _launchLive = false;
  static bool _launchTickScheduled = false;

  /// Window-start → first drawn frame, taken from the settle chain's
  /// first tick (the first frame's arrival — engine timing delivery is
  /// not needed for it).
  static double? _launchFirstFrameMs;
  static final List<FrameSample> _launchSamples = <FrameSample>[];
  static final Map<Type, int> _launchCounts = <Type, int>{};
  static Future<DeviceReading?>? _launchBattery;
  static Timer? _launchIdleTimer;
  static Timer? _launchCapTimer;

  /// Arms the entry window's clock. Called on the FIRST line of `main()`
  /// — before the binding, before anything — so the window starts at the
  /// earliest Dart-visible moment of the launch (the tap→main gap is
  /// engine startup, which only DevTools' timeline shows).
  static void armLaunchClock() {
    if (!enabled) {
      return;
    }
    if (_captureWatch == null || !_captureWatch!.isRunning) {
      _captureWatch = Stopwatch()..start();
    }
    if (_launchWatch == null || !_launchWatch!.isRunning) {
      _launchWatch = Stopwatch()..start();
      _launchWall = DateTime.now();
    }
  }

  static double get _captureMs =>
      _captureWatch == null ? 0 : _captureWatch!.elapsedMicroseconds / 1000.0;

  /// Starts the cold-launch entry: its own buffers, its battery reading,
  /// the VM's timeline recording (so the bubble's DevTools Performance has
  /// the launch in it), and the settle chain that ends the window. No tap
  /// to start; the entry lands when the app settles (or at the cap), and
  /// the panel opens with it.
  static void startLaunch() {
    if (!enabled || !_measurementOn || _launchLive) {
      return;
    }
    armLaunchClock();
    _launchLive = true;
    _launchFirstFrameMs = null;
    _launchSamples.clear();
    _launchCounts.clear();
    _launchBattery = DeviceProbe.read();
    _launchStartCaptureMs = _captureMs;
    unawaited(VmRecorder.beginLaunch(since: _launchWall));
    _launchIdleTimer?.cancel();
    _launchIdleTimer = null;
    _launchCapTimer?.cancel();
    _launchCapTimer = Timer(launchCap, _finishLaunch);
    _scheduleLaunchTick();
  }

  /// One post-frame step of the settle chain: while frames keep coming the
  /// chain follows them; the first quiet frame starts the settle timer.
  static void _scheduleLaunchTick() {
    if (!_launchLive || _launchTickScheduled) {
      return;
    }
    _launchTickScheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((Duration _) {
      _launchTickScheduled = false;
      if (!_launchLive) {
        return;
      }
      _launchFirstFrameMs ??= _launchWatch == null
          ? null
          : _launchWatch!.elapsedMicroseconds / 1000.0;
      if (SchedulerBinding.instance.hasScheduledFrame) {
        _scheduleLaunchTick();
      } else {
        _launchIdleTimer?.cancel();
        _launchIdleTimer = Timer(launchIdle, _finishLaunch);
      }
    });
    SchedulerBinding.instance.ensureVisualUpdate();
  }

  /// Ends the entry window (settle or cap) and lands the entry: window,
  /// frames, averages, jank, first frame, rebuilds — then the panel opens
  /// by itself (measurement-fix 4). Never called by a scenario: touching
  /// the app cannot cut the launch short.
  static void _finishLaunch() {
    if (!_launchLive) {
      return;
    }
    _launchLive = false;
    _launchIdleTimer?.cancel();
    _launchIdleTimer = null;
    _launchCapTimer?.cancel();
    _launchCapTimer = null;
    final double windowMs =
        _launchWatch == null ? 0 : _launchWatch!.elapsedMicroseconds / 1000.0;
    _launchWatch?.stop();
    final List<FrameSample> samples = List<FrameSample>.of(_launchSamples);
    final Map<Type, int> counts = Map<Type, int>.of(_launchCounts);
    final Future<DeviceReading?> battery =
        _launchBattery ?? Future<DeviceReading?>.value();
    _launchBattery = null;
    final FrameStats stats = FrameStats.compute(samples);
    final Map<String, int> countsByType = <String, int>{
      for (final MapEntry<Type, int> e in counts.entries)
        e.key.toString(): e.value,
    };

    // Log-correctness check (measurement-fix 5): the capture cannot hold
    // more frames than the display could have produced in the window.
    if (!FrameStats.withinFrameBudget(samples.length, windowMs, stats.hz)) {
      debugPrint(
        '[history] LOG BUG: ${samples.length} frames in '
        '${windowMs.round()} ms exceeds ${stats.hz} Hz capacity',
      );
    }

    final RebuildRun run = RebuildRun(
      label: 'cold launch',
      finishedAt: DateTime.now(),
      counts: countsByType,
      frameCount: samples.length,
      avgFrameMs: stats.avgFrameMs,
      avgUiMs: stats.avgUiMs,
      avgRasterMs: stats.avgRasterMs,
      worstUiMs: stats.worstUiMs,
      worstRasterMs: stats.worstRasterMs,
      jankCount: stats.jankCount,
      budgetMs: stats.budgetMs,
      refreshHz: stats.hz,
      firstFrameMs: _launchFirstFrameMs,
      windowMs: windowMs,
      perFrame: samples,
      startCaptureMs: _launchStartCaptureMs,
      engaged: engageFor(samples, countsByType, _frameTypes),
      vmAutoRecord: VmRecorder.recording,
    );
    _history.add(run);
    revision.value++;
    debugPrint(
      '[history] appended: cold launch -> ${_history.length} entries '
      '(window ${windowMs.round()} ms, ${samples.length} frames)',
    );
    // The entry lands and the user must not go looking for it (4): the
    // panel opens by itself — only while the master switch is ON, and
    // never in widget tests (it would cover the content later tests tap).
    if (_measurementOn && !Platform.environment.containsKey('FLUTTER_TEST')) {
      panelVisible.value = true;
    }

    unawaited(
      battery
          .timeout(const Duration(seconds: 2), onTimeout: () => null)
          .then((DeviceReading? reading) {
            run.batteryPercent = reading?.batteryPercent;
            run.batteryTempC = reading?.batteryTempC;
            run.thermalStatus = reading?.thermalStatus;
            revision.value++;
          })
          .catchError((Object error) {
            debugPrint('[history] battery fill failed: $error');
          }),
    );
    unawaited(
      VmRecorder.launchCpuTop()
          .timeout(const Duration(seconds: 2), onTimeout: () => const <String>[])
          .then((List<String> top) {
            run.cpuTop = top;
            revision.value++;
          })
          .catchError((Object error) {
            debugPrint('[history] cpu fill failed: $error');
          }),
    );
  }

  /// One `build()` of [type] (the widget class, not its State).
  static void record(Type type) {
    if (!enabled || !_measurementOn) {
      return;
    }
    _counts.update(type, (int n) => n + 1, ifAbsent: () => 1);
    _allCounts.update(type.toString(), (int n) => n + 1, ifAbsent: () => 1);
    if (_launchLive) {
      _launchCounts.update(type, (int n) => n + 1, ifAbsent: () => 1);
    }
    _pendingTypes.add(type.toString());
  }

  /// A discrete event: finish whatever run is under way (its own entry),
  /// then fresh counts now, entry after [quiet] of quiet.
  static void pulse(
    String name, {
    Duration quiet = const Duration(milliseconds: 600),
  }) {
    if (!enabled || !_measurementOn) {
      return;
    }
    _beginRun(name, quiet);
  }

  /// A continuous interaction: counts accumulate while it goes on (each call
  /// while the window is live only extends it), entry after [quiet] of
  /// quiet. A different run under way is finished first, with what it had.
  /// Never touches the launch entry's window or buffers.
  static void flow(
    String name, {
    Duration quiet = const Duration(seconds: 3),
  }) {
    if (!enabled || !_measurementOn) {
      return;
    }
    if (_scenario == name && _timer != null && _timer!.isActive) {
      _restart(quiet);
      return;
    }
    _beginRun(name, quiet);
  }

  static void _beginRun(String name, Duration quiet) {
    if (_scenario.isNotEmpty) {
      // Interleaved runs: the run that was under way keeps everything it
      // had collected — it is appended, never overwritten (A5).
      _finish();
    }
    _counts.clear();
    _runSamples.clear();
    _scenario = name;
    _runStartCaptureMs = _captureMs;
    _pendingBattery = DeviceProbe.read();
    _restart(quiet);
  }

  static void _restart(Duration quiet) {
    _timer?.cancel();
    _timer = Timer(quiet, _finish);
  }

  /// Ends the live scenario run: the console line prints at once (as
  /// Round 7 did), then the entry — frames with averages and jank over
  /// the refresh budget, battery, rebuilds — is appended in order.
  static void _finish() {
    final String label = _scenario;
    if (label.isEmpty) {
      _timer?.cancel();
      _timer = null;
      return;
    }
    final Map<Type, int> counts = Map<Type, int>.of(_counts);
    final List<FrameSample> samples = List<FrameSample>.of(_runSamples);
    final Future<DeviceReading?> battery =
        _pendingBattery ?? Future<DeviceReading?>.value();
    _timer?.cancel();
    _timer = null;
    _scenario = '';
    _counts.clear();
    _runSamples.clear();
    _pendingBattery = null;

    // The console line, unchanged from Round 7 (docs/PROFILING.md reads
    // `[rebuilds]` from the terminal).
    final List<MapEntry<Type, int>> top = counts.entries.toList()
      ..sort(
        (MapEntry<Type, int> a, MapEntry<Type, int> b) =>
            b.value.compareTo(a.value),
      );
    final int n = top.length < 10 ? top.length : 10;
    final StringBuffer line = StringBuffer(
      '[rebuilds] $label: top $n of ${counts.length} types',
    );
    for (var i = 0; i < n; i++) {
      line.write('\n  ${i + 1}. ${top[i].key}: ${top[i].value}');
    }
    debugPrint(line.toString());

    final FrameStats stats = FrameStats.compute(samples);
    final Map<String, int> countsByType = <String, int>{
      for (final MapEntry<Type, int> e in counts.entries)
        e.key.toString(): e.value,
    };
    final RebuildRun run = RebuildRun(
      label: label,
      finishedAt: DateTime.now(),
      counts: countsByType,
      frameCount: samples.length,
      avgFrameMs: stats.avgFrameMs,
      avgUiMs: stats.avgUiMs,
      avgRasterMs: stats.avgRasterMs,
      worstUiMs: stats.worstUiMs,
      worstRasterMs: stats.worstRasterMs,
      jankCount: stats.jankCount,
      budgetMs: stats.budgetMs,
      refreshHz: stats.hz,
      perFrame: samples,
      startCaptureMs: _runStartCaptureMs,
      engaged: engageFor(samples, countsByType, _frameTypes),
    );
    _history.add(run);
    revision.value++;
    debugPrint('[history] appended: $label -> ${_history.length} entries');
    // The panel is a phone QA surface; in widget tests it would cover the
    // very content later tests tap and drag. Tests that exercise the panel
    // pump it directly; this only raises it on a real run's finish — and
    // never while the master switch is OFF.
    if (_measurementOn && !Platform.environment.containsKey('FLUTTER_TEST')) {
      panelVisible.value = true;
    }

    unawaited(
      battery
          .timeout(const Duration(seconds: 2), onTimeout: () => null)
          .then((DeviceReading? reading) {
            run.batteryPercent = reading?.batteryPercent;
            run.batteryTempC = reading?.batteryTempC;
            run.thermalStatus = reading?.thermalStatus;
            revision.value++;
          })
          .catchError((Object error) {
            debugPrint('[history] battery fill failed: $error');
          }),
    );
  }

  /// Drops any pending window and counts, WITHOUT writing an entry (tests
  /// use this to isolate a scenario). The history itself is untouched —
  /// use [clearHistory] for that.
  static void reset() {
    _timer?.cancel();
    _timer = null;
    _launchIdleTimer?.cancel();
    _launchIdleTimer = null;
    _launchCapTimer?.cancel();
    _launchCapTimer = null;
    _launchTickScheduled = false;
    _launchLive = false;
    _measurementOn = true;
    // Detach before forgetting the flag: a reset between tests can run
    // while the previous test's scope is still mounted — the callback
    // must not survive it (double registration would capture every
    // frame twice).
    _unregisterTimings();
    _counts.clear();
    _allCounts.clear();
    _runSamples.clear();
    _launchCounts.clear();
    _launchSamples.clear();
    _scenario = '';
    _pendingBattery = null;
    _launchBattery = null;
    _pendingTypes.clear();
    _frameTypes.clear();
    _frameLog.clear();
    _frameSeq = 0;
    _droppedLiveFrames = 0;
    _captureWatch?.stop();
    _captureWatch = null;
    _launchWatch?.stop();
    _launchWatch = null;
    _launchWall = null;
    _launchFirstFrameMs = null;
    _launchStartCaptureMs = 0;
    _runStartCaptureMs = 0;
  }

  /// The appended entries, oldest first (a copy — nothing outside can
  /// rewrite what is already recorded).
  static List<RebuildRun> get history =>
      List<RebuildRun>.unmodifiable(_history);

  /// Empties the history (tests only; the app never clears it).
  static void clearHistory() {
    _history.clear();
    revision.value++;
  }

  /// A copy of the counts so far (tests read the measurement directly,
  /// without waiting for the report window).
  static Map<Type, int> snapshot() => Map<Type, int>.of(_counts);

  /// The whole history as the plain text Copy and Save hand over (A6).
  static String historyText() {
    final StringBuffer out = StringBuffer(
      'Mini Glass measurement history (${_history.length} runs)\n',
    );
    for (final RebuildRun run in _history) {
      out.write('\n${run.toText()}\n');
    }
    return out.toString();
  }

  /// The realtime measurement as plain text (the panel's live section):
  /// DevTools' frame-chart averages and jank rate over the retained live
  /// window, plus the widget classes engaged in that window with their
  /// average cost. Recomputed on every call — the panel ticks it once a
  /// second while open.
  static String realtimeText() {
    if (!_measurementOn) {
      return 'live — measurements OFF; history below still shows what '
          'was recorded';
    }
    if (_frameLog.isEmpty) {
      return 'live — no frame captured yet';
    }
    final FrameStats stats = FrameStats.compute(_frameLog);
    final List<EngagedStat> engaged = engageFor(
      _frameLog,
      _allCounts,
      _frameTypes,
    );
    // The window the numbers cover, on the capture clock (armed at
    // main()'s first line): first to last captured frame — an OFF stretch
    // in between shows up as a gap between these two numbers.
    final double fromS = _frameLog.first.captureMs / 1000.0;
    final double toS = _frameLog.last.captureMs / 1000.0;
    final StringBuffer out = StringBuffer(
      'live — window t=${fromS.toStringAsFixed(1)} s → '
      't=${toS.toStringAsFixed(1)} s (capture clock, since main()):\n',
    );
    out.write(
      '  frames ${stats.count}'
      ' · avg frame ${stats.avgFrameMs!.toStringAsFixed(1)} ms'
      ' · avg UI ${stats.avgUiMs!.toStringAsFixed(1)} ms'
      ' · avg raster ${stats.avgRasterMs!.toStringAsFixed(1)} ms\n',
    );
    out.write(
      '  jank ${stats.jankCount}/${stats.count}'
      ' (${(stats.jankRate * 100).toStringAsFixed(1)}%)'
      ' over the ${stats.budgetMs.toStringAsFixed(1)} ms budget'
      ' (${stats.hz.toStringAsFixed(1)} Hz display)\n',
    );
    if (_droppedLiveFrames > 0) {
      out.writeln(
        '  live log bounded to the newest $_maxFrames frames; '
        '$_droppedLiveFrames older samples dropped',
      );
    }
    if (engaged.isNotEmpty) {
      out.write(
        '  engaged — top rebuilders (cost = avg UI ms of the frames each '
        'class rebuilt in):\n',
      );
      const int liveLimit = 10;
      for (final EngagedStat e in engaged.take(liveLimit)) {
        final String cost = e.avgUiMs == null
            ? ''
            : ' · avg UI ${e.avgUiMs!.toStringAsFixed(1)} ms';
        out.write(
          '    ${e.type}: ${e.builds} builds · ${e.frames} frames$cost\n',
        );
      }
      if (engaged.length > liveLimit) {
        out.write('    … ${engaged.length - liveLimit} more classes\n');
      }
    }
    return out.toString();
  }

  /// Which widget classes were engaged in [samples] — every class whose
  /// `build()` ran in one of the window's frames, with how many builds it
  /// had ([counts] — exact, from `record()`), how many frames it touched,
  /// and its average cost: the mean UI ms of exactly those frames (the
  /// DevTools "Track widget rebuilds" list plus the frame-chart cost of
  /// the frames it appears in). Sorted by builds, then frames.
  static List<EngagedStat> engageFor(
    List<FrameSample> samples,
    Map<String, int> counts,
    Map<int, Set<String>> frameTypes,
  ) {
    final Map<String, int> frames = <String, int>{};
    final Map<String, double> uiSum = <String, double>{};
    for (final FrameSample s in samples) {
      final Set<String>? types = frameTypes[s.seq];
      if (types == null) {
        continue;
      }
      for (final String type in types) {
        frames[type] = (frames[type] ?? 0) + 1;
        uiSum[type] = (uiSum[type] ?? 0) + s.uiMs;
      }
    }
    final List<EngagedStat> result = <EngagedStat>[
      for (final MapEntry<String, int> e in frames.entries)
        EngagedStat(
          type: e.key,
          builds: counts[e.key] ?? 0,
          frames: e.value,
          avgUiMs: uiSum[e.key]! / e.value,
        ),
    ];
    // A class with builds but no attributed frame (recorded outside a
    // frame — tests, or between frames) still belongs in the list, at its
    // counts' position, with no cost to invent.
    for (final MapEntry<String, int> c in counts.entries) {
      if (!frames.containsKey(c.key)) {
        result.add(
          EngagedStat(type: c.key, builds: c.value, frames: 0, avgUiMs: null),
        );
      }
    }
    result.sort(
      (EngagedStat a, EngagedStat b) =>
          b.builds != a.builds
          ? b.builds.compareTo(a.builds)
          : b.frames.compareTo(a.frames),
    );
    return result;
  }

  /// Hides the panel (the × on it).
  static void dismissReport() => panelVisible.value = false;

  /// Puts [child] under the counter's lifecycle in debug/profile; in
  /// release (or when [isRelease] says so, for the test of that path) it
  /// is [child] itself, unchanged.
  static Widget wrap(Widget child, {bool? isRelease}) {
    final bool release = isRelease ?? kReleaseMode;
    if (release) {
      return child;
    }
    return _RebuildScope(child: child);
  }

  // ---- frame capture (called by _RebuildScope) -------------------------

  /// The engine's frame timings — the ONE place frames enter the log.
  /// Every frame is captured exactly once (a single registered callback;
  /// seq increments in delivery order), timestamps are checked for
  /// monotonicity, frame numbers are checked within each delivered batch,
  /// and the samples fan out to the live log, the live scenario run and
  /// the launch window.
  static void _onFrameTimings(List<FrameTiming> timings) {
    if (!enabled || !_measurementOn || timings.isEmpty) {
      return;
    }
    final FrameSample? lastLogged =
        _frameLog.isEmpty ? null : _frameLog.last;
    int? prevBuildUs = lastLogged?.buildStartUs;
    int? prevFrameNumber;
    int lastSeq = -1;
    for (final FrameTiming timing in timings) {
      final int seq = ++_frameSeq;
      // Same epoch across frames and monotonic (dart:ui's contract) —
      // a frame older than the last one logged means out-of-order capture.
      final int buildUs = timing.timestampInMicroseconds(FramePhase.buildStart);
      if (prevBuildUs != null && buildUs < prevBuildUs) {
        debugPrint('[history] LOG BUG: frame timestamps went backwards');
      }
      // Within this delivered batch the engine's frame numbers should
      // increase; a repeat or reversal would double-count or reorder it.
      // Cross-batch delivery is not reconstructed here.
      final int frameNumber = timing.frameNumber;
      if (prevFrameNumber != null &&
          frameNumber >= 0 &&
          prevFrameNumber >= 0 &&
          frameNumber <= prevFrameNumber) {
        debugPrint(
          '[history] LOG BUG: engine frame $frameNumber after '
          '$prevFrameNumber — a frame was captured twice',
        );
      }
      prevBuildUs = buildUs;
      prevFrameNumber = frameNumber;
      final FrameSample sample = FrameSample(
        seq: seq,
        captureMs: _captureMs,
        uiMs: timing.buildDuration.inMicroseconds / 1000.0,
        rasterMs: timing.rasterDuration.inMicroseconds / 1000.0,
        totalMs: timing.totalSpan.inMicroseconds / 1000.0,
        buildStartUs: buildUs,
      );
      _frameLog.add(sample);
      if (_scenario.isNotEmpty) {
        _runSamples.add(sample);
      }
      if (_launchLive) {
        _launchSamples.add(sample);
      }
      lastSeq = seq;
    }
    // Trim once per delivered batch rather than shifting the bounded list
    // for every sample in it. Scenario and launch buffers stay complete.
    _trimFrameLog();
    // Engagement attribution: the classes recorded since the last batch
    // belong to this batch's latest frame (its build was the current one).
    if (lastSeq >= 0 && _pendingTypes.isNotEmpty) {
      _frameTypes[lastSeq] = Set<String>.of(_pendingTypes);
      _pendingTypes.clear();
      // Bounded: the map keeps the last 20000 frames (~2.8 min at
      // 120 Hz) — entries freeze their engagement when they land, and a
      // longer window would only grow memory without new information.
      while (_frameTypes.length > 20000) {
        _frameTypes.remove(_frameTypes.keys.first);
      }
    }
    if (_launchLive) {
      // A frame arrived: the app is not idle — hold the settle timer and
      // keep following frames.
      _launchIdleTimer?.cancel();
      _launchIdleTimer = null;
      _scheduleLaunchTick();
    }
  }

  /// The live log's frame cap, exposed read-only for diagnostics/tests.
  /// Kept small enough for bounded long-session memory and live recompute.
  static int get liveFrameCapacity => _maxFrames;
}

/// One engine frame, captured exactly once: sequence, monotonic capture
/// offset, and the DevTools quantities (UI / raster / total ms).
class FrameSample {
  FrameSample({
    required this.seq,
    required this.captureMs,
    required this.uiMs,
    required this.rasterMs,
    required this.totalMs,
    required this.buildStartUs,
  });

  /// Global capture order (delivery order), starting at 1.
  final int seq;

  /// Milliseconds on the capture clock (monotonic, armed at `main()`).
  final double captureMs;

  /// Build+layout+paint time — DevTools' UI thread ms (FrameTiming's
  /// buildDuration).
  final double uiMs;

  /// Raster time — DevTools' raster thread ms (FrameTiming's
  /// rasterDuration).
  final double rasterMs;

  /// Whole frame — DevTools' frame time (FrameTiming's totalSpan). Jank
  /// is counted against this.
  final double totalMs;

  /// The engine's build-start stamp in microseconds — same epoch across
  /// frames, monotonic; the log-order check compares these. Frame numbers
  /// are also checked for repeats within each delivered timing batch.
  final int buildStartUs;
}

/// Frame statistics over a window — the DevTools quantities, computed one
/// way everywhere (entry, scenario, realtime): averages, worst, and jank
/// over the display's own budget.
class FrameStats {
  const FrameStats({
    required this.count,
    required this.avgFrameMs,
    required this.avgUiMs,
    required this.avgRasterMs,
    required this.worstUiMs,
    required this.worstRasterMs,
    required this.jankCount,
    required this.budgetMs,
    required this.hz,
  });

  factory FrameStats.compute(List<FrameSample> samples, {double? hz}) {
    final double refresh = hz ?? refreshHzNow();
    final double budget = 1000.0 / refresh;
    if (samples.isEmpty) {
      return FrameStats(
        count: 0,
        avgFrameMs: null,
        avgUiMs: null,
        avgRasterMs: null,
        worstUiMs: 0,
        worstRasterMs: 0,
        jankCount: 0,
        budgetMs: budget,
        hz: refresh,
      );
    }
    double sumFrame = 0;
    double sumUi = 0;
    double sumRaster = 0;
    double worstUi = 0;
    double worstRaster = 0;
    int jank = 0;
    for (final FrameSample s in samples) {
      sumFrame += s.totalMs;
      sumUi += s.uiMs;
      sumRaster += s.rasterMs;
      if (s.uiMs > worstUi) {
        worstUi = s.uiMs;
      }
      if (s.rasterMs > worstRaster) {
        worstRaster = s.rasterMs;
      }
      if (s.totalMs > budget) {
        jank++;
      }
    }
    final int n = samples.length;
    return FrameStats(
      count: n,
      avgFrameMs: sumFrame / n,
      avgUiMs: sumUi / n,
      avgRasterMs: sumRaster / n,
      worstUiMs: worstUi,
      worstRasterMs: worstRaster,
      jankCount: jank,
      budgetMs: budget,
      hz: refresh,
    );
  }

  final int count;
  final double? avgFrameMs;
  final double? avgUiMs;
  final double? avgRasterMs;
  final double worstUiMs;
  final double worstRasterMs;
  final int jankCount;

  /// Frame budget in ms: 1000/Hz — 16.7 at 60 Hz, 8.3 at 120 Hz.
  final double budgetMs;

  /// The display's refresh rate in Hz (60 when the platform won't say).
  final double hz;

  /// Share of frames over [budgetMs] — DevTools' jank rate.
  double get jankRate => count == 0 ? 0 : jankCount / count;

  /// The connected display's refresh rate, or 60 when unknown — jank is
  /// judged against the budget the display actually gives.
  static double refreshHzNow() {
    try {
      for (final FlutterView view in PlatformDispatcher.instance.views) {
        final double hz = view.display.refreshRate;
        if (hz.isFinite && hz > 0) {
          return hz;
        }
      }
    } catch (_) {
      // A platform without the display info falls through to 60.
      return 60;
    }
    return 60;
  }

  /// Log-correctness bound: a capture cannot hold more frames than the
  /// display could produce in the window (window × Hz, one frame of slack
  /// for the boundary). False means frames were double-counted.
  static bool withinFrameBudget(int count, double windowMs, double hz) =>
      count <= (windowMs / 1000.0) * hz + 2;
}

/// One widget class engaged in a window: how many builds it had (exact,
/// from `record()`), how many of the window's frames it rebuilt in, and
/// its average cost — the mean UI ms of exactly those frames. Null cost
/// means no frame carried the class (it was recorded outside one).
class EngagedStat {
  const EngagedStat({
    required this.type,
    required this.builds,
    required this.frames,
    required this.avgUiMs,
  });

  final String type;
  final int builds;
  final int frames;
  final double? avgUiMs;
}

/// One appended measurement run. Counts, frames and order are fixed the
/// moment it lands (A5: nothing is ever overwritten); the battery line
/// and the launch CPU sample fill their own fields in when the reading
/// arrives — they are optional, the entry is not.
///
/// Every field's definition is printed by [toText] — DevTools' definition
/// where DevTools has one, and a precise statement where it does not (or
/// the field is not printed at all).
class RebuildRun {
  RebuildRun({
    required this.label,
    required this.finishedAt,
    required this.counts,
    required this.frameCount,
    required this.avgFrameMs,
    required this.avgUiMs,
    required this.avgRasterMs,
    required this.worstUiMs,
    required this.worstRasterMs,
    required this.jankCount,
    required this.budgetMs,
    required this.refreshHz,
    this.firstFrameMs,
    this.windowMs,
    this.perFrame = const <FrameSample>[],
    this.startCaptureMs = 0,
    this.engaged = const <EngagedStat>[],
    this.batteryPercent,
    this.batteryTempC,
    this.thermalStatus,
    this.cpuTop = const <String>[],
    this.vmAutoRecord,
  });

  /// The scenario's label: cold launch / tab switch / slider drag / scroll /
  /// tap glass button / tap segment / …
  final String label;

  final DateTime finishedAt;

  /// Builds per widget type for this run only (counts restarted at its
  /// start), keyed by the widget class name. DevTools: Track widget
  /// rebuilds — build() calls, nothing else.
  final Map<String, int> counts;

  final int frameCount;

  /// Averages over the window's frames — DevTools' frame chart shows the
  /// same three means. Null when the window drew no frame.
  final double? avgFrameMs;
  final double? avgUiMs;
  final double? avgRasterMs;

  final double worstUiMs;
  final double worstRasterMs;
  final int jankCount;

  /// Jank budget (1000/Hz) and the refresh rate it came from.
  final double? budgetMs;
  final double? refreshHz;

  /// Launch only: window start → first rendered frame. DevTools/
  /// `--trace-startup`'s timeToFirstFrame starts at engine start; this
  /// starts at Dart `main()` (said so in [toText]).
  final double? firstFrameMs;

  /// Launch only: the window's length — `main()`'s first line → settled
  /// ([RebuildCounter.launchIdle] without a frame, capped by
  /// [RebuildCounter.launchCap]). Replaces Round 8's undefined "rest".
  final double? windowMs;

  /// Every frame of this run, in capture order — the per-frame table.
  final List<FrameSample> perFrame;

  /// Capture-clock offset of the run's start; per-frame lines print
  /// `captureMs − startCaptureMs`.
  final double startCaptureMs;

  /// The classes engaged in this window, frozen when the entry landed —
  /// [RebuildCounter.engageFor]'s definition, printed by [toText].
  final List<EngagedStat> engaged;

  /// Filled in by the reading when it arrives (never blocks the entry).
  double? batteryPercent;
  double? batteryTempC;
  String? thermalStatus;

  /// Launch only: the VM profiler's top methods over the launch window.
  List<String> cpuTop;

  /// Launch only: whether the VM timeline was actually auto-recording —
  /// the panel reports the fact instead of assuming it.
  final bool? vmAutoRecord;

  /// Share of this run's frames over the budget (DevTools' jank rate).
  double get jankRate => frameCount == 0 ? 0 : jankCount / frameCount;

  String toText() {
    final StringBuffer out = StringBuffer('== $label — ${_stamp(finishedAt)} ==\n');
    if (windowMs != null) {
      out.write(
        'window ${windowMs!.round()} ms — main() entry → settled '
        '(${RebuildCounter.launchIdle.inMilliseconds} ms without a frame), '
        'cap ${RebuildCounter.launchCap.inSeconds} s\n',
      );
    }
    if (frameCount == 0) {
      out.write('frames 0 — no engine frame in this window\n');
    } else {
      out.write(
        'frames $frameCount'
        ' · avg frame ${avgFrameMs!.toStringAsFixed(1)} ms'
        ' · avg UI ${avgUiMs!.toStringAsFixed(1)} ms'
        ' · avg raster ${avgRasterMs!.toStringAsFixed(1)} ms\n',
      );
      out.write(
        'jank $jankCount/$frameCount (${(jankRate * 100).toStringAsFixed(1)}%)'
        ' over the ${budgetMs!.toStringAsFixed(1)} ms budget'
        ' (${refreshHz!.toStringAsFixed(1)} Hz display)\n',
      );
      out.write(
        'worst UI ${worstUiMs.toStringAsFixed(1)} ms'
        ' · worst raster ${worstRasterMs.toStringAsFixed(1)} ms\n',
      );
    }
    if (firstFrameMs != null) {
      out.write(
        'first frame ${firstFrameMs!.round()} ms — main() entry → '
        'first rendered frame\n',
      );
    }
    if (vmAutoRecord != null) {
      out.write(
        'vm timeline auto-record: ${vmAutoRecord! ? 'recording' : 'unavailable'}\n',
      );
    }
    if (batteryPercent != null || batteryTempC != null) {
      final String percent = batteryPercent == null
          ? '?%'
          : '${batteryPercent!.round()}%';
      final String temp =
          batteryTempC == null ? '?' : batteryTempC!.toStringAsFixed(1);
      out.write(
        'battery $percent · $temp °C · thermal ${thermalStatus ?? '?'}\n',
      );
    }
    if (cpuTop.isNotEmpty) {
      out.write('top CPU (vm samples): ${cpuTop.join(', ')}\n');
    }
    if (counts.isEmpty) {
      out.write('no widget rebuilds counted\n');
    } else {
      out.write(
        'rebuilds — build() calls per widget class in this run '
        '(DevTools: Track widget rebuilds):\n',
      );
      final List<MapEntry<String, int>> sorted = counts.entries.toList()
        ..sort(
          (MapEntry<String, int> a, MapEntry<String, int> b) =>
              b.value.compareTo(a.value),
        );
      for (final MapEntry<String, int> e in sorted) {
        out.write('${e.key}: ${e.value}\n');
      }
    }
    if (engaged.isNotEmpty) {
      out.write(
        'engaged — widget classes that rebuilt in this window (DevTools: '
        'Track widget rebuilds); cost = avg UI ms of the frames they '
        'rebuilt in:\n',
      );
      for (final EngagedStat e in engaged) {
        final String cost = e.avgUiMs == null
            ? ''
            : ' · avg UI ${e.avgUiMs!.toStringAsFixed(1)} ms';
        out.write(
          '${e.type}: ${e.builds} builds · ${e.frames} frames$cost\n',
        );
      }
    }
    if (perFrame.isNotEmpty) {
      out.write(
        'per-frame — ms from window start · UI · raster · total'
        ' (jank over ${budgetMs?.toStringAsFixed(1) ?? '?'} ms):\n',
      );
      for (final FrameSample s in perFrame) {
        out.write(
          '${(s.captureMs - startCaptureMs).toStringAsFixed(1)}'
          ' · ${s.uiMs.toStringAsFixed(1)}'
          ' · ${s.rasterMs.toStringAsFixed(1)}'
          ' · ${s.totalMs.toStringAsFixed(1)}\n',
        );
      }
    }
    return out.toString();
  }
}

String _stamp(DateTime t) {
  String two(int v) => v.toString().padLeft(2, '0');
  return '${t.year}-${two(t.month)}-${two(t.day)} '
      '${two(t.hour)}:${two(t.minute)}:${two(t.second)}';
}

/// Owns the counter's lifetime with the app's: a fresh app starts with no
/// stale panel, the frame numbers are collected while the app draws, and
/// when the tree unmounts (a test tearing down) any pending run window is
/// cancelled — `flutter_test` fails a run that ends with a Timer still
/// pending.
class _RebuildScope extends StatefulWidget {
  const _RebuildScope({required this.child});

  final Widget child;

  @override
  State<_RebuildScope> createState() => _RebuildScopeState();
}

class _RebuildScopeState extends State<_RebuildScope> {
  @override
  void initState() {
    super.initState();
    RebuildCounter.panelVisible.value = false;
    if (RebuildCounter.enabled) {
      // The capture clock for tests and paths that never armed it in
      // main(); on device `armLaunchClock()` got there first.
      RebuildCounter._captureWatch ??= (Stopwatch()..start());
      // The frame callback attaches only while the master switch is ON —
      // stored OFF at start-up means it never attaches at all.
      RebuildCounter._registerTimings();
    }
  }

  @override
  void dispose() {
    RebuildCounter._unregisterTimings();
    RebuildCounter.reset();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
