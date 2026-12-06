import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'device_probe.dart';
import 'rebuild_counter.dart';
import '../settings/app_settings.dart';

/// The measurement history as a plain-text panel over the app's top-left
/// (Fix Prompt 9, A6): one section per run, headed by its label and time;
/// Copy hands the whole history over as plain text; Save writes it to a
/// report file the user can reach and send — no coding needed to get the
/// report off the phone.
///
/// measurement-fix 2: above the history sits the LIVE section — the
/// realtime measurement (DevTools frame-chart averages and jank rate over
/// the refresh budget, plus the engaged widget classes and their average
/// cost), refreshed once a second while the panel is open.
///
/// Debug/profile only: when [RebuildCounter.enabled] is false (release)
/// [child] comes back unchanged, so the panel is not in the tree at all
/// (A2). The panel covers its own rectangle at the top of the screen: the
/// three buttons act on it, the run list under them scrolls it, and ×
/// takes it away again. Widget tests never see it — a run's finish only
/// raises it off `FLUTTER_TEST` — so tests keep tapping the app behind.
class RebuildHistoryPanel extends StatelessWidget {
  const RebuildHistoryPanel({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!RebuildCounter.enabled) {
      return child;
    }
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        Positioned.fill(child: child),
        const _HistoryPanel(),
      ],
    );
  }
}

class _HistoryPanel extends StatefulWidget {
  const _HistoryPanel();

  @override
  State<_HistoryPanel> createState() => _HistoryPanelState();
}

class _HistoryPanelState extends State<_HistoryPanel> {
  /// The Copy/Save status line, shown until the next entry lands.
  String? _status;
  int _statusHistoryLength = 0;

  Future<void> _copy() async {
    final int count = RebuildCounter.history.length;
    await Clipboard.setData(
      ClipboardData(text: RebuildCounter.historyText()),
    );
    if (mounted) {
      setState(() {
        _status = 'copied $count runs';
        _statusHistoryLength = count;
      });
    }
  }

  Future<void> _save() async {
    final int count = RebuildCounter.history.length;
    final String? path = await DeviceProbe.saveReport(
      RebuildCounter.historyText(),
    );
    if (mounted) {
      setState(() {
        _status = path == null ? 'save failed' : 'saved: $path';
        _statusHistoryLength = count;
      });
    }
  }

  void _dismiss() {
    RebuildCounter.dismissReport();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: RebuildCounter.panelVisible,
      builder: (BuildContext context, bool visible, Widget? _) {
        if (!visible) {
          return const SizedBox.shrink();
        }
        // Subscribe to `RebuildCounter.revision` while open so newly appended
        // runs and async battery/CPU fills refresh the panel immediately.
        return ValueListenableBuilder<int>(
          valueListenable: RebuildCounter.revision,
          builder: (BuildContext context, int _, Widget? _) {
            final String? activeStatus =
                RebuildCounter.history.length == _statusHistoryLength
                ? _status
                : null;
            // Clear of the status bar; over the page's content, which a
            // profiling screenshot does not need to read through.
            // The panel's own history list scrolls inside this layer: those
            // notifications stop here — scrolling the report is not the app
            // scrolling, and it must never open a flow run.
            return NotificationListener<ScrollNotification>(
              onNotification: (ScrollNotification _) => true,
              child: Align(
                alignment: Alignment.topLeft,
                child: Padding(
                  padding: const EdgeInsets.only(top: 56, left: 8, right: 8),
                  child: _PanelBody(
                    status: activeStatus,
                    onCopy: _copy,
                    onSave: _save,
                    onDismiss: _dismiss,
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _PanelBody extends StatelessWidget {
  const _PanelBody({
    required this.status,
    required this.onCopy,
    required this.onSave,
    required this.onDismiss,
  });

  final String? status;
  final VoidCallback onCopy;
  final VoidCallback onSave;
  final VoidCallback onDismiss;

  static const TextStyle _text = TextStyle(
    color: Color(0xFFEDEDED),
    fontSize: 9,
    height: 1.35,
    fontFamily: 'monospace',
    decoration: TextDecoration.none,
  );

  @override
  Widget build(BuildContext context) {
    final double maxHeight = MediaQuery.sizeOf(context).height * 0.55;
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: 340, maxHeight: maxHeight),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xDD0B0B0C),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Text(
                    'history (${RebuildCounter.history.length} runs)',
                    style: _text.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  _PanelButton(label: 'Copy', onTap: onCopy),
                  _PanelButton(label: 'Save', onTap: onSave),
                  _PanelButton(label: '\u00d7', onTap: onDismiss),
                ],
              ),
              if (status != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(status!, style: _text),
                ),
              const _MeasurementToggle(),
              const _LiveSection(),
              Flexible(
                child: SingleChildScrollView(
                  child: Text(
                    RebuildCounter.historyText(),
                    style: _text,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The master switch, in the panel (measurement-fix 3): the numbers live
/// here, so the switch that stops or resumes recording them lives beside
/// them. It follows `AppSettings.measurements` when an `AppScope` is
/// above (the app — the persisted setting flips with it) and drives
/// `RebuildCounter` directly when the panel is pumped bare (tests).
class _MeasurementToggle extends StatefulWidget {
  const _MeasurementToggle();

  @override
  State<_MeasurementToggle> createState() => _MeasurementToggleState();
}

class _MeasurementToggleState extends State<_MeasurementToggle> {
  /// The scope without subscribing — subscriptions belong to build.
  AppScope? _scope() {
    final Element? element =
        context.getElementForInheritedWidgetOfExactType<AppScope>();
    return element?.widget as AppScope?;
  }

  void _flip() {
    final bool next = !RebuildCounter.measurementOn;
    final AppSettings? settings = _scope()?.notifier;
    if (settings != null) {
      // AppSettings._set hands the value straight to RebuildCounter —
      // one path, no drift — and persists it for the next launch.
      settings.measurements = next;
    } else {
      RebuildCounter.setMeasurementOn(next);
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final bool on =
        _scope()?.notifier?.measurements ?? RebuildCounter.measurementOn;
    return Semantics(
      button: true,
      label: on ? 'Stop measurements' : 'Resume measurements',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _flip,
        child: Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(
            on
                ? 'measurements: ON — tap to stop recording'
                : 'measurements: OFF — tap to resume recording',
            style: const TextStyle(
              color: Color(0xFF8ECBFF),
              fontSize: 9,
              height: 1.35,
              fontFamily: 'monospace',
              decoration: TextDecoration.none,
            ),
          ),
        ),
      ),
    );
  }
}

/// The live measurement (measurement-fix 2): every second while the panel
/// is open it re-reads `RebuildCounter.realtimeText()` — the averages and
/// jank rate DevTools' frame chart shows, over the window it covers.
/// In widget tests there is no clock to tick on (a pending Timer fails
/// the test), so the text is rendered once — the same honest snapshot.
class _LiveSection extends StatefulWidget {
  const _LiveSection();

  @override
  State<_LiveSection> createState() => _LiveSectionState();
}

class _LiveSectionState extends State<_LiveSection> {
  String _text = RebuildCounter.realtimeText();
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    if (!Platform.environment.containsKey('FLUTTER_TEST')) {
      _tick = Timer.periodic(const Duration(seconds: 1), (Timer _) {
        if (mounted) {
          setState(() => _text = RebuildCounter.realtimeText());
        }
      });
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Text(
        _text,
        style: const TextStyle(
          color: Color(0xFFEDEDED),
          fontSize: 9,
          height: 1.35,
          fontFamily: 'monospace',
          decoration: TextDecoration.none,
        ),
      ),
    );
  }
}

/// One panel button. The only hit-testable parts of the panel — the text
/// around them passes taps through to the app.
class _PanelButton extends StatelessWidget {
  const _PanelButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final String semanticsLabel = switch (label) {
      'Copy' => 'Copy the measurement history',
      'Save' => 'Save the measurement history to a file',
      _ => 'Hide the measurement history',
    };
    return Semantics(
      button: true,
      label: semanticsLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Text(
            label,
            style: const TextStyle(
              color: Color(0xFF8ECBFF),
              fontSize: 10,
              fontWeight: FontWeight.w700,
              fontFamily: 'monospace',
              decoration: TextDecoration.none,
            ),
          ),
        ),
      ),
    );
  }
}
