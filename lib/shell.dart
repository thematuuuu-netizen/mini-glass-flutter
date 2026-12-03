// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:liquidum/liquidum.dart';

import 'sections/buttons_section.dart';
import 'sections/controls_section.dart';
import 'sections/glass_section.dart';
import 'settings/app_settings.dart';

/// The tabs' places, for pages that switch tabs.
abstract final class Tabs {
  static const int glass = 0;
  static const int buttons = 1;
  static const int controls = 2;
  static const int settings = 8;
}

/// The app's sections, one per tab of the kit's `GlassTabScaffold`.
class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  final GlassTabController _tabs = GlassTabController();

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppSettings s = AppScope.of(context);
    return GlassTabScaffold(
      controller: _tabs,
      backgroundColor: s.palette.base.first,
      tabs: const <GlassTab>[
        GlassTab(
          icon: CupertinoIcons.circle_grid_hex_fill,
          label: 'Glass',
          page: GlassSection(),
        ),
        GlassTab(
          icon: CupertinoIcons.capsule_fill,
          label: 'Buttons',
          page: ButtonsSection(),
        ),
        GlassTab(
          icon: CupertinoIcons.slider_horizontal_3,
          label: 'Controls',
          page: ControlsSection(),
        ),
      ],
    );
  }
}
