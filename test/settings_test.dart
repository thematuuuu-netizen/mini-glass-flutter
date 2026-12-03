import 'dart:convert';
import 'dart:ui' show Brightness;

import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum/liquidum.dart';
import 'package:mini_glass/gradient/gradient.dart';
import 'package:mini_glass/settings/app_settings.dart';

void main() {
  test('settings survive a save and a load (shared_preferences JSON)', () {
    final AppSettings a = AppSettings()
      ..palette = GradientPalette.lagoon
      ..speed = 2.5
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
    expect(b.palette, GradientPalette.lagoon);
    expect(b.appearance, Brightness.dark);
    expect(b.barMargin, 12);
  });

  test('unreadable values keep the defaults', () {
    final AppSettings s = AppSettings()
      ..apply(<String, Object?>{'glassTint': 99, 'glassStyle': 'nope', 'rtl': 1});
    expect(s.glassTintIndex, 0);
    expect(s.glassStyle, GlassStyle.regular);
    expect(s.rtl, isFalse);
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
