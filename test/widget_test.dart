// Smoke test: the mini app builds and shows the four glass segments.
import 'package:flutter_test/flutter_test.dart';

import 'package:mini_glass/main.dart';

void main() {
  testWidgets('Mini Glass shows the segmented control', (tester) async {
    await tester.pumpWidget(const MiniGlassApp());

    expect(find.text('SONGS'), findsOneWidget);
    expect(find.text('PROJECT'), findsOneWidget);
    expect(find.text('SETTINGS'), findsOneWidget);
    expect(find.text('UPDATES'), findsOneWidget);
  });
}
