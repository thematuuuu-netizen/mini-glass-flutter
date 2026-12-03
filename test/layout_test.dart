import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum/liquidum.dart';
import 'package:mini_glass/main.dart';
import 'package:mini_glass/sections/glass_section.dart';

/// The POCO X6 Pro's screen in logical pixels (1220 x 2712 at 2.75), held
/// both ways: every section, scrolled to its end, lays out without
/// overflowing in portrait and in landscape.
void main() {
  const double ratio = 2.75;
  const Map<String, Size> screens = <String, Size>{
    'portrait': Size(1220 / ratio, 2712 / ratio),
    'landscape': Size(2712 / ratio, 1220 / ratio),
  };

  final List<String> found = <String>[];
  var fonts = 'test font';
  // The square test font is about twice as wide as the phone's. The app's
  // text is CupertinoSystemText / Display, which Android draws in Roboto:
  // measure with the Roboto that ships in the Flutter SDK.
  setUpAll(() async {
    final String? root = Platform.environment['FLUTTER_ROOT'];
    final Directory dir = Directory(
      '${root ?? ''}/bin/cache/artifacts/material_fonts',
    );
    if (root == null || !dir.existsSync()) {
      return;
    }
    final List<File> roboto = dir
        .listSync()
        .whereType<File>()
        .where((File f) => RegExp(r'/Roboto-\w+\.ttf$').hasMatch(f.path))
        .toList();
    if (roboto.isEmpty) {
      return;
    }
    for (final String family in <String>[
      'CupertinoSystemText',
      'CupertinoSystemDisplay',
      'Roboto',
    ]) {
      final FontLoader loader = FontLoader(family);
      for (final File f in roboto) {
        loader.addFont(
          Future<ByteData>.value(ByteData.sublistView(f.readAsBytesSync())),
        );
      }
      await loader.load();
    }
    fonts = 'Roboto (${roboto.length} files)';
  });
  tearDownAll(() {
    File('layout.txt').writeAsStringSync(
      'measured with $fonts\n'
      '${found.isEmpty ? 'no overflow' : found.join('\n')}\n',
    );
  });

  for (final MapEntry<String, Size> screen in screens.entries) {
    testWidgets('every section lays out in ${screen.key}', (
      WidgetTester tester,
    ) async {
      tester.view
        ..devicePixelRatio = ratio
        ..physicalSize = screen.value * ratio;
      addTearDown(tester.view.reset);

      // Every layout error, one line each: where, what, which widget.
      var where = '${screen.key} start';
      final List<String> errors = <String>[];
      final FlutterExceptionHandler? previous = FlutterError.onError;
      FlutterError.onError = (FlutterErrorDetails details) {
        final String text = TextTreeRenderer(
          wrapWidth: 4000,
          wrapWidthProperties: 4000,
        ).render(details.toDiagnosticsNode(style: DiagnosticsTreeStyle.error));
        final String what = details.exceptionAsString().split('\n').first;
        final String source = RegExp(r'lib/[\w/]+\.dart:\d+')
                .firstMatch(text)
                ?.group(0) ??
            '?';
        final String creator = (RegExp(r'creator: ([^\n]+)')
                    .firstMatch(text)
                    ?.group(1) ??
                '')
            .split(' \u2190 ')
            .where((String w) => !w.startsWith('_') || w.length > 12)
            .take(14)
            .join('<');
        final String line = '$where: $what @ $source  [$creator]';
        if (!errors.contains(line)) {
          errors.add(line);
        }
      };
      addTearDown(() => FlutterError.onError = previous);

      await tester.pumpWidget(const MiniGlassApp());
      await tester.pump();
      final GlassTabController tabs = GlassTabScaffold.of(
        tester.element(find.byType(GlassSection)),
      );

      // Nine sections, then the search tab.
      for (var i = 0; i <= 9; i++) {
        where = '${screen.key} tab $i';
        tabs.index = i;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        // Scroll the page to its end, building every row on the way.
        for (var k = 0; k < 12; k++) {
          final Finder list = find.byType(ListView).hitTestable();
          if (list.evaluate().isEmpty) {
            break;
          }
          await tester.drag(list.first, const Offset(0, -500));
          await tester.pump(const Duration(milliseconds: 100));
        }
        await tester.pump(const Duration(milliseconds: 400));
      }
      FlutterError.onError = previous;
      found.addAll(errors);
      expect(errors, isEmpty, reason: errors.join('\n'));
    });
  }
}
