// Round 8 / Fix Prompt 9, Phase A: the append-only measurement history
// behind the in-app panel (A5, A6, A10, A11). Work only — these tests
// count entries and prove the plumbing; the phone's numbers come from the
// user's test of the build, never from here (RULE 4).
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum/liquidum.dart';

import 'package:mini_glass/debug/history_panel.dart';
import 'package:mini_glass/debug/rebuild_counter.dart';
import 'package:mini_glass/main.dart';
import 'package:mini_glass/sections/buttons_section.dart';
import 'package:mini_glass/sections/controls_section.dart';
import 'package:mini_glass/sections/glass_section.dart';
import 'package:mini_glass/widgets/tab_scope.dart';

import 'roboto.dart';

class _WidgetA {}

class _WidgetB {}

/// Seeds one finished run of [label] with [types] counted once each.
Future<void> runOnce(
  WidgetTester tester,
  String label,
  List<Type> types,
) async {
  RebuildCounter.pulse(label);
  for (final Type type in types) {
    RebuildCounter.record(type);
  }
  await tester.pump(const Duration(milliseconds: 700));
  // The battery reading and the append are microtasks of the finish.
  await tester.pump();
}

const MethodChannel deviceChannel = MethodChannel('mini_glass/device');

void main() {
  setUpAll(loadRoboto);

  setUp(() {
    RebuildCounter.reset();
    RebuildCounter.clearHistory();
    RebuildCounter.panelVisible.value = false;
  });

  tearDown(() {
    RebuildCounter.reset();
    RebuildCounter.clearHistory();
  });

  testWidgets('runs append; counts restart per run; nothing is overwritten',
      (WidgetTester tester) async {
    await runOnce(tester, 'tap segment', <Type>[_WidgetA, _WidgetA, _WidgetB]);
    expect(RebuildCounter.history, hasLength(1));
    final RebuildRun first = RebuildCounter.history.single;
    expect(first.label, 'tap segment');
    expect(first.counts, <String, int>{'_WidgetA': 2, '_WidgetB': 1});

    // The same scenario again: fresh counts, its own entry.
    await runOnce(tester, 'tap segment', <Type>[_WidgetA]);
    expect(RebuildCounter.history, hasLength(2));
    expect(
      RebuildCounter.history.first.counts,
      first.counts,
      reason: 'the first entry was rewritten by the second run',
    );
    expect(RebuildCounter.history[1].counts, <String, int>{'_WidgetA': 1});
    expect(
      RebuildCounter.snapshot(),
      isEmpty,
      reason: 'counts must restart from zero at the start of every run',
    );
    expect(RebuildCounter.historyText(), contains('tap segment'));
    expect(RebuildCounter.historyText(), contains('2 runs'));
  });

  testWidgets('a run interrupted by another keeps its own entry (interleaved)',
      (WidgetTester tester) async {
    RebuildCounter.flow('scroll');
    RebuildCounter.record(_WidgetA);
    await tester.pump(const Duration(milliseconds: 100));

    // The user starts tapping before the scroll window closes: the scroll
    // run is finished with what it had — never dropped, never merged.
    RebuildCounter.pulse('tap glass button');
    RebuildCounter.record(_WidgetB);
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump();

    expect(RebuildCounter.history, hasLength(2));
    expect(RebuildCounter.history[0].label, 'scroll');
    expect(RebuildCounter.history[0].counts, <String, int>{'_WidgetA': 1});
    expect(RebuildCounter.history[1].label, 'tap glass button');
    expect(RebuildCounter.history[1].counts, <String, int>{'_WidgetB': 1});
  });

  test('the release path returns the child unchanged', () {
    const Widget child = SizedBox(width: 3, height: 4);
    expect(
      identical(RebuildCounter.wrap(child, isRelease: true), child),
      isTrue,
      reason: 'release must carry no counter, no panel, no history',
    );
    // The panel's own release guard is the same flag, checked first.
    expect(RebuildCounter.enabled, isTrue); // debug/profile: instrumented
  });

  testWidgets('every entry carries the platform reading (A7)',
      (WidgetTester tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      deviceChannel,
      (MethodCall call) async {
        if (call.method == 'read') {
          return <String, Object?>{
            'percent': 87,
            'tempC': 31.5,
            'thermal': 'none',
          };
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(deviceChannel, null),
    );

    await runOnce(tester, 'tab switch', <Type>[_WidgetA]);
    final RebuildRun run = RebuildCounter.history.single;
    expect(run.batteryPercent, 87);
    expect(run.batteryTempC, 31.5);
    expect(run.thermalStatus, 'none');
  });

  testWidgets('the panel copies the whole history as plain text (A6)',
      (WidgetTester tester) async {
    await runOnce(tester, 'tap segment', <Type>[_WidgetA, _WidgetB]);
    await runOnce(tester, 'scroll', <Type>[_WidgetA]);

    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (MethodCall call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map<Object?, Object?>)['text']
              as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );

    // The panel is a report the user opens; show it.
    RebuildCounter.panelVisible.value = true;
    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(size: Size(800, 600)),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: RebuildHistoryPanel(
            child: SizedBox(width: 800, height: 600),
          ),
        ),
      ),
    );

    expect(find.text('history (2 runs)'), findsOneWidget);
    await tester.tap(find.text('Copy'));
    await tester.pump();
    expect(copied, isNotNull);
    expect(copied, contains('Mini Glass measurement history (2 runs)'));
    expect(copied, contains('tap segment'));
    expect(copied, contains('scroll'));
    expect(copied, contains('_WidgetA: 1'));
    expect(copied, contains('_WidgetB: 1'));

    await tester.tap(find.text('\u00d7'));
    await tester.pump();
    expect(RebuildCounter.panelVisible.value, isFalse);
  });

  testWidgets('the panel saves the history to a report file (A6)',
      (WidgetTester tester) async {
    await runOnce(tester, 'tap glass button', <Type>[_WidgetA]);

    String? savedText;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      deviceChannel,
      (MethodCall call) async {
        if (call.method == 'saveReport') {
          savedText = (call.arguments as Map<Object?, Object?>)['text']
              as String?;
          return 'Downloads/mini-glass-report-test.txt';
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(deviceChannel, null),
    );

    // The panel is a report the user opens; show it.
    RebuildCounter.panelVisible.value = true;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(800, 600)),
        child: const Directionality(
          textDirection: TextDirection.ltr,
          child: RebuildHistoryPanel(child: SizedBox(width: 800, height: 600)),
        ),
      ),
    );
    await tester.tap(find.text('Save'));
    await tester.pump();

    expect(savedText, isNotNull);
    expect(savedText, contains('tap glass button'));
    expect(savedText, contains('_WidgetA: 1'));
    expect(
      find.textContaining('saved: Downloads/mini-glass-report-test.txt'),
      findsOneWidget,
    );
  });

  testWidgets('the panel carries the live measurement section (M2)',
      (WidgetTester tester) async {
    RebuildCounter.panelVisible.value = true;
    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(size: Size(800, 600)),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: RebuildHistoryPanel(
            child: SizedBox(width: 800, height: 600),
          ),
        ),
      ),
    );

    // The realtime measurement sits above the history and says what it
    // is — with no engine frames in a widget test it says exactly that,
    // and it never invents a number.
    expect(find.textContaining('live —'), findsOneWidget);
    expect(find.textContaining('no frame captured yet'), findsOneWidget);
    // The exact header — the body's first line contains the same words.
    expect(find.text('history (0 runs)'), findsOneWidget);

    RebuildCounter.panelVisible.value = false;
    await tester.pump();
    expect(find.textContaining('live —'), findsNothing);
  });

  testWidgets('the panel toggle flips the master switch (M3)',
      (WidgetTester tester) async {
    RebuildCounter.panelVisible.value = true;
    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(size: Size(800, 600)),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: RebuildHistoryPanel(
            child: SizedBox(width: 800, height: 600),
          ),
        ),
      ),
    );

    expect(
      find.text('measurements: ON — tap to stop recording'),
      findsOneWidget,
    );
    expect(RebuildCounter.measurementOn, isTrue);

    await tester.tap(find.text('measurements: ON — tap to stop recording'));
    await tester.pump();
    expect(RebuildCounter.measurementOn, isFalse);
    expect(
      find.text('measurements: OFF — tap to resume recording'),
      findsOneWidget,
    );

    await tester.tap(find.text('measurements: OFF — tap to resume recording'));
    await tester.pump();
    expect(RebuildCounter.measurementOn, isTrue);
  });

  testWidgets('the cold-launch run starts itself and lands with its numbers',
      (WidgetTester tester) async {
    // main() starts this; in tests the VM recorder stays home
    // (FLUTTER_TEST), so the entry honestly says recording was unavailable.
    RebuildCounter.startLaunch();
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(800, 600)),
        child: const Directionality(
          textDirection: TextDirection.ltr,
          child: SizedBox(
            width: 800,
            height: 600,
            child: _LaunchScopeHost(),
          ),
        ),
      ),
    );
    RebuildCounter.record(_WidgetA);
    await tester.pump(); // the first frame is drawn and tracked
    await tester.pump(const Duration(seconds: 5)); // the launch window ends
    await tester.pump();

    expect(RebuildCounter.history, hasLength(1));
    final RebuildRun launch = RebuildCounter.history.single;
    expect(launch.label, 'cold launch');
    expect(launch.firstFrameMs, isNotNull);
    // measurement-fix: the undefined "rest" is replaced by the stated
    // entry window — main() entry → settled, and it really elapsed.
    expect(launch.windowMs, isNotNull);
    expect(launch.windowMs!, greaterThan(0));
    expect(launch.vmAutoRecord, isFalse);
    expect(launch.counts, contains('_WidgetA'));
    expect(
      RebuildCounter.historyText(),
      contains('vm timeline auto-record: unavailable'),
    );
  });

  test('CPU samples aggregate to the panel\u2019s top lines (A4)', () {
    final Map<String, Object?> payload = <String, Object?>{
      'functions': <Object?>[
        <String, Object?>{'id': 1, 'name': 'build', 'ownerName': 'Shell'},
        <String, Object?>{'id': 2, 'name': 'paint', 'ownerName': 'Glass'},
        <String, Object?>{'id': 3, 'name': 'main', 'ownerName': ''},
      ],
      'samples': <Object?>[
        <String, Object?>{'stack': <int>[1, 3]},
        <String, Object?>{'stack': <int>[1, 3]},
        <String, Object?>{'stack': <int>[2]},
        <String, Object?>{'stack': <int>[1]},
      ],
    };
    final List<String> top = VmRecorder.topMethodsFrom(payload);
    expect(top.first, 'Shell.build (3 samples)');
    expect(top, contains('main (2 samples)'));
    expect(top, contains('Glass.paint (1 sample)'));
    expect(VmRecorder.topMethodsFrom(null), isEmpty);
    expect(VmRecorder.topMethodsFrom(<String, Object?>{}), isEmpty);
  });

  testWidgets('scrolling the app writes its own scroll entry (A11)',
      (WidgetTester tester) async {
    tester.view
      ..devicePixelRatio = 2.75
      ..physicalSize = const Size(1220, 2712);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MiniGlassApp());
    await tester.pump();

    // Logical screen is 444 x 986 (1220x2712 at 2.75): start inside it.
    final TestGesture finger = await tester.startGesture(
      const Offset(200, 500),
    );
    for (var i = 0; i < 30; i++) {
      await finger.moveBy(const Offset(0, -12));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await finger.up();
    await tester.pump(const Duration(seconds: 4)); // the scroll window ends
    await tester.pump();

    expect(
      RebuildCounter.history.map((RebuildRun r) => r.label),
      contains('scroll'),
      reason: 'A scroll must open a flow run on the page\u2019s movement',
    );
  });

  testWidgets('a segment tap writes its own entry (A11)',
      (WidgetTester tester) async {
    tester.view
      ..devicePixelRatio = 2.75
      ..physicalSize = const Size(1220, 2712);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MiniGlassApp());
    await tester.pump();
    final GlassTabController tabs = TabScope.of(
      tester.element(find.byType(GlassSection)),
    );
    tabs.index = 2; // Controls
    await tester.pump();
    await tester.pump(const Duration(seconds: 1)); // the tab-switch run ends

    final Finder controls = find.byType(ControlsSection);
    final Finder segment = find.descendant(
      of: controls,
      matching: find.byType(GlassSegmentedControl<String>),
    );
    expect(segment, findsWidgets, reason: 'Controls has its segment control');
    final Finder project = find.descendant(
      of: segment.first,
      matching: find.text('PROJECT'),
    );
    expect(project, findsOneWidget);
    await tester.tap(project);
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump();

    expect(
      RebuildCounter.history.map((RebuildRun r) => r.label),
      contains('tap segment'),
    );
    expect(
      RebuildCounter.history.map((RebuildRun r) => r.label),
      contains('tab switch'),
      reason: 'the tab tap before it must be its own entry too',
    );
  });

  testWidgets('a glass-button tap writes its own entry (A11)',
      (WidgetTester tester) async {
    tester.view
      ..devicePixelRatio = 2.75
      ..physicalSize = const Size(1220, 2712);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MiniGlassApp());
    await tester.pump();
    final GlassTabController tabs = TabScope.of(
      tester.element(find.byType(GlassSection)),
    );
    tabs.index = 1; // Buttons
    await tester.pump();
    await tester.pump(const Duration(seconds: 1)); // the tab-switch run ends

    final Finder button = find.descendant(
      of: find.byType(ButtonsSection),
      matching: find.byType(GlassButton),
    );
    expect(button, findsWidgets, reason: 'Buttons page has glass buttons');
    await tester.tap(button.first);
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump();

    expect(
      RebuildCounter.history.map((RebuildRun r) => r.label),
      contains('tap glass button'),
    );
  });
}

/// Hosts the counter's lifecycle scope the way the app's builder does.
class _LaunchScopeHost extends StatelessWidget {
  const _LaunchScopeHost();

  @override
  Widget build(BuildContext context) =>
      RebuildCounter.wrap(const ColoredBox(color: Color(0xFF101010)));
}
