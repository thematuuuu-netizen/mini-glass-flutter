// Phase 2 — SegmentLabel: skip FittedBox for short all-caps labels that fit.
// Verifies the intrinsic/dry-layout optimisation for the Glass-tab path.
// See lib/widgets/art.dart:249-266 and liquidum/lib/src/controls/segmented.dart:550,565,740-749.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mini_glass/widgets/art.dart';

void main() {
  testWidgets('short all-caps label that fits skips FittedBox', (WidgetTester tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: SegmentLabel('SONGS'),
      ),
    );
    // SONGS (5 caps) fits the narrowest 4-segment row; it must not use
    // FittedBox so the kit's intrinsic/dry-layout passes are avoided.
    expect(find.byType(FittedBox), findsNothing);
    expect(find.text('SONGS'), findsOneWidget);
  });

  testWidgets('longer label keeps FittedBox for safe shrink-down', (WidgetTester tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: SegmentLabel('SETTINGS'),
      ),
    );
    // SETTINGS (8 caps) may not fit at 375pt / 1.2x scale; it must keep
    // FittedBox so text never clips or overflows.
    expect(find.byType(FittedBox), findsOneWidget);
    expect(find.text('SETTINGS'), findsOneWidget);
  });

  testWidgets('mixed-case long label still uses FittedBox', (WidgetTester tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: SegmentLabel('Very Large'),
      ),
    );
    expect(find.byType(FittedBox), findsOneWidget);
  });

  testWidgets('short mixed-case label still skips FittedBox (regression guard)', (WidgetTester tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: SegmentLabel('Small'),
      ),
    );
    expect(find.byType(FittedBox), findsNothing);
  });
}
