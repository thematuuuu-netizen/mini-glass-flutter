// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:liquidum/liquidum.dart';

import '../debug/rebuild_counter.dart';
import '../design/tokens.dart';
import '../settings/app_settings.dart';
import '../widgets/now_playing.dart';
import '../widgets/section_page.dart';
import '../widgets/tab_scope.dart';

/// The tab bar. The app itself runs on the kit's `GlassTabScaffold` (each
/// tab keeps its page and its own navigator; tap the selected tab again to
/// return to its first page; a search tab at the end). This section shows
/// `GlassTabBar`, the bar on its own, styled as the kit's README does,
/// each floating over the app's background photo as the app's own bar
/// does, and switches the app's bar's extras.
///
/// ```text
/// compact                           regular
/// Tab Bar                           Tab Bar
/// THREE TABS                        THREE TABS          COLOURS
///      ( Home | New | Radio )       ( Home|New|Radio )  (Home|Search|...)
/// COLOURS                           PAINTED GLASS       SEARCH, ACCESSORY
/// ( Home | Search | Alerts | Me )   ( Home|New|Radio )  [now playing]
/// PAINTED GLASS / SEARCH, ACCESSORY                     ( Home|..|(Q) )
/// THE APP'S BAR                     THE APP'S BAR
/// [Bottom accessory        (on)]    [Bottom accessory              (on)]
/// [...                         ]    [More in Settings                 >]
/// SCROLL TO MINIMIZE: Row 1 .. 30
/// ```
class TabBarSection extends StatefulWidget {
  const TabBarSection({super.key});

  @override
  State<TabBarSection> createState() => _TabBarSectionState();
}

class _TabBarSectionState extends State<TabBarSection> {
  final ValueNotifier<int> _plain = ValueNotifier<int>(0);
  final ValueNotifier<int> _colors = ValueNotifier<int>(1);
  final ValueNotifier<int> _brand = ValueNotifier<int>(0);
  final ValueNotifier<(int, bool)> _extras = ValueNotifier<(int, bool)>((
    0,
    false,
  ));
  final TextEditingController _query = TextEditingController();

  @override
  void dispose() {
    _plain.dispose();
    _colors.dispose();
    _brand.dispose();
    _extras.dispose();
    _query.dispose();
    super.dispose();
  }

  static const List<GlassTabItem> _three = <GlassTabItem>[
    GlassTabItem(
      icon: Icon(CupertinoIcons.house),
      selectedIcon: Icon(CupertinoIcons.house_fill),
      label: 'Home',
    ),
    GlassTabItem(
      icon: Icon(CupertinoIcons.square_grid_2x2),
      selectedIcon: Icon(CupertinoIcons.square_grid_2x2_fill),
      label: 'New',
      badge: '3',
    ),
    GlassTabItem(
      icon: Icon(CupertinoIcons.dot_radiowaves_left_right),
      label: 'Radio',
    ),
  ];

  static const List<GlassTabItem> _four = <GlassTabItem>[
    GlassTabItem(
      icon: Icon(CupertinoIcons.house),
      selectedIcon: Icon(CupertinoIcons.house_fill),
      label: 'Home',
    ),
    GlassTabItem(icon: Icon(CupertinoIcons.search), label: 'Search'),
    GlassTabItem(
      icon: Icon(CupertinoIcons.bell),
      selectedIcon: Icon(CupertinoIcons.bell_fill),
      label: 'Alerts',
      badge: '3',
    ),
    GlassTabItem(
      icon: Icon(CupertinoIcons.person_crop_circle),
      selectedIcon: Icon(CupertinoIcons.person_crop_circle_fill),
      label: 'Profile',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    RebuildCounter.record(TabBarSection);
    final AppTokens t = context.tokens;
    final AppColors c = t.colors;
    return SectionPage(
      title: 'Tab Bar',
      slots: <SectionSlot>[
        SectionSlot.pair(
          (BuildContext context) => Block(
            caption: 'Three tabs',
            footer: 'UIKit\u2019s look: up to three tabs, the bar hugs '
                'them.',
            framed: false,
            child: Center(
              child: ValueListenableBuilder<int>(
                valueListenable: _plain,
                builder: (BuildContext context, int plain, _) => GlassTabBar(
                  items: _three,
                  selectedIndex: plain,
                  onSelected: (int i) => _plain.value = i,
                ),
              ),
            ),
          ),
          // The README's "Glass colors, at rest and in motion".
          (BuildContext context) => Block(
            caption: 'Colours',
            footer: 'The indicator\u2019s colour at rest, the lens\u2019s '
                'while it moves.',
            framed: false,
            child: ValueListenableBuilder<int>(
              valueListenable: _colors,
              builder: (BuildContext context, int colors, _) => GlassTabBar(
                items: _four,
                selectedIndex: colors,
                onSelected: (int i) => _colors.value = i,
                selectedColor: CupertinoColors.systemIndigo,
                indicatorColor: c.demoIndicator,
                lensColor: c.demoLens,
              ),
            ),
          ),
        ),
        SectionSlot.pair(
          // The README's "Decorations: gradients and shadows".
          (BuildContext context) => Block(
            caption: 'Painted glass',
            footer: 'A painted bar with a shadow, and a gradient '
                'selection.',
            framed: false,
            child: Center(
              child: ValueListenableBuilder<int>(
                valueListenable: _brand,
                builder: (BuildContext context, int brand, _) => GlassTabBar(
                  items: _three,
                  selectedIndex: brand,
                  onSelected: (int i) => _brand.value = i,
                  brightness: Brightness.dark,
                  adaptive: false,
                  padding: EdgeInsets.all(t.space8),
                  glass: GlassDecoration(
                    color: c.demoTile,
                    fill: GlassFill.paint,
                    shadows: <BoxShadow>[
                      BoxShadow(
                        color: c.demoShadow,
                        offset: Offset(0, t.space4),
                        blurRadius: t.space16,
                      ),
                    ],
                  ),
                  indicator: GlassDecoration(
                    gradient: LinearGradient(
                      colors: <Color>[c.indigo, c.purple],
                    ),
                    fill: GlassFill.paint,
                  ),
                ),
              ),
            ),
          ),
          (BuildContext context) => Block(
            caption: 'Search, accessory, minimized',
            footer: 'Minimized, the bar shrinks to its selected tab: tap '
                'it to expand.',
            framed: false,
            child: ValueListenableBuilder<(int, bool)>(
              valueListenable: _extras,
              builder:
                  (BuildContext context, (int, bool) state, Widget? _) {
                    final (int extras, bool minimized) = state;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        GlassTabBar(
                          items: _three,
                          selectedIndex: extras,
                          onSelected: (int i) => _extras.value = (i, false),
                          search: const GlassTabItem(
                            icon: Icon(CupertinoIcons.search),
                            label: 'Search',
                          ),
                          searchController: _query,
                          accessory: const NowPlaying(),
                          minimized: minimized,
                          onExpand: () => _extras.value = (extras, false),
                        ),
                        SizedBox(height: t.space16),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: GlassButton(
                            label: minimized ? 'Expand' : 'Minimize',
                            icon:
                                CupertinoIcons.arrow_down_right_arrow_up_left,
                            onPressed: () =>
                                _extras.value = (extras, !minimized),
                          ),
                        ),
                      ],
                    );
                  },
            ),
          ),
        ),
        // Settings rows: a plain grouped list, as the kit's showcase's
        // (example/lib/showcase/plan.dart, `_Group`).
        SectionSlot.single((BuildContext context) {
          final AppSettings s = AppScope.of(context);
          return Block(
            caption: 'The app\u2019s bar',
            child: Group(
              children: <Widget>[
                SwitchRow(
                  label: 'Bottom accessory',
                  detail: 'A glass capsule above the bar',
                  value: s.accessory,
                  onChanged: (bool v) => s.accessory = v,
                ),
                SwitchRow(
                  label: 'Minimize on scroll',
                  detail: 'Scroll the rows below down',
                  value: s.minimizeOnScroll,
                  onChanged: (bool v) => s.minimizeOnScroll = v,
                ),
                SwitchRow(
                  label: 'Badges',
                  detail: 'A count or a short word on a tab',
                  value: s.badges,
                  onChanged: (bool v) => s.badges = v,
                ),
                SwitchRow(
                  label: 'Adapts to what is behind it',
                  detail: 'Light over light content, dark over dark',
                  value: s.barAdaptive,
                  onChanged: (bool v) => s.barAdaptive = v,
                ),
                GroupRow(
                  label: 'More in Settings',
                  subtitle: 'Colours, light and dark, Reduce Transparency',
                  trailing: Icon(
                    CupertinoIcons.chevron_forward,
                    size: t.iconSmall,
                    color: c.secondaryLabel.resolveFrom(context),
                  ),
                  onTap: () => TabScope.of(context).index = Tabs.settings,
                ),
              ],
            ),
          );
        }),
        // Rows to scroll under the bar (the kit's features.dart): plain,
        // moved as the list scrolls, not repainted.
        SectionSlot.single(
          (BuildContext context) => Block(
            caption: 'Scroll to minimize',
            plain: true,
            child: Group(
              children: <Widget>[
                for (var i = 0; i < 30; i++) GroupRow(label: 'Row ${i + 1}'),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
