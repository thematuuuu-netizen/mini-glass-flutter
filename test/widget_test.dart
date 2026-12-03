// Smoke test: the app builds and shows its sections.
import 'package:flutter_test/flutter_test.dart';

import 'package:mini_glass/main.dart';

void main() {
  testWidgets('Mini Glass builds', (WidgetTester tester) async {
    await tester.pumpWidget(const MiniGlassApp());
    await tester.pump();
    expect(find.text('Glass'), findsWidgets);
  });
}
