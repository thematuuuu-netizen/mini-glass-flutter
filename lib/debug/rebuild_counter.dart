import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Counts `build()` calls per widget type, for the Round 7 profiling handoff
/// (Fix Prompt 8, Phase 1).
///
/// Debug and profile only: [enabled] is `false` in release, `record` and the
/// scenario hooks are no-ops there, and [wrap] returns its child unchanged,
/// so a release build carries neither the counts nor the overlay. It never
/// changes a widget's behaviour — it only observes builds that happen
/// anyway.
///
/// Two scenario shapes:
/// - [pulse] — a discrete event (a tab tap): counts start fresh, the report
///   lands `quiet` after the event;
/// - [flow] — a continuous interaction (a slider drag): counts accumulate
///   while it goes on, the report lands `quiet` after it stops.
///
/// Each report prints to the console (`flutter run`'s terminal, and logcat)
/// and is held in [report] for the on-screen panel [wrap] adds — the
/// fallback for reading rebuild counts without DevTools.
class RebuildCounter {
  RebuildCounter._();

  /// Never in release (and the release tree-shaken path changes nothing).
  static bool get enabled => !kReleaseMode;

  static final Map<Type, int> _counts = <Type, int>{};
  static String _scenario = '';
  static Timer? _timer;

  /// The last report, for the overlay; null until the first scenario ends.
  static final ValueNotifier<String?> report = ValueNotifier<String?>(null);

  /// One `build()` of [type] (the widget class, not its State).
  static void record(Type type) {
    if (!enabled) {
      return;
    }
    _counts.update(type, (int n) => n + 1, ifAbsent: () => 1);
  }

  /// A discrete event: fresh counts now, report after [quiet] of quiet.
  static void pulse(
    String name, {
    Duration quiet = const Duration(milliseconds: 600),
  }) {
    if (!enabled) {
      return;
    }
    _counts.clear();
    _scenario = name;
    _restart(quiet);
  }

  /// A continuous interaction: counts accumulate while it goes on (each call
  /// while the window is live only extends it), report after [quiet] of
  /// quiet.
  static void flow(
    String name, {
    Duration quiet = const Duration(seconds: 3),
  }) {
    if (!enabled) {
      return;
    }
    if (_scenario != name || _timer == null || !_timer!.isActive) {
      _counts.clear();
      _scenario = name;
    }
    _restart(quiet);
  }

  static void _restart(Duration quiet) {
    _timer?.cancel();
    _timer = Timer(quiet, _finish);
  }

  static void _finish() {
    final List<MapEntry<Type, int>> top = _counts.entries.toList()
      ..sort(
        (MapEntry<Type, int> a, MapEntry<Type, int> b) =>
            b.value.compareTo(a.value),
      );
    final int n = top.length < 10 ? top.length : 10;
    final StringBuffer line = StringBuffer(
      '[rebuilds] ${_scenario.isEmpty ? 'unattributed' : _scenario}: '
      'top $n of ${_counts.length} types',
    );
    for (var i = 0; i < n; i++) {
      line.write('\n  ${i + 1}. ${top[i].key}: ${top[i].value}');
    }
    debugPrint(line.toString());
    report.value = line.toString();
    _counts.clear();
    _scenario = '';
  }

  /// Drops any pending window and counts (tests use this to isolate a
  /// scenario).
  static void reset() {
    _timer?.cancel();
    _timer = null;
    _counts.clear();
    _scenario = '';
  }

  /// A copy of the counts so far (tests read the measurement directly,
  /// without waiting for the report window).
  static Map<Type, int> snapshot() => Map<Type, int>.of(_counts);

  /// Hides the overlay panel (a tap on it).
  static void dismissReport() => report.value = null;

  /// Puts [child] under the report panel in debug/profile; in release it is
  /// [child] itself, unchanged.
  static Widget wrap(Widget child) {
    if (!enabled) {
      return child;
    }
    return _RebuildScope(child: child);
  }
}

/// Owns the counter's lifetime with the app's: a fresh app starts with no
/// stale report, and when the tree unmounts (a test tearing down) any
/// pending report window is cancelled — `flutter_test` fails a run that
/// ends with a Timer still pending.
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
    RebuildCounter.report.value = null;
  }

  @override
  void dispose() {
    RebuildCounter.reset();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        Positioned.fill(child: widget.child),
        const RebuildReport(),
      ],
    );
  }
}

/// The last rebuild report as a small panel over the top-left of the app —
/// debug/profile only, tap to dismiss. Passes touches through everywhere
/// but itself.
class RebuildReport extends StatelessWidget {
  const RebuildReport({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String?>(
      valueListenable: RebuildCounter.report,
      builder: (BuildContext context, String? text, Widget? _) {
        if (text == null) {
          return const SizedBox.shrink();
        }
        return Align(
          alignment: Alignment.topLeft,
          child: Padding(
            // Clear of the status bar; over the page's large title, which a
            // profiling screenshot does not need.
            padding: const EdgeInsets.only(top: 56, left: 8, right: 8),
            child: GestureDetector(
              onTap: RebuildCounter.dismissReport,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xDD0B0B0C),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    child: Text(
                      text,
                      style: const TextStyle(
                        color: Color(0xFFEDEDED),
                        fontSize: 9,
                        height: 1.35,
                        fontFamily: 'monospace',
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
