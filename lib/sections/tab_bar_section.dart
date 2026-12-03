// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:liquidum/liquidum.dart';

import '../settings/app_settings.dart';
import '../widgets/art.dart';
import '../widgets/now_playing.dart';
import '../widgets/section_page.dart';

/// Part 5 — the tab bar. The app itself runs on the kit's
/// `GlassTabScaffold` (each tab keeps its page and its own navigator; tap
/// the selected tab again to return to its first page; a search tab at the
/// end). This section shows `GlassTabBar`, the bar on its own, styled as
/// the kit's README does, and switches the app's bar's extras.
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
    GlassTabItem(icon: Icon(CupertinoIcons.house_fill), label: 'Home'),
    GlassTabItem(
      icon: Icon(CupertinoIcons.square_grid_2x2_fill),
      label: 'New',
      badge: '3',
    ),
    GlassTabItem(
      icon: Icon(CupertinoIcons.dot_radiowaves_left_right),
      label: 'Radio',
    ),
  ];

  static const List<GlassTabItem> _four = <GlassTabItem>[
    GlassTabItem(icon: Icon(CupertinoIcons.house_fill), label: 'Home'),
    GlassTabItem(icon: Icon(CupertinoIcons.search), label: 'Search'),
    GlassTabItem(
      icon: Icon(CupertinoIcons.bell_fill),
      label: 'Alerts',
      badge: '3',
    ),
    GlassTabItem(
      icon: Icon(CupertinoIcons.person_crop_circle_fill),
      label: 'Profile',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final AppSettings s = AppScope.of(context);
    return SectionPage(
      title: 'Tab Bar',
      children: <Widget>[
        const Caption('GlassTabBar · the bar on its own'),
        Columns(
          children: <Widget>[
            _BarStage(
              photo: 'golden_gate',
              caption: 'UIKit\u2019s look: three tabs hug their width',
              child: GlassTabBar(
                items: _three,
                selectedIndex: _plain,
                onSelected: (int i) => setState(() => _plain = i),
              ),
            ),
            // The README's "Glass colors, at rest and in motion".
            _BarStage(
              photo: 'yosemite',
              caption: 'indicatorColor at rest, lensColor while moving',
              child: GlassTabBar(
                items: _four,
                selectedIndex: _colors,
                onSelected: (int i) => setState(() => _colors = i),
                selectedColor: CupertinoColors.systemIndigo,
                indicatorColor: const Color(0x4D5E5CE6),
                lensColor: const Color(0x99FF2D55),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Columns(
          children: <Widget>[
            // The README's "Decorations: gradients and shadows".
            _BarStage(
              photo: 'aurora',
              caption: 'GlassDecoration: painted glass, a gradient selection',
              child: GlassTabBar(
                items: _three,
                selectedIndex: _brand,
                onSelected: (int i) => setState(() => _brand = i),
                brightness: Brightness.dark,
                adaptive: false,
                padding: const EdgeInsets.all(8),
                glass: const GlassDecoration(
                  color: Color(0xC21C1C24),
                  fill: GlassFill.paint,
                  shadows: <BoxShadow>[
                    BoxShadow(
                      color: Color(0x33000000),
                      offset: Offset(0, 4),
                      blurRadius: 16,
                    ),
                  ],
                ),
                indicator: const GlassDecoration(
                  gradient: LinearGradient(
                    colors: <Color>[Color(0xFF5E5CE6), Color(0xFFBF5AF2)],
                  ),
                  fill: GlassFill.paint,
                ),
              ),
            ),
            _BarStage(
              photo: 'skye',
              caption: 'Search tab, accessory, minimized (tap it to expand)',
              height: 220,
              child: GlassTabBar(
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
            ),
          ],
        ),
        const SizedBox(height: 12),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: GlassButton(
            label: _minimized ? 'Expand the bar' : 'Minimize the bar',
            icon: CupertinoIcons.arrow_down_right_arrow_up_left,
            onPressed: () => setState(() => _minimized = !_minimized),
          ),
        ),
        const Caption('The app\u2019s bar · GlassTabScaffold'),
        Stage(
          photo: 'wanaka',
          height: 250,
          alignment: Alignment.topCenter,
          child: Panel(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                _Toggle(
                  label: 'Bottom accessory',
                  detail: 'a glass capsule above the bar',
                  value: s.accessory,
                  onChanged: (bool v) => s.accessory = v,
                ),
                _Toggle(
                  label: 'Minimize on scroll',
                  detail: 'scroll the list below down',
                  value: s.minimizeOnScroll,
                  onChanged: (bool v) => s.minimizeOnScroll = v,
                ),
                _Toggle(
                  label: 'Badges',
                  detail: 'a count or short word on a tab',
                  value: s.badges,
                  onChanged: (bool v) => s.badges = v,
                ),
                _Toggle(
                  label: 'Adapts to the content behind it',
                  detail: 'adaptive',
                  value: s.barAdaptive,
                  onChanged: (bool v) => s.barAdaptive = v,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Glass(
          child: Pill(
            'Colors, light and dark, Reduce Transparency and the rest: '
            'Settings',
            icon: CupertinoIcons.gear_solid,
            wrap: true,
          ),
        ),
        const Caption('Scroll down: the bar minimizes (when on)'),
        for (var i = 0; i < 30; i++) _Row(i),
      ],
    );
  }
}

/// A photo with a bar floating at its bottom, 21pt in (UIKit's margin),
/// and a caption at its top.
class _BarStage extends StatelessWidget {
  const _BarStage({
    required this.photo,
    required this.caption,
    required this.child,
    this.height = 160,
  });

  final String photo;
  final String caption;
  final Widget child;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Stack(
        children: <Widget>[
          Positioned.fill(child: Photo(photo, radius: 28)),
          Positioned(
            left: 16,
            top: 14,
            right: 16,
            child: Text(
              caption,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFFFFFFFF),
                shadows: <Shadow>[
                  Shadow(color: Color(0x99000000), blurRadius: 8),
                ],
              ),
            ),
          ),
          Positioned(
            left: 21,
            right: 21,
            bottom: 21,
            // Centered: with up to three tabs the bar hugs them.
            child: Center(child: child),
          ),
        ],
      ),
    );
  }
}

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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: <Widget>[
          Expanded(child: TitleText(label, detail)),
          GlassSwitch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

/// A row of a long list, to scroll under the bar (the kit's features.dart).
class _Row extends StatelessWidget {
  const _Row(this.i);

  final int i;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      alignment: AlignmentDirectional.centerStart,
      decoration: ShapeDecoration(
        color: i % 3 == 0
            ? HSVColor.fromAHSV(1, (i * 47 % 360).toDouble(), 0.5, 0.95)
                  .toColor()
            : const Color(0xF2FFFFFF),
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      child: Text(
        'Row ${i + 1}',
        style: const TextStyle(fontSize: 17, color: Color(0xFF000000)),
      ),
    );
  }
}
