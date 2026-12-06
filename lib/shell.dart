// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:liquidum/liquidum.dart';
// The kit's own optical-stage switches (its comparison harness's hooks):
// the closest the kit comes to tuning the glass's optics. See Settings.
import 'package:liquidum/liquidum_debug.dart'
    show GlassTabBarDebug, GlassTabBarDebugOptions;

import 'debug/rebuild_counter.dart';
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
import 'widgets/art.dart';
import 'widgets/backdrop_keep_alive.dart';
import 'widgets/dormant.dart';
import 'widgets/now_playing.dart';
import 'widgets/tab_scope.dart';
import 'widgets/two_row_tab_scaffold.dart';

/// The app's sections, one per tab of the kit's `GlassTabScaffold`, and a
/// search tab. The bar takes its colors, appearance and extras from the
/// Settings section, as the kit's playground does.
class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  static const List<IconData> _iconData = <IconData>[
    CupertinoIcons.circle_grid_hex_fill,
    CupertinoIcons.capsule_fill,
    CupertinoIcons.slider_horizontal_3,
    CupertinoIcons.rectangle_split_3x1,
    CupertinoIcons.macwindow,
    CupertinoIcons.ellipsis_circle_fill,
    CupertinoIcons.calendar,
    CupertinoIcons.rectangle_stack_fill,
    CupertinoIcons.gear_alt,
  ];
  static const List<IconData?> _selectedIconData = <IconData?>[
    null,
    null,
    null,
    CupertinoIcons.rectangle_split_3x1_fill,
    null,
    null,
    null,
    null,
    CupertinoIcons.gear_alt_fill,
  ];

  final GlassTabController _tabs = GlassTabController();
  final TextEditingController _search = TextEditingController();

  // The tab icons do not depend on settings or on the selected tab. Keeping
  // the same Icon instances across Shell builds lets Flutter skip them by
  // identity; a tab switch must never rebuild these nine widgets.
  late final List<Icon> _icons;
  late final List<Icon?> _selectedIcons;

  @override
  void initState() {
    super.initState();
    _icons = List<Icon>.generate(_iconData.length, (int i) {
      final IconData data = _iconData[i];
      return Icon(data, key: ValueKey<String>('tab-icon-$i'));
    });
    _selectedIcons = List<Icon?>.generate(_selectedIconData.length, (int i) {
      final IconData? data = _selectedIconData[i];
      return data == null
          ? null
          : Icon(data, key: ValueKey<String>('tab-selected-icon-$i'));
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    RebuildCounter.record(Shell);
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
              for (var i = 0; i < sections.length; i++)
                GlassTabItem(
                  icon: _icons[i],
                  selectedIcon: _selectedIcons[i],
                  label: sections[i].label,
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
        : SafeGlassTabScaffold(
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
            // Clear, so the background photo below shows through.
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
    // The background photo: one static layer under everything (pages,
    // glass, bars), drawn once, never inside a page or a glass's backdrop
    // (what glass reads its look from) — the showcase lays its photo the
    // same way (`example/lib/showcase/home.dart`, `Positioned.fill` over
    // the page's content). Round 8, Phase B: this replaces the animated
    // gradient (user order 2026-12-04).
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        // The photo is static and expensive to raster. Keep its layer when
        // the scaffold above it repaints for a tab switch; this is one
        // deliberate boundary, not a blanket wrap of the page tree.
        const RepaintBoundary(child: Photo(backgroundPhotoName)),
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
