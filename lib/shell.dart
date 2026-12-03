// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:liquidum/liquidum.dart';
// The kit's own optical-stage switches (its comparison harness's hooks):
// the closest the kit comes to tuning the glass's optics. See Settings.
import 'package:liquidum/liquidum_debug.dart'
    show GlassTabBarDebug, GlassTabBarDebugOptions;

import 'gradient/gradient.dart';
import 'sections/bars_section.dart';
import 'sections/buttons_section.dart';
import 'sections/controls_section.dart';
import 'sections/date_section.dart';
import 'sections/glass_section.dart';
import 'sections/menus_section.dart';
import 'sections/search_section.dart';
import 'sections/settings_section.dart';
import 'sections/sheets_section.dart';
import 'sections/tab_bar_section.dart';
import 'settings/app_settings.dart';
import 'widgets/dormant.dart';
import 'widgets/now_playing.dart';
import 'widgets/tab_scope.dart';
import 'widgets/two_row_tab_scaffold.dart';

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

/// The app's sections, one per tab of the kit's `GlassTabScaffold`, and a
/// search tab. The bar takes its colors, appearance and extras from the
/// Settings section, as the kit's playground does.
class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  final GlassTabController _tabs = GlassTabController();
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _tabs.dispose();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppSettings s = AppScope.of(context);
    String? badge(String text) => s.badges ? text : null;
    final List<_Section> sections = <_Section>[
      const _Section(
        icon: CupertinoIcons.circle_grid_hex_fill,
        label: 'Glass',
        page: Dormant(tab: Tabs.glass, child: GlassSection()),
      ),
      const _Section(
        icon: CupertinoIcons.capsule_fill,
        label: 'Buttons',
        page: Dormant(tab: Tabs.buttons, child: ButtonsSection()),
      ),
      const _Section(
        icon: CupertinoIcons.slider_horizontal_3,
        label: 'Controls',
        page: Dormant(tab: Tabs.controls, child: ControlsSection()),
      ),
      _Section(
        icon: CupertinoIcons.rectangle_split_3x1,
        selectedIcon: CupertinoIcons.rectangle_split_3x1_fill,
        label: 'Tab Bar',
        badge: badge('New'),
        page: const Dormant(tab: Tabs.tabBar, child: TabBarSection()),
      ),
      const _Section(
        icon: CupertinoIcons.macwindow,
        label: 'Bars',
        page: Dormant(tab: Tabs.bars, child: BarsSection()),
      ),
      _Section(
        icon: CupertinoIcons.ellipsis_circle_fill,
        label: 'Menus',
        badge: badge('3'),
        page: const Dormant(tab: Tabs.menus, child: MenusSection()),
      ),
      const _Section(
        icon: CupertinoIcons.calendar,
        label: 'Date',
        page: Dormant(tab: Tabs.date, child: DateSection()),
      ),
      const _Section(
        icon: CupertinoIcons.rectangle_stack_fill,
        label: 'Sheets',
        page: Dormant(tab: Tabs.sheets, child: SheetsSection()),
      ),
      const _Section(
        icon: CupertinoIcons.gear_alt,
        selectedIcon: CupertinoIcons.gear_alt_fill,
        label: 'Settings',
        page: Dormant(tab: Tabs.settings, child: SettingsSection()),
      ),
    ];
    final Widget searchPage = Dormant(
      tab: Tabs.search,
      child: SearchSection(query: _search),
    );
    final TextStyle? labelStyle = s.boldLabels
        ? const TextStyle(fontWeight: FontWeight.w700)
        : null;
    final Widget? accessory = s.accessory ? const NowPlaying() : null;

    // Landscape: the kit's scaffold, every tab in its one bar, as the kit
    // shows it. Portrait: nine tabs do not fit one row of a phone's width
    // (the labels run together), and the kit has no two-row bar: the tabs
    // go in two rows of the kit's bar (`TwoRowTabScaffold`), the badges as
    // dots.
    final bool portrait =
        MediaQuery.orientationOf(context) == Orientation.portrait;
    final Widget host = portrait
        ? TwoRowTabScaffold(
            controller: _tabs,
            topRow: 5,
            items: <GlassTabItem>[
              for (final _Section t in sections)
                GlassTabItem(
                  icon: Icon(t.icon),
                  selectedIcon: t.selectedIcon == null
                      ? null
                      : Icon(t.selectedIcon),
                  label: t.label,
                ),
            ],
            pages: <Widget>[
              for (final _Section t in sections) t.page,
              searchPage,
            ],
            dots: <int>{
              for (var i = 0; i < sections.length; i++)
                if (sections[i].badge != null) i,
            },
            searchController: _search,
            searchPlaceholder: 'Widgets, sections',
            selectedColor: s.selectedColor,
            unselectedColor: s.unselectedColor,
            badgeColor: s.badgeColor,
            glassColor: s.glassColor,
            indicatorColor: s.indicatorColor,
            lensColor: s.lensColor,
            brightness: s.barBrightness,
            adaptive: s.barAdaptive,
            accessory: accessory,
            minimizeOnScroll: s.minimizeOnScroll,
            reduceTransparency: s.reduceTransparency,
            backgroundColor: s.pageBackground(
              CupertinoTheme.of(context).scaffoldBackgroundColor,
            ),
            barMargin: s.barMargin,
            barPadding: s.barPadding,
            labelStyle: labelStyle,
          )
        : GlassTabScaffold(
            controller: _tabs,
            selectedColor: s.selectedColor,
            unselectedColor: s.unselectedColor,
            badgeColor: s.badgeColor,
            glassColor: s.glassColor,
            indicatorColor: s.indicatorColor,
            lensColor: s.lensColor,
            brightness: s.barBrightness,
            adaptive: s.barAdaptive,
            accessory: accessory,
            minimizeOnScroll: s.minimizeOnScroll,
            reduceTransparency: s.reduceTransparency,
            // Clear over the gradient layer below; the kit's default
            // without it.
            backgroundColor: s.pageBackground(
              CupertinoTheme.of(context).scaffoldBackgroundColor,
            ),
            barMargin: s.barMargin == null
                ? null
                : EdgeInsets.all(s.barMargin!),
            barPadding: s.barPadding == null
                ? null
                : EdgeInsets.all(s.barPadding!),
            labelStyle: labelStyle,
            tabs: <GlassTab>[
              for (final _Section t in sections)
                GlassTab(
                  icon: t.icon,
                  selectedIcon: t.selectedIcon,
                  label: t.label,
                  badge: t.badge,
                  page: t.page,
                ),
              GlassTab.search(
                controller: _search,
                placeholder: 'Widgets, sections',
                page: searchPage,
              ),
            ],
          );
    final Widget scaffold = TabScope(
      controller: _tabs,
      child: GlassTabBarDebug(
        options: GlassTabBarDebugOptions(optics: s.optics),
        child: host,
      ),
    );
    // The gradient: one background layer under everything (pages, glass,
    // bars), drawn once, never inside a page or a glass's backdrop. Off
    // (Settings), nothing is drawn there and the pages take the kit's
    // default background.
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        if (s.gradient)
          AnimatedGradient(palette: s.palette)
        else
          const SizedBox.shrink(),
        scaffold,
      ],
    );
  }
}

/// One section's tab: as a kit `GlassTab` (landscape) or `GlassTabItem`
/// (portrait).
class _Section {
  const _Section({
    required this.icon,
    this.selectedIcon,
    required this.label,
    this.badge,
    required this.page,
  });

  final IconData icon;
  final IconData? selectedIcon;
  final String label;
  final String? badge;
  final Widget page;
}
