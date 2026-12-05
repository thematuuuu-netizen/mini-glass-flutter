import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum/liquidum.dart';
import 'package:mini_glass/main.dart';
import 'package:mini_glass/sections/bars_section.dart';
import 'package:mini_glass/sections/buttons_section.dart';
import 'package:mini_glass/sections/controls_section.dart';
import 'package:mini_glass/sections/date_section.dart';
import 'package:mini_glass/sections/glass_section.dart';
import 'package:mini_glass/sections/menus_section.dart';
import 'package:mini_glass/sections/search_section.dart';
import 'package:mini_glass/sections/settings_section.dart';
import 'package:mini_glass/sections/sheets_section.dart';
import 'package:mini_glass/sections/tab_bar_section.dart';
import 'package:mini_glass/widgets/tab_scope.dart';

import 'roboto.dart';

/// The layout defects the phone test found, measured on every page, top to
/// bottom, on the phone's screen in portrait (1220 x 2712 at 3.0, the
/// narrower of its display sizes) with the phone's Roboto:
/// - text cut off (ellipsis, or past the screen's side);
/// - text set one letter per line (a label squeezed to nothing);
/// - code names shown as labels (`someName`, `Type.value`);
/// - glass over text or over other glass it does not hold;
/// - the page's end under the tab bar.
/// Results go to design1.txt to design3.txt (CI notices).
void main() {
  setUpAll(loadRoboto);

  // The phone at its default display size (3.0), at a larger one (375pt
  // wide), and with larger text (1.2), as Android's display settings allow.
  // And with the system's bars: the status bar (35pt) and Android's
  // three-button navigation bar (44pt), the tallest bottom inset.
  for (final (int run, String setup, double ratio, double scale, bool bars)
      in const <(int, String, double, double, bool)>[
        (1, '406pt', 3, 1, false),
        (2, '375pt', 1220 / 375, 1, false),
        (3, '406pt, text 1.2x', 3, 1.2, false),
        (4, '406pt, system bars', 3, 1, true),
      ]) {
  testWidgets('every page at $setup: nothing cut off, squeezed or overlapping', (
    WidgetTester tester,
  ) async {
    tester.view
      ..devicePixelRatio = ratio
      ..physicalSize = const Size(1220, 2712);
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    if (bars) {
      const FakeViewPadding insets = FakeViewPadding(top: 105, bottom: 132);
      tester.view
        ..padding = insets
        ..viewPadding = insets;
    }
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final Size screen = tester.view.physicalSize / ratio;

    // Layout errors, one line each: what, and the app's line it came from.
    final List<String> errors = <String>[];
    final FlutterExceptionHandler? previous = FlutterError.onError;
    var where = 'start';
    FlutterError.onError = (FlutterErrorDetails d) {
      final String what = d.exceptionAsString().split('\n').first;
      final String stack = '${d.stack}\n${d.toString()}';
      final String source =
          RegExp(r'lib/(sections|widgets|settings)/[\w/]+\.dart:\d+:\d+')
              .allMatches(stack)
              .map((Match m) => m.group(0)!)
              .take(3)
              .join(' < ');
      final String line = '$where: $what @ $source';
      if (!errors.contains(line)) {
        errors.add(line);
      }
    };
    addTearDown(() => FlutterError.onError = previous);

    await tester.pumpWidget(const MiniGlassApp());
    await tester.pump();
    final GlassTabController tabs = TabScope.of(
      tester.element(find.byType(GlassSection)),
    );

    const List<(String, Type)> pages = <(String, Type)>[
      ('Glass', GlassSection),
      ('Buttons', ButtonsSection),
      ('Controls', ControlsSection),
      ('Tab Bar', TabBarSection),
      ('Bars', BarsSection),
      ('Menus', MenusSection),
      ('Date', DateSection),
      ('Sheets', SheetsSection),
      ('Settings', SettingsSection),
      ('Search', SearchSection),
    ];

    bool isGlass(RenderObject o) => o.runtimeType.toString() == '_RenderGlass';
    bool isGroup(RenderObject o) =>
        o.runtimeType.toString() == '_RenderGlassGroup';
    bool isAncestor(RenderObject a, RenderObject b) {
      for (RenderObject? p = b.parent; p != null; p = p.parent) {
        if (identical(p, a)) {
          return true;
        }
      }
      return false;
    }

    RenderObject? groupOf(RenderObject o) {
      for (RenderObject? p = o.parent; p != null; p = p.parent) {
        if (isGroup(p)) {
          return p;
        }
      }
      return null;
    }

    // Text drawn as a picture for glass to bend (no semantics): a backdrop,
    // like a photo.
    bool decorative(RenderObject o) {
      for (RenderObject? p = o.parent; p != null; p = p.parent) {
        if (p is RenderExcludeSemantics && p.excluding) {
          return true;
        }
      }
      return false;
    }

    // Painted at all: not inside a hidden `Visibility` (the kit's collapsed
    // search field keeps its placeholder laid out, unpainted).
    bool painted(RenderObject o) {
      for (RenderObject? p = o.parent; p != null; p = p.parent) {
        if (p.runtimeType.toString() == '_RenderVisibility') {
          try {
            // ignore: avoid_dynamic_calls
            if ((p as dynamic).visible == false) {
              return false;
            }
          } on NoSuchMethodError {
            return true;
          }
        }
        if (p is RenderOffstage && p.offstage) {
          return false;
        }
      }
      return true;
    }

    Rect rectOf(RenderBox b) =>
        MatrixUtils.transformRect(b.getTransformTo(null), Offset.zero & b.size);

    // What of [b] can be seen: its rectangle cut by its ancestors' clips
    // (the kit's search pill clips its field to its glass).
    Rect seen(RenderBox b) {
      Rect r = rectOf(b);
      RenderObject child = b;
      for (RenderObject? p = b.parent; p != null; p = p.parent) {
        final Rect? clip = p.describeApproximatePaintClip(child);
        if (clip != null && p is RenderBox && p.attached) {
          r = r.intersect(
            MatrixUtils.transformRect(p.getTransformTo(null), clip),
          );
        }
        child = p;
      }
      return r;
    }

    bool inHorizontal(RenderObject o) {
      for (RenderObject? p = o.parent; p != null; p = p.parent) {
        if (p is RenderViewportBase && p.axis == Axis.horizontal) {
          return true;
        }
      }
      return false;
    }


    final RegExp code = RegExp(
      r'\b[a-z]+[A-Z][A-Za-z]*\b|\b[A-Z][a-z]+[A-Z]\w*\.[a-z]\w*\b',
    );
    final List<String> report = <String>[];
    var defects = 0;

    for (var tab = 0; tab < pages.length; tab++) {
      final (String name, Type section) = pages[tab];
      where = name;
      tabs.index = tab;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      final Finder lists = find.descendant(
        of: find.byType(section),
        matching: find.byType(Scrollable),
      );
      ScrollableState? main;
      for (final Element e in lists.evaluate()) {
        final ScrollableState s = (e as StatefulElement).state as ScrollableState;
        if (s.position.axis == Axis.vertical) {
          main = s;
          break;
        }
      }
      if (main == null) {
        report.add('$name: no list');
        continue;
      }
      final ScrollPosition position = main.position;

      // The app's tab bars (not the Tab Bar page's own).
      double barTop = screen.height;
      for (final Element e in find.byType(GlassTabBar).evaluate()) {
        if (find
            .ancestor(
              of: find.byElementPredicate((Element x) => identical(x, e)),
              matching: find.byType(section),
            )
            .evaluate()
            .isEmpty) {
          final RenderBox b = e.renderObject! as RenderBox;
          if (b.hasSize) {
            barTop = barTop < rectOf(b).top ? barTop : rectOf(b).top;
          }
        }
      }

      final Set<String> found = <String>{};
      final Set<String> tight = <String>{};
      void note(String what) {
        if (found.add(what)) {
          defects++;
        }
      }

      // The app's tab bars: no label cut off.
      for (final Element e in find.byType(GlassTabBar).evaluate()) {
        void labels(RenderObject o) {
          if (o is RenderParagraph && o.hasSize && o.didExceedMaxLines) {
            note('$name: tab bar label cut off: '
                '"${o.text.toPlainText()}"');
          }
          o.visitChildren(labels);
        }

        e.renderObject?.visitChildren(labels);
      }

      final RenderObject viewport = tester.renderObject(
        find
            .descendant(
              of: find.byElementPredicate(
                (Element x) => identical(x, main!.context as Element),
              ),
              matching: find.byType(Viewport),
            )
            .first,
      );

      // At rest, scrolled to the top: nothing under the navigation bar.
      position.jumpTo(0);
      await tester.pump();
      var first = double.infinity;
      void top(RenderObject o) {
        if ((o is RenderParagraph || isGlass(o)) &&
            o is RenderBox &&
            o.hasSize) {
          final double t = rectOf(o).top;
          if (t < first) {
            first = t;
          }
        }
        o.visitChildren(top);
      }

      viewport.visitChildren(top);
      final double navBottom = MediaQuery.paddingOf(main.context).top;
      if (first < navBottom - 0.5) {
        note('$name: content under the title at rest '
            '(${(navBottom - first).toStringAsFixed(0)}pt)');
      }
      final String gapTop = (first - navBottom).toStringAsFixed(0);

      var offset = 0.0;
      while (true) {
        position.jumpTo(offset.clamp(0, position.maxScrollExtent));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        final List<RenderParagraph> texts = <RenderParagraph>[];
        final List<RenderBox> glass = <RenderBox>[];
        void visit(RenderObject o) {
          if (o is RenderEditable && o.hasSize && o.maxLines == null) {
            // A growing text field (the Menus note): all of its text shown.
            final double needs = o.getMinIntrinsicHeight(o.size.width);
            if (needs > o.size.height + 1) {
              note('$name: text field cut off by '
                  '${(needs - o.size.height).toStringAsFixed(0)}pt');
            }
          }
          if (o is RenderParagraph && o.hasSize) {
            texts.add(o);
          } else if (isGlass(o) && o is RenderBox && o.hasSize) {
            glass.add(o);
          }
          o.visitChildren(visit);
        }

        viewport.visitChildren(visit);
        final Rect visible = Rect.fromLTRB(
          0,
          MediaQuery.paddingOf(main.context).top,
          screen.width,
          barTop,
        );

        for (final RenderParagraph p in texts) {
          final String text = p.text.toPlainText().trim();
          final Rect r = rectOf(p);
          if (text.isEmpty ||
              !r.overlaps(visible) ||
              r.width <= 0 ||
              !painted(p)) {
            continue;
          }
          final String short = text.length > 40
              ? '${text.substring(0, 40)}…'
              : text;
          if (p.didExceedMaxLines) {
            note('$name: cut off (ellipsis): "$short"');
          } else if ((p.maxLines == 1 ||
                  p.overflow == TextOverflow.ellipsis) &&
              p.constraints.maxWidth.isFinite &&
              p.getMaxIntrinsicWidth(double.infinity) >
                  p.constraints.maxWidth * 0.87) {
            // Fits, but with less than 15% to spare: a phone's wider font
            // would cut it off. Listed, not counted.
            tight.add('$name: tight: "$short"');
          }
          final double size = p.text.style?.fontSize ?? 14;
          if (text.length >= 4 && r.width < size * 1.8 && r.height > size * 3) {
            note('$name: one letter per line: "$short"');
          }
          final Rect shown = seen(p);
          if (!inHorizontal(p) &&
              shown.width > 0 &&
              (shown.right > screen.width + 0.5 || shown.left < -0.5)) {
            final List<String> chain = <String>[];
            for (RenderObject? q = p.parent;
                q != null && chain.length < 8;
                q = q.parent) {
              chain.add(q.runtimeType.toString());
            }
            note('$name: past the screen side: "$short" at '
                '${r.left.round()}..${r.right.round()} (${chain.join(' < ')})');
          }
          if (name != 'Search' && code.hasMatch(text)) {
            note('$name: code name as a label: "$short"');
          }
          for (final RenderBox g in glass) {
            if (isAncestor(g, p) || decorative(p)) {
              continue;
            }
            final Rect cut = rectOf(g).intersect(r);
            if (cut.width > 2 && cut.height > 2) {
              note('$name: glass over text: "$short"');
            }
          }
        }
        for (var i = 0; i < glass.length; i++) {
          for (var j = i + 1; j < glass.length; j++) {
            final RenderBox a = glass[i];
            final RenderBox b = glass[j];
            if (isAncestor(a, b) || isAncestor(b, a)) {
              continue;
            }
            final RenderObject? ga = groupOf(a);
            if (ga != null && identical(ga, groupOf(b))) {
              continue;
            }
            final Rect cut = rectOf(a).intersect(rectOf(b));
            if (cut.width > 2 && cut.height > 2) {
              final Rect ra = rectOf(a);
              note(
                '$name: glass over glass at '
                '${ra.left.round()},${(ra.top + position.pixels).round()} '
                '(${ra.width.round()}x${ra.height.round()})',
              );
            }
          }
        }

        if (position.pixels >= position.maxScrollExtent - 0.5) {
          break;
        }
        offset = position.pixels + (barTop - visible.top) * 0.6;
      }

      // The end of the page, scrolled all the way: above the tab bar.
      var end = 0.0;
      void bottom(RenderObject o) {
        if ((o is RenderParagraph || isGlass(o)) &&
            o is RenderBox &&
            o.hasSize) {
          final Rect r = rectOf(o);
          if (r.bottom > end && r.top < screen.height) {
            end = r.bottom;
          }
        }
        o.visitChildren(bottom);
      }

      viewport.visitChildren(bottom);
      final double room = barTop - end;
      if (room < 8) {
        note('$name: the end is ${(-room).toStringAsFixed(0)}pt under the '
            'tab bar');
      }
      report.add('$name: top $gapTop, end ${room.toStringAsFixed(0)} (pt)');
      report.addAll(found);
      report.addAll(tight);
      position.jumpTo(0);
      await tester.pump();
    }

    // Drain the counter's flow window the last jumpTo opened (a pending
    // Timer fails the test).
    await tester.pump(const Duration(milliseconds: 100));

    FlutterError.onError = previous;
    report.insert(0, '$setup: defects $defects, errors ${errors.length}');
    report.addAll(errors);
    File('design$run.txt').writeAsStringSync('${report.join('\n')}\n');
    expect(defects, 0, reason: report.join('\n'));
    expect(errors, isEmpty, reason: errors.join('\n'));
    // ignore: avoid_print
    print(report.join('\n'));
  });
  }
}
