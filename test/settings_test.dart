import 'dart:convert';
import 'dart:ui' show Brightness;

import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum/liquidum.dart';
import 'package:mini_glass/debug/rebuild_counter.dart';
import 'package:mini_glass/settings/app_settings.dart';

void main() {
  setUp(RebuildCounter.reset);
  tearDown(RebuildCounter.reset);

  test('settings survive a save and a load (shared_preferences JSON)', () {
    // Round 8, Phase B dropped palette/gradient/speed with the animated
    // gradient; everything else still round-trips.
    final AppSettings a = AppSettings()
      ..appearance = Brightness.dark
      ..reduceTransparency = true
      ..glassStyle = GlassStyle.clear
      ..glassTintIndex = 2
      ..buttonSize = GlassButtonSize.large
      ..segmentSelection = SegmentSelection.kit
      ..indicatorColorIndex = 4
      ..barMargin = 12
      ..optics = 7;
    final Object? saved = jsonDecode(jsonEncode(a.toMap()));

    final AppSettings b = AppSettings()..apply(saved! as Map<String, Object?>);
    expect(b.toMap(), a.toMap());
    expect(b.appearance, Brightness.dark);
    expect(b.barMargin, 12);
  });

  test('unreadable values keep the defaults', () {
    final AppSettings s = AppSettings()
      ..apply(<String, Object?>{'glassTint': 99, 'glassStyle': 'nope', 'rtl': 1});
    expect(s.glassTintIndex, 0);
    expect(s.glassStyle, GlassStyle.regular);
    expect(s.rtl, isFalse);
    // An older save with no 'measurements' key keeps the default: ON.
    expect(s.measurements, isTrue);
    expect(RebuildCounter.measurementOn, isTrue);
  });

  test('the measurements master switch persists and drives the counter',
      () {
    expect(AppSettings().measurements, isTrue);

    final AppSettings s = AppSettings()..measurements = false;
    // One path: the stored field and the counter's switch move together.
    expect(RebuildCounter.measurementOn, isFalse);
    expect(s.toMap()['measurements'], isFalse);

    final Object? saved = jsonDecode(jsonEncode(s.toMap()));
    final AppSettings b = AppSettings()
      ..apply(saved! as Map<String, Object?>);
    expect(b.measurements, isFalse);
    expect(RebuildCounter.measurementOn, isFalse);

    s.reset();
    expect(s.measurements, isTrue);
    expect(RebuildCounter.measurementOn, isTrue);
  });

  test('the segmented control takes the kit\'s default, as its examples', () {
    // README, showcase and playground pass no tint.
    expect(AppSettings().segmentTint, isNull);
    // Settings saved before version 2 had the old default saved with them.
    final AppSettings old = AppSettings()
      ..apply(<String, Object?>{'segmentSelection': 'glass'});
    expect(old.segmentTint, isNull);
    final AppSettings chosen = AppSettings()
      ..apply(<String, Object?>{'version': 2, 'segmentSelection': 'glass'});
    expect(chosen.segmentTint, isNotNull);
  });
}
