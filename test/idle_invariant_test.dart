import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guards the 0-frames-at-rest invariant at the source level: no file in
/// `lib/` outside `lib/debug/` may introduce a perpetual frame source
/// (`AnimationController`, `Ticker`, `createTicker` etc.).
///
/// This is a structural complement to `perf_test.dart:183-191` which asserts
/// 0 frames/s at rest by running the app. If a perpetual ticker returns,
/// this test fails before the app even runs. See Fix Prompt 15 Phase 5.
void main() {
  test('no perpetual frame source outside lib/debug', () {
    // Prove path handling: locate package root from the current working
    // directory (where `flutter test` runs). CI runs from package root;
    // we verify that by checking for pubspec.yaml + lib/.
    Directory root = Directory.current;
    // Walk up at most 3 levels if cwd is not package root (defensive).
    for (var i = 0; i < 3; i++) {
      if (File('${root.path}/pubspec.yaml').existsSync() &&
          Directory('${root.path}/lib').existsSync()) {
        break;
      }
      root = root.parent;
    }
    expect(
      File('${root.path}/pubspec.yaml').existsSync(),
      isTrue,
      reason: 'Cannot locate package root (pubspec.yaml) from ${Directory.current.path} via ${root.path}',
    );
    final Directory lib = Directory('${root.path}/lib');
    expect(lib.existsSync(), isTrue, reason: 'lib/ not found under ${root.path}');

    final List<File> dartFiles = lib
        .listSync(recursive: true)
        .whereType<File>()
        .where((File f) => f.path.endsWith('.dart'))
        .where((File f) => !f.path.contains('/lib/debug/'))
        .toList();

    // Prove the scan worked: the app has ~20+ lib files outside debug.
    expect(
      dartFiles.length,
      greaterThanOrEqualTo(15),
      reason: 'Scanned ${dartFiles.length} Dart files under lib/ (excluding lib/debug) — expected ≥15. Paths: ${dartFiles.map((File f) => f.path).take(10).join(', ')}',
    );

    final List<String> offenders = <String>[];
    for (final File file in dartFiles) {
      final String content = file.readAsStringSync();
      final List<String> lines = content.split('\n');
      for (var i = 0; i < lines.length; i++) {
        final String line = lines[i];
        final String trimmed = line.trim();
        // Skip comments and doc comments.
        if (trimmed.startsWith('//') || trimmed.startsWith('///') || trimmed.startsWith('*')) {
          continue;
        }
        // TickerMode is allowed — it disables tickers, not creates them.
        if (line.contains('TickerMode')) {
          continue;
        }
        // Forbidden perpetual frame sources.
        if (line.contains('AnimationController') ||
            line.contains('createTicker') ||
            RegExp(r'\bTicker\b').hasMatch(line)) {
          offenders.add('${file.path}:${i + 1}: ${line.trim()}');
        }
      }
    }

    expect(
      offenders,
      isEmpty,
      reason:
          'Perpetual frame source found outside lib/debug/ — would schedule frames at idle and break 0-frames-at-rest (perf_test.dart:183-191). Offenders:\n${offenders.join('\n')}\n\n'
          'The app must not contain AnimationController/Ticker in lib/ outside lib/debug/. '
          'The animated gradient was removed in Round 8 for this reason; this test prevents its return. '
          'If a legitimate ticker is needed, it must be scoped and self-stopping with ticker-mode guards, and this test must be updated with an allow-list and justification.',
    );
  });
}
