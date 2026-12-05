import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'device_probe.dart';
import 'rebuild_counter.dart';

/// The measurement history as a plain-text panel over the app's top-left
/// (Fix Prompt 9, A6): one section per run, headed by its label and time;
/// Copy hands the whole history over as plain text; Save writes it to a
/// report file the user can reach and send — no coding needed to get the
/// report off the phone.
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

  Future<void> _copy() async {
    await Clipboard.setData(
      ClipboardData(text: RebuildCounter.historyText()),
    );
    if (mounted) {
      setState(
        () => _status = 'copied ${RebuildCounter.history.length} runs',
      );
    }
  }

  Future<void> _save() async {
    final String? path = await DeviceProbe.saveReport(
      RebuildCounter.historyText(),
    );
    if (mounted) {
      setState(() => _status = path == null ? 'save failed' : 'saved: $path');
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
                status: _status,
                onCopy: _copy,
                onSave: _save,
                onDismiss: _dismiss,
              ),
            ),
          ),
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
