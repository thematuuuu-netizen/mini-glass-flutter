import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum/liquidum.dart';
import 'package:mini_glass/app.dart';
import 'package:mini_glass/shell.dart';
import 'package:mini_glass/widgets/tab_scope.dart';
import 'package:mini_glass/widgets/two_row_tab_scaffold.dart';

import 'roboto.dart';

/// Portrait: the tabs in two rows of the kit's bar, badges as dots, every
/// label clear of its neighbors. Landscape: the kit's scaffold, one row,
/// the kit's text badges.
void main() {
  setUpAll(loadRoboto);

  Future<void> show(WidgetTester tester, Size size) async {
    tester.view
      ..devicePixelRatio = 2.75
      ..physicalSize = size * 2.75;
    await tester.pumpWidget(const MiniGlassApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  const List<String> labels = <String>[
    'Glass',
    'Buttons',
    'Controls',
    'Tab Bar',
    'Bars',
    'Menus',
    'Date',
    'Sheets',
    'Settings',
  ];

  testWidgets('portrait: two rows, dots, labels apart', (
    WidgetTester tester,
  ) async {
    addTearDown(tester.view.reset);
    await show(tester, const Size(402, 874));
    expect(find.byType(TwoRowTabScaffold), findsOneWidget);
    final List<Rect> bars = <Rect>[
      for (final Element e in find.byType(GlassTabBar).evaluate())
        tester.getRect(find.byElementPredicate((Element x) => x == e)),
    ];
    expect(bars, hasLength(2));
    bars.sort((Rect a, Rect b) => a.top.compareTo(b.top));
    expect(bars[0].bottom, lessThanOrEqualTo(bars[1].top));
    // No text badge in portrait; two dots.
    expect(find.text('New'), findsNothing);
    expect(find.text('3'), findsNothing);
    expect(
      find.byWidgetPredicate(
        (Widget w) =>
            w is SizedBox &&
            w.width == TwoRowTabScaffold.dotSize &&
            w.height == TwoRowTabScaffold.dotSize,
      ),
      findsNWidgets(2),
    );
    // Each row's labels fit their tabs: two neighbors' half widths are
    // less than the spacing of their tabs' centers (the kit's layout:
    // `GlassTabBarPhysics.pillWidth` / `tabCenter`, the platter beside the
    // search circle as in `GlassTabBar`).
    double center(double width, int count, int i, {required bool search}) {
      final double platter = search ? width - 62 - 8 : width;
      final double overlap = search ? 22 : 33;
      final double pill = (platter - 8 + overlap) / count;
      final double first = 4 + pill / 2;
      final double last = platter - 4 - pill / 2;
      return first + i * (last - first) / (count - 1);
    }

    final List<String> report = <String>[];
    for (final (int row, List<String> names, bool search)
        in <(int, List<String>, bool)>[
          (0, labels.sublist(0, 5), false),
          (1, labels.sublist(5), true),
        ]) {
      final double w = bars[row].width;
      final List<double> widths = <double>[
        for (final String l in names)
          tester
              .getSize(
                find
                    .descendant(
                      of: find.byType(GlassTabBar),
                      matching: find.text(l),
                    )
                    .first,
              )
              .width,
      ];
      for (var i = 1; i < names.length; i++) {
        final double spacing =
            center(w, names.length, i, search: search) -
            center(w, names.length, i - 1, search: search);
        final double gap = spacing - (widths[i] + widths[i - 1]) / 2;
        report.add('${names[i - 1]} | ${names[i]}: ${gap.toStringAsFixed(1)}pt');
        expect(gap, greaterThan(0), reason: '${names[i - 1]} and ${names[i]}');
      }
    }
    File('tabs.txt').writeAsStringSync(
      'portrait, 402pt wide: label room between neighbors\n'
      '${report.join('\n')}\n',
    );

    // Every tab is reachable from its row.
    final GlassTabController tabs = TabScope.of(
      tester.element(find.byType(TwoRowTabScaffold)),
    );
    Future<void> tapTab(int row, int i, int count, {required bool search}) async {
      final Rect bar = bars[row];
      await tester.tapAt(
        Offset(
          bar.left + center(bar.width, count, i, search: search),
          bar.bottom - 31,
        ),
      );
      for (var f = 0; f < 60; f++) {
        await tester.pump(const Duration(microseconds: 16667));
      }
    }

    await tapTab(1, 2, 4, search: true);
    expect(tabs.index, Tabs.sheets);
    await tapTab(0, 2, 5, search: false);
    expect(tabs.index, Tabs.controls);
  });

  testWidgets('landscape: the kit scaffold, one row, text badges', (
    WidgetTester tester,
  ) async {
    addTearDown(tester.view.reset);
    await show(tester, const Size(874, 402));
    expect(find.byType(GlassTabScaffold), findsOneWidget);
    expect(find.byType(GlassTabBar), findsOneWidget);
    expect(find.byType(TwoRowTabScaffold), findsNothing);
  });
}
