// Smoke test: the app builds.
import 'package:flutter_test/flutter_test.dart';

import 'package:mini_glass/main.dart';

void main() {
  testWidgets('Mini Glass builds', (WidgetTester tester) async {
    await tester.pumpWidget(const MiniGlassApp());
    expect(find.text('Mini Glass'), findsOneWidget);
  });
}
