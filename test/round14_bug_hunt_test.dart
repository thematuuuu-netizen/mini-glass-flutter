// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum/liquidum.dart';
import 'package:mini_glass/app.dart';
import 'package:mini_glass/debug/history_panel.dart';
import 'package:mini_glass/debug/rebuild_counter.dart';
import 'package:mini_glass/sections/buttons_section.dart';
import 'package:mini_glass/sections/glass_section.dart';
import 'package:mini_glass/sections/tab_bar_section.dart';
import 'package:mini_glass/settings/app_settings.dart';
import 'package:mini_glass/widgets/section_page.dart';
import 'package:mini_glass/widgets/tab_scope.dart';

import 'roboto.dart';

Finder _glassButton(String label) => find.byWidgetPredicate(
  (Widget w) => w is GlassButton && w.label == label,
);

Finder _alertField(String placeholder) => find.byWidgetPredicate(
  (Widget w) => w is CupertinoTextField && w.placeholder == placeholder,
);

Future<void> _scrollSectionTo(WidgetTester tester, Finder target) async {
  final ScrollPosition pos = tester
      .state<ScrollableState>(
        find
            .descendant(
              of: find.byType(PageInsets),
              matching: find.byWidgetPredicate(
                (Widget w) =>
                    w is Scrollable && w.axisDirection == AxisDirection.down,
              ),
            )
            .first,
      )
      .position;
  if (target.evaluate().isEmpty && pos.pixels > 0) {
    pos.jumpTo(0);
    await tester.pump();
  }
  for (var step = 0; step < 12 && target.evaluate().isEmpty; step++) {
    pos.jumpTo((pos.pixels + 240).clamp(0.0, pos.maxScrollExtent));
    await tester.pump();
  }
  await tester.ensureVisible(target);
  await tester.pump();
  final double screenH =
      tester.view.physicalSize.height / tester.view.devicePixelRatio;
  if (target.evaluate().isNotEmpty &&
      tester.getCenter(target.first).dy > screenH - 160 &&
      pos.pixels < pos.maxScrollExtent) {
    pos.jumpTo((pos.pixels + 180).clamp(0.0, pos.maxScrollExtent));
    await tester.pump();
  }
}

void main() {
  setUpAll(loadRoboto);

  testWidgets(
    'Bug-hunt 1: Sheets text-field alerts keep controllers alive across '
    'reverse transition without use-after-dispose',
    (WidgetTester tester) async {
      tester.view
        ..devicePixelRatio = 2.75
        ..physicalSize = const Size(1220, 2712);
      addTearDown(tester.view.reset);

      final List<FlutterErrorDetails> errors = <FlutterErrorDetails>[];
      final FlutterExceptionHandler? previous = FlutterError.onError;
      final AppSettings settings = AppSettings()..measurements = false;
      addTearDown(settings.dispose);

      FlutterError.onError = errors.add;
      try {
        await tester.pumpWidget(MiniGlassApp(settings: settings));
        await tester.pump();
        final GlassTabController tabs = TabScope.of(
          tester.element(find.byType(GlassSection)),
        );
        tabs.index = Tabs.sheets;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        // 1) Single text-field alert (_renameAlert): focus, type, tap Save, and
        // step frame-by-frame across the 300ms reverse transition.
        final Finder textFieldButton = _glassButton('Text field');
        await _scrollSectionTo(tester, textFieldButton);
        await tester.tap(textFieldButton);
        for (var i = 0; i < 25; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        await tester.enterText(_alertField('Name'), 'Northern Sky');
        await tester.pump();
        await tester.tap(find.text('Save'));
        for (var i = 0; i < 30; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        await _scrollSectionTo(tester, find.textContaining('Northern Sky'));
        expect(find.textContaining('Northern Sky'), findsOneWidget);

        // 2) Two-fields alert (_signInAlert): focus both fields, tap Sign In,
        // and step frame-by-frame across the 300ms reverse transition.
        final Finder twoFieldsButton = _glassButton('Two fields');
        await _scrollSectionTo(tester, twoFieldsButton);
        await tester.tap(twoFieldsButton);
        for (var i = 0; i < 25; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        final Finder emailField = _alertField('Email');
        final Finder passwordField = _alertField('Password');
        expect(emailField, findsOneWidget);
        expect(passwordField, findsOneWidget);
        await tester.enterText(emailField, 'pilot@aurora.dev');
        await tester.enterText(passwordField, 'secret-pass');
        await tester.pump();
        await tester.tap(find.text('Sign In').last);
        for (var i = 0; i < 45; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
      } finally {
        FlutterError.onError = previous;
      }

      expect(
        errors,
        isEmpty,
        reason: errors.map((FlutterErrorDetails e) => e.toString()).join('\n'),
      );
      await _scrollSectionTo(
        tester,
        find.textContaining('Signed in as pilot@aurora.dev'),
      );
      expect(find.textContaining('Signed in as pilot@aurora.dev'), findsOneWidget);
    },
  );

  testWidgets(
    'Bug-hunt 2: open RebuildHistoryPanel refreshes on RebuildCounter.revision '
    'and clears Copy status when the next entry lands',
    (WidgetTester tester) async {
      RebuildCounter.reset();
      RebuildCounter.clearHistory();
      RebuildCounter.panelVisible.value = false;
      addTearDown(() {
        RebuildCounter.reset();
        RebuildCounter.clearHistory();
        RebuildCounter.panelVisible.value = false;
      });

      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall _) async => null,
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null),
      );

      // Seed run 1 and open the panel.
      RebuildCounter.pulse('tab switch');
      RebuildCounter.record(GlassSection);
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump();
      RebuildCounter.panelVisible.value = true;

      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(size: Size(800, 600)),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: RebuildHistoryPanel(child: SizedBox(width: 800, height: 600)),
          ),
        ),
      );
      expect(find.text('history (1 runs)'), findsOneWidget);

      await tester.tap(find.text('Copy'));
      await tester.pump();
      expect(find.text('copied 1 runs'), findsOneWidget);

      // Complete run 2 while the panel remains open (`panelVisible` stays
      // true, only `RebuildCounter.revision` increments).
      RebuildCounter.pulse('slider drag');
      RebuildCounter.record(GlassSection);
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump();

      expect(find.text('history (2 runs)'), findsOneWidget);
      expect(find.textContaining('slider drag'), findsOneWidget);
      expect(find.text('copied 1 runs'), findsNothing);
    },
  );

  testWidgets(
    'Bug-hunt 3: tapping GlassButton on ButtonsSection updates tap count '
    'without rebuilding ButtonsSection, SectionPage, or sibling GlassButtons',
    (WidgetTester tester) async {
      tester.view
        ..devicePixelRatio = 2.75
        ..physicalSize = const Size(1220, 2712);
      addTearDown(tester.view.reset);

      final AppSettings settings = AppSettings()..measurements = false;
      addTearDown(settings.dispose);

      await tester.pumpWidget(MiniGlassApp(settings: settings));
      await tester.pump();
      final GlassTabController tabs = TabScope.of(
        tester.element(find.byType(GlassSection)),
      );
      tabs.index = Tabs.buttons;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      final List<Type> rebuilt = <Type>[];
      final RebuildDirtyWidgetCallback? previous = debugOnRebuildDirtyWidget;
      debugOnRebuildDirtyWidget = (Element e, bool _) {
        rebuilt.add(e.widget.runtimeType);
      };
      addTearDown(() => debugOnRebuildDirtyWidget = previous);

      await tester.tap(
        find
            .descendant(
              of: find.byType(ButtonsSection),
              matching: _glassButton('Prominent'),
            )
            .first,
      );
      await tester.pump();
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      debugOnRebuildDirtyWidget = previous;

      expect(rebuilt.where((Type t) => t == ButtonsSection), isEmpty);
      expect(rebuilt.where((Type t) => t == SectionPage), isEmpty);

      // Scroll down to verify the leaf counter updated to "Taps: 1".
      await _scrollSectionTo(tester, find.text('Taps: 1'));
      expect(find.text('Taps: 1'), findsOneWidget);
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
    },
  );

  testWidgets(
    'Bug-hunt 4: selecting a demo tab in TabBarSection rebuilds only that '
    'GlassTabBar without rebuilding TabBarSection or sibling demo bars',
    (WidgetTester tester) async {
      tester.view
        ..devicePixelRatio = 2.75
        ..physicalSize = const Size(1220, 2712);
      addTearDown(tester.view.reset);

      final AppSettings settings = AppSettings()..measurements = false;
      addTearDown(settings.dispose);

      await tester.pumpWidget(MiniGlassApp(settings: settings));
      await tester.pump();
      final GlassTabController tabs = TabScope.of(
        tester.element(find.byType(GlassSection)),
      );
      tabs.index = Tabs.tabBar;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      final Finder demoBars = find.descendant(
        of: find.byType(TabBarSection),
        matching: find.byType(GlassTabBar),
      );
      expect(demoBars, findsWidgets);
      final GlassTabBar firstDemoBar = tester.widget<GlassTabBar>(
        demoBars.first,
      );
      expect(firstDemoBar.selectedIndex, 0);

      final List<Type> rebuilt = <Type>[];
      final RebuildDirtyWidgetCallback? previous = debugOnRebuildDirtyWidget;
      debugOnRebuildDirtyWidget = (Element e, bool _) {
        rebuilt.add(e.widget.runtimeType);
      };
      addTearDown(() => debugOnRebuildDirtyWidget = previous);

      firstDemoBar.onSelected(2);
      await tester.pump();
      debugOnRebuildDirtyWidget = previous;

      expect(rebuilt.where((Type t) => t == TabBarSection), isEmpty);
      expect(rebuilt.where((Type t) => t == SectionPage), isEmpty);
      expect(rebuilt.where((Type t) => t == GlassTabBar).length, 1);
      expect(tester.widget<GlassTabBar>(demoBars.first).selectedIndex, 2);
      for (var i = 0; i < 45; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
    },
  );
}
