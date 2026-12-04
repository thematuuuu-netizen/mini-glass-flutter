// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:liquidum/liquidum.dart';

import '../design/tokens.dart';
import '../settings/app_settings.dart';
import '../shell.dart';
import '../widgets/now_playing.dart';
import '../widgets/section_page.dart';
import '../widgets/tab_scope.dart';

/// The tab bar. The app itself runs on the kit's `GlassTabScaffold` (each
/// tab keeps its page and its own navigator; tap the selected tab again to
/// return to its first page; a search tab at the end). This section shows
/// `GlassTabBar`, the bar on its own, styled as the kit's README does,
/// each floating over the app's gradient as the app's own bar does, and
/// switches the app's bar's extras.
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
  int _plain = 0;
  int _colors = 1;
  int _brand = 0;
  int _extras = 0;
  bool _minimized = false;
  final TextEditingController _query = TextEditingController();

  @override
  void dispose() {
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
    final AppTokens t = context.tokens;
    final AppSettings s = AppScope.of(context);
    final AppColors c = t.colors;
    return SectionPage(
      title: 'Tab Bar',
      children: <Widget>[
        Columns(
          children: <Widget>[
            Block(
              caption: 'Three tabs',
              footer: 'UIKit\u2019s look: up to three tabs, the bar hugs '
                  'them.',
              framed: false,
              child: Center(
                child: GlassTabBar(
                  items: _three,
                  selectedIndex: _plain,
                  onSelected: (int i) => setState(() => _plain = i),
                ),
              ),
            ),
            // The README's "Glass colors, at rest and in motion".
            Block(
              caption: 'Colours',
              footer: 'The indicator\u2019s colour at rest, the lens\u2019s '
                  'while it moves.',
              framed: false,
              child: GlassTabBar(
                items: _four,
                selectedIndex: _colors,
                onSelected: (int i) => setState(() => _colors = i),
                selectedColor: CupertinoColors.systemIndigo,
                indicatorColor: c.demoIndicator,
                lensColor: c.demoLens,
              ),
            ),
          ],
        ),
        Columns(
          children: <Widget>[
            // The README's "Decorations: gradients and shadows".
            Block(
              caption: 'Painted glass',
              footer: 'A painted bar with a shadow, and a gradient '
                  'selection.',
              framed: false,
              child: Center(
                child: GlassTabBar(
                  items: _three,
                  selectedIndex: _brand,
                  onSelected: (int i) => setState(() => _brand = i),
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
            Block(
              caption: 'Search, accessory, minimized',
              footer: 'Minimized, the bar shrinks to its selected tab: tap '
                  'it to expand.',
              framed: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  GlassTabBar(
                    items: _three,
                    selectedIndex: _extras,
                    onSelected: (int i) => setState(() {
                      _extras = i;
                      _minimized = false;
                    }),
                    search: const GlassTabItem(
                      icon: Icon(CupertinoIcons.search),
                      label: 'Search',
                    ),
                    searchController: _query,
                    accessory: const NowPlaying(),
                    minimized: _minimized,
                    onExpand: () => setState(() => _minimized = false),
                  ),
                  SizedBox(height: t.space16),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: GlassButton(
                      label: _minimized ? 'Expand' : 'Minimize',
                      icon: CupertinoIcons.arrow_down_right_arrow_up_left,
                      onPressed: () =>
                          setState(() => _minimized = !_minimized),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        // Settings rows: a plain grouped list, as the kit's showcase's
        // (example/lib/showcase/plan.dart, `_Group`).
        Block(
          caption: 'The app\u2019s bar',
          child: Group(
            children: <Widget>[
              _Toggle(
                label: 'Bottom accessory',
                detail: 'A glass capsule above the bar',
                value: s.accessory,
                onChanged: (bool v) => s.accessory = v,
              ),
              _Toggle(
                label: 'Minimize on scroll',
                detail: 'Scroll the rows below down',
                value: s.minimizeOnScroll,
                onChanged: (bool v) => s.minimizeOnScroll = v,
              ),
              _Toggle(
                label: 'Badges',
                detail: 'A count or a short word on a tab',
                value: s.badges,
                onChanged: (bool v) => s.badges = v,
              ),
              _Toggle(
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
        ),
        // Rows to scroll under the bar (the kit's features.dart): plain,
        // moved as the list scrolls, not repainted.
        Block(
          caption: 'Scroll to minimize',
          plain: true,
          child: Group(
            children: <Widget>[
              for (var i = 0; i < 30; i++) GroupRow(label: 'Row ${i + 1}'),
            ],
          ),
        ),
      ],
    );
  }
}

/// A switch row of a grouped list.
class _Toggle extends StatelessWidget {
  const _Toggle({
    required this.label,
    required this.detail,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String detail;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return GroupRow(
      label: label,
      subtitle: detail,
      trailing: GlassSwitch(value: value, onChanged: onChanged),
    );
  }
}
