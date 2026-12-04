import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mini_glass/settings/settings_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A setting dragged with a finger (a Settings slider) is saved once, when
/// the finger lifts, not on every frame of the drag; a change without a
/// finger is saved at the end of its frame.
void main() {
  testWidgets('saves once per drag, and after a frame otherwise', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final SettingsStore store = SettingsStore(prefs, SettingsStore.read(prefs));
    addTearDown(store.dispose);
    await tester.pumpWidget(const SizedBox());

    double? saved() => prefs.getString('mini_glass.settings.v1') == null
        ? null
        : SettingsStore.read(prefs).speed;

    // Without a finger: saved after the frame.
    store.settings.speed = 1.5;
    expect(saved(), isNull);
    await tester.pump();
    expect(saved(), 1.5);

    // With a finger down: nothing is written while it drags.
    final TestGesture finger = await tester.startGesture(const Offset(10, 10));
    for (var i = 1; i <= 30; i++) {
      store.settings.speed = 1 + i / 100;
      await finger.moveBy(const Offset(1, 0));
      await tester.pump(const Duration(microseconds: 16667));
      expect(saved(), 1.5, reason: 'frame $i of the drag');
    }
    await finger.up();
    expect(saved(), closeTo(1.3, 1e-9));
  });
}
