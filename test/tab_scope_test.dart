// Round 10, Phase 5: Dormant must follow a replaced TabScope controller.
// The same const Dormant instance is reused across the repump, so this test
// fails if TabScope.of merely reads the InheritedWidget without depending on
// it: Dormant would keep listening to the old controller.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquidum/liquidum.dart';

import 'package:mini_glass/widgets/dormant.dart';
import 'package:mini_glass/widgets/tab_scope.dart';

void main() {
  testWidgets('Dormant resubscribes when the tab controller is replaced', (
    WidgetTester tester,
  ) async {
    final GlassTabController first = GlassTabController();
    final GlassTabController second = GlassTabController();
    addTearDown(first.dispose);
    addTearDown(second.dispose);

    const Dormant page = Dormant(tab: 0, child: Text('tab page'));
    Widget host(GlassTabController controller) => Directionality(
      textDirection: TextDirection.ltr,
      child: TabScope(controller: controller, child: page),
    );

    await tester.pumpWidget(host(first));
    expect(find.text('tab page'), findsOneWidget);

    first.index = 1;
    await tester.pump();
    expect(find.text('tab page'), findsNothing);

    // Same const Dormant widget, new controller. The fix rebuilds Dormant
    // through its inherited dependency and subscribes it to `second`.
    await tester.pumpWidget(host(second));
    expect(find.text('tab page'), findsOneWidget);

    second.index = 1;
    await tester.pump();
    expect(find.text('tab page'), findsNothing);

    await tester.pumpWidget(const SizedBox());
  });
}
