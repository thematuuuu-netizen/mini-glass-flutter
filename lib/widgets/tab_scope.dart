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
    // Depend on the scope, not just read it: Dormant subscribes to this
    // controller, so a replaced controller must rebuild it and move the
    // subscription. Index changes still notify only the ListenableBuilder;
    // this dependency fires only when the controller instance changes.
    final TabScope scope = context
        .dependOnInheritedWidgetOfExactType<TabScope>()!;
    return scope.controller;
  }

  @override
  bool updateShouldNotify(TabScope oldWidget) =>
      oldWidget.controller != controller;
}

/// The tabs' places, for pages that switch tabs.
abstract final class Tabs {
  static const int glass = 0;
  static const int buttons = 1;
  static const int controls = 2;
  static const int tabBar = 3;
  static const int bars = 4;
  static const int menus = 5;
  static const int date = 6;
  static const int sheets = 7;
  static const int settings = 8;
  static const int search = 9;
}
