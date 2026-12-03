import 'package:flutter/widgets.dart';
import 'package:liquidum/liquidum.dart';

/// The app's selected tab, under either tab host: the kit's
/// `GlassTabScaffold` (landscape) or [TwoRowTabScaffold] (portrait). Both
/// share one `GlassTabController`, so a turn of the phone keeps the tab.
class TabScope extends InheritedWidget {
  const TabScope({super.key, required this.controller, required super.child});

  final GlassTabController controller;

  /// The closest scope's controller.
  static GlassTabController of(BuildContext context) {
    final TabScope? scope = context
        .getInheritedWidgetOfExactType<TabScope>();
    assert(scope != null, 'No TabScope above this context.');
    return scope!.controller;
  }

  @override
  bool updateShouldNotify(TabScope oldWidget) =>
      oldWidget.controller != controller;
}
