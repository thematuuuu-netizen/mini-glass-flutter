import 'dart:async';
import 'dart:io' show Platform;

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
/// Debug and profile only: [enabled] is `false` in release, `record`, the
/// scenario hooks and the panel are no-ops there, and [wrap] returns its
/// child unchanged, so a release build carries neither the counts nor the
/// history nor the overlay. It never changes a widget's behaviour — it
/// only observes builds that happen anyway.
///
/// Scenario shapes (unchanged from Round 7):
/// - [pulse] — a discrete event (a tab tap): counts start fresh, the run
///   ends `quiet` after the event;
/// - [flow] — a continuous interaction (a slider drag, a scroll): counts
///   accumulate while it goes on, the run ends `quiet` after it stops.
///
/// The rules of the history (A5):
/// - every run is a separate labelled entry with its own timestamp;
/// - nothing is ever overwritten; entries are only appended;
/// - counts (and frame numbers) restart from zero at the start of each
///   run — a run interrupted by another one is finished first, with what
///   it had, so interleaved, uneven tests each keep their own entry.
///
/// Each run's console line still prints to `flutter run`'s terminal
/// (`[rebuilds] …`), and the panel in `history_panel.dart` shows the whole
/// history on screen, with Copy and Save.
class RebuildCounter {
  RebuildCounter._();

  /// Never in release (and the release tree-shaken path changes nothing).
  static bool get enabled => !kReleaseMode;

  static final Map<Type, int> _counts = <Type, int>{};
  static String _scenario = '';
  static Timer? _timer;

  /// Frame costs collected while a run is live (worst UI/raster ms, jank).
  static final List<FrameTiming> _frames = <FrameTiming>[];

  /// The battery/thermal reading taken when the live run started, resolved
  /// when the entry is written.
  static Future<DeviceReading?>? _pendingBattery;

  /// The append queue: entries are written in the order their runs ended,
  /// even when the platform reading resolves out of order.
  static Future<void> _appendChain = Future<void>.value();

  static final List<RebuildRun> _history = <RebuildRun>[];

  /// Bumped once per appended entry; the panel rebuilds on it.
  static final ValueNotifier<int> revision = ValueNotifier<int>(0);

  /// Whether the panel is on screen; set on every entry, cleared by
  /// [dismissReport] and when a fresh app tree mounts.
  static final ValueNotifier<bool> panelVisible = ValueNotifier<bool>(false);

  // ---- the cold launch (A4) --------------------------------------------

  static DateTime? _launchStart;
  static DateTime? _firstFrameAt;
  static DateTime? _restAt;
  static bool _trackingLaunch = false;

  /// Starts the cold-launch run the moment the app opens: the run's window,
  /// the battery reading, and the VM's own timeline recording (so the
  /// bubble's DevTools Performance has the launch in it). No tap to start;
  /// the entry lands ~5 s later, or sooner if the user interacts first.
  static void startLaunch({Duration quiet = const Duration(seconds: 5)}) {
    if (!enabled) {
      return;
    }
    _launchStart = DateTime.now();
    _firstFrameAt = null;
    _restAt = null;
    unawaited(VmRecorder.beginLaunch());
    pulse('cold launch', quiet: quiet);
  }

  /// One `build()` of [type] (the widget class, not its State).
  static void record(Type type) {
    if (!enabled) {
      return;
    }
    _counts.update(type, (int n) => n + 1, ifAbsent: () => 1);
  }

  /// A discrete event: finish whatever run is under way (its own entry),
  /// then fresh counts now, entry after [quiet] of quiet.
  static void pulse(
    String name, {
    Duration quiet = const Duration(milliseconds: 600),
  }) {
    if (!enabled) {
      return;
    }
    _beginRun(name, _testQuiet(quiet, max: _testPulseWindow));
  }

  /// A continuous interaction: counts accumulate while it goes on (each call
  /// while the window is live only extends it), entry after [quiet] of
  /// quiet. A different run under way is finished first, with what it had.
  static void flow(
    String name, {
    Duration quiet = const Duration(seconds: 3),
  }) {
    if (!enabled) {
      return;
    }
    final Duration window = _testQuiet(quiet, max: _testFlowWindow);
    if (_scenario == name && _timer != null && _timer!.isActive) {
      _restart(window);
      return;
    }
    _beginRun(name, window);
  }

  // Widget tests run on fake time, and flutter_test fails any test that
  // ends with a timer pending. Under `FLUTTER_TEST` the windows shrink —
  // but not to the same size: a pulse's counts are what a test snapshots
  // right after its pumps (rebuild_count), so its window must outlast
  // those pumps; a flow only has to be over before the test ends, so its
  // window fits inside one 50ms pump step.
  static const Duration _testPulseWindow = Duration(milliseconds: 500);
  static const Duration _testFlowWindow = Duration(milliseconds: 50);

  static Duration _testQuiet(Duration quiet, {required Duration max}) {
    if (!Platform.environment.containsKey('FLUTTER_TEST')) {
      return quiet;
    }
    return quiet > max ? max : quiet;
  }

  static void _beginRun(String name, Duration quiet) {
    if (_scenario.isNotEmpty) {
      // Interleaved runs: the run that was under way keeps everything it
      // had collected — it is appended, never overwritten (A5).
      _finish();
    }
    _counts.clear();
    _frames.clear();
    _scenario = name;
    _pendingBattery = DeviceProbe.read();
    _restart(quiet);
  }

  static void _restart(Duration quiet) {
    _timer?.cancel();
    _timer = Timer(quiet, _finish);
  }

  /// Ends the live run: the console line prints at once (as Round 7 did),
  /// then the entry — frame numbers, battery, and for the launch the top
  /// CPU methods — is appended to the history in order.
  static void _finish() {
    final String label = _scenario;
    if (label.isEmpty) {
      _timer?.cancel();
      _timer = null;
      return;
    }
    final Map<Type, int> counts = Map<Type, int>.of(_counts);
    final List<FrameTiming> frames = List<FrameTiming>.of(_frames);
    final Future<DeviceReading?> battery =
        _pendingBattery ?? Future<DeviceReading?>.value();
    final bool isLaunch = label == 'cold launch';
    final DateTime? firstFrame = _firstFrameAt;
    final DateTime? rest = _restAt;
    final DateTime? launchStart = _launchStart;
    _timer?.cancel();
    _timer = null;
    _scenario = '';
    _counts.clear();
    _frames.clear();
    _pendingBattery = null;
    _trackingLaunch = false;
    if (isLaunch) {
      _launchStart = null;
      _firstFrameAt = null;
      _restAt = null;
    }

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

    _appendChain = _appendChain.then(
      (_) => _append(
        label: label,
        counts: counts,
        frames: frames,
        battery: battery,
        isLaunch: isLaunch,
        firstFrame: firstFrame,
        rest: rest,
        launchStart: launchStart,
      ),
    );
  }

  static Future<void> _append({
    required String label,
    required Map<Type, int> counts,
    required List<FrameTiming> frames,
    required Future<DeviceReading?> battery,
    required bool isLaunch,
    required DateTime? firstFrame,
    required DateTime? rest,
    required DateTime? launchStart,
  }) async {
    double worstUiMs = 0;
    double worstRasterMs = 0;
    int jank = 0;
    for (final FrameTiming timing in frames) {
      final double ui = timing.buildDuration.inMicroseconds / 1000.0;
      final double raster = timing.rasterDuration.inMicroseconds / 1000.0;
      if (ui > worstUiMs) {
        worstUiMs = ui;
      }
      if (raster > worstRasterMs) {
        worstRasterMs = raster;
      }
      if (timing.totalSpan.inMicroseconds > 16700) {
        jank++;
      }
    }
    final DeviceReading? reading = await battery;
    final List<String> cpuTop =
        isLaunch ? await VmRecorder.launchCpuTop() : const <String>[];
    _history.add(
      RebuildRun(
        label: label,
        finishedAt: DateTime.now(),
        counts: <String, int>{
          for (final MapEntry<Type, int> e in counts.entries)
            e.key.toString(): e.value,
        },
        frameCount: frames.length,
        worstUiMs: worstUiMs,
        worstRasterMs: worstRasterMs,
        jankCount: jank,
        firstFrameMs: (firstFrame != null && launchStart != null)
            ? firstFrame.difference(launchStart).inMicroseconds / 1000.0
            : null,
        restMs: (rest != null && launchStart != null)
            ? rest.difference(launchStart).inMicroseconds / 1000.0
            : null,
        batteryPercent: reading?.batteryPercent,
        batteryTempC: reading?.batteryTempC,
        thermalStatus: reading?.thermalStatus,
        cpuTop: cpuTop,
        vmAutoRecord: isLaunch ? VmRecorder.recording : null,
      ),
    );
    revision.value++;
    // The panel is a phone QA surface; in widget tests it would cover the
    // very content later tests tap and drag. Tests that exercise the panel
    // pump it directly; this only raises it on a real run's finish.
    if (!Platform.environment.containsKey('FLUTTER_TEST')) {
      panelVisible.value = true;
    }
  }

  /// Drops any pending window and counts, WITHOUT writing an entry (tests
  /// use this to isolate a scenario). The history itself is untouched —
  /// use [clearHistory] for that.
  static void reset() {
    _timer?.cancel();
    _timer = null;
    _counts.clear();
    _frames.clear();
    _scenario = '';
    _pendingBattery = null;
    _trackingLaunch = false;
    _launchStart = null;
    _firstFrameAt = null;
    _restAt = null;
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

  // ---- frame costs (called by _RebuildScope) ---------------------------

  static void _onFrameTimings(List<FrameTiming> timings) {
    if (_scenario.isEmpty) {
      return;
    }
    _frames.addAll(timings);
  }

  /// The launch's first frame and the moment the screen comes to rest,
  /// read from the frames the app draws anyway (same follow-the-frames
  /// pattern as app.dart's precache-at-rest; no timer of its own).
  static void trackLaunchFrames() {
    if (_scenario != 'cold launch' || _launchStart == null) {
      return;
    }
    _trackingLaunch = true;
    SchedulerBinding.instance.addPostFrameCallback(_launchFrame);
  }

  static void _launchFrame(Duration _) {
    if (!_trackingLaunch || _scenario != 'cold launch') {
      _trackingLaunch = false;
      return;
    }
    final DateTime now = DateTime.now();
    _firstFrameAt ??= now;
    if (SchedulerBinding.instance.hasScheduledFrame) {
      SchedulerBinding.instance.addPostFrameCallback(_launchFrame);
    } else {
      _restAt = now;
      _trackingLaunch = false;
    }
  }
}

/// One appended measurement run — immutable once written (A5: nothing is
/// ever overwritten). Plain data; [toText] is the panel's section.
class RebuildRun {
  RebuildRun({
    required this.label,
    required this.finishedAt,
    required this.counts,
    required this.frameCount,
    required this.worstUiMs,
    required this.worstRasterMs,
    required this.jankCount,
    this.firstFrameMs,
    this.restMs,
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
  /// start), keyed by the widget class name.
  final Map<String, int> counts;

  final int frameCount;
  final double worstUiMs;
  final double worstRasterMs;
  final int jankCount;

  /// Launch only: time to the first frame, and to the screen being still.
  final double? firstFrameMs;
  final double? restMs;

  final double? batteryPercent;
  final double? batteryTempC;
  final String? thermalStatus;

  /// Launch only: the VM profiler's top methods over the launch window.
  final List<String> cpuTop;

  /// Launch only: whether the VM timeline was actually auto-recording —
  /// the panel reports the fact instead of assuming it.
  final bool? vmAutoRecord;

  String toText() {
    final StringBuffer out = StringBuffer('== $label — ${_stamp(finishedAt)} ==\n');
    out.write(
      'frames $frameCount · worst UI ${worstUiMs.toStringAsFixed(1)} ms'
      ' · worst raster ${worstRasterMs.toStringAsFixed(1)} ms'
      ' · jank $jankCount',
    );
    if (firstFrameMs != null) {
      out.write(' · first frame ${firstFrameMs!.round()} ms');
    }
    if (restMs != null) {
      out.write(' · rest ${(restMs! / 1000).toStringAsFixed(1)} s');
    }
    out.write('\n');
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
      return out.toString();
    }
    final List<MapEntry<String, int>> sorted = counts.entries.toList()
      ..sort(
        (MapEntry<String, int> a, MapEntry<String, int> b) =>
            b.value.compareTo(a.value),
      );
    for (final MapEntry<String, int> e in sorted) {
      out.write('${e.key}: ${e.value}\n');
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
      SchedulerBinding.instance
          .addTimingsCallback(RebuildCounter._onFrameTimings);
      RebuildCounter.trackLaunchFrames();
    }
  }

  @override
  void dispose() {
    if (RebuildCounter.enabled) {
      SchedulerBinding.instance
          .removeTimingsCallback(RebuildCounter._onFrameTimings);
    }
    RebuildCounter.reset();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
