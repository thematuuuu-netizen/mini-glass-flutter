// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:liquidum/liquidum.dart';

import '../debug/rebuild_counter.dart';
import '../design/tokens.dart';
import '../settings/app_settings.dart';
import '../widgets/art.dart';
import '../widgets/section_page.dart';
import '../widgets/tab_scope.dart';

/// The material: `Glass` (regular, clear, tinted, dark; the kit's sizes;
/// continuous corners; interactive; visible) and `GlassGroup` (glass that
/// melts together), floating over the app's background photo as the kit's
/// showcase's Glass tab floats it over its one backdrop
/// (example/lib/showcase/studio.dart).
///
/// ```text
/// compact (< 600pt)               regular (> 600pt, max 800pt)
/// Glass                    (i)    Glass                              (i)
/// MATERIALS                       MATERIALS          SIZES
/// (Regular)(Clear)(Tinted)(Dark)  (Reg)(Clear)(Tint)  [Sm|Md|Lg|XL]
/// SIZES                           (Dark)              (=====300=====)
/// [ Small | Medium | Large | XL ] CORNERS            GROUPS
/// (============300============)   [r12]  [r40]       (x)(o)(o)(o) ...
/// CORNERS                         PRESS              SHOW AND HIDE
/// [ r12 ]        [ r40 ]          [Press and drag]   (Hide) [Materializes]
/// GROUPS                          TUNED IN SETTINGS
/// (x)(o)(o)(o)  (O)(O)  (Me)(lt)  [This glass follows Settings  (Settings)]
/// PRESS / SHOW AND HIDE / TUNED IN SETTINGS, one under the other
/// ```
class GlassSection extends StatefulWidget {
  const GlassSection({super.key});

  @override
  State<GlassSection> createState() => _GlassSectionState();
}

class _GlassSectionState extends State<GlassSection> {
  bool _more = true;
  bool _shown = true;

  // Small, Medium, Large, Very Large: the heights of the kit's size
  // comparison (example/lib/native_glass.dart, `glassSets['sizes']`).
  static const List<double> _heights = <double>[30, 44, 62, 100];
  static const double _sizeWidth = 300;
  int _size = 2;

  @override
  Widget build(BuildContext context) {
    RebuildCounter.record(GlassSection);
    final AppTokens t = context.tokens;
    final Brightness system = MediaQuery.platformBrightnessOf(context);
    return SectionPage(
      title: 'Glass',
      actions: <GlassBarItem>[
        GlassBarItem(
          icon: CupertinoIcons.info,
          semanticLabel: 'About',
          onPressed: () => showGlassAlert(
            context: context,
            title: 'Liquid Glass',
            message:
                'Every piece of glass here is liquidum\'s, measured against '
                'UIKit on iOS 26.',
          ),
        ),
      ],
      itemBuilders: <WidgetBuilder>[
        (BuildContext context) => Columns(
          children: <Widget>[
            Block(
              caption: 'Materials',
              footer: 'Press any of them: glass swells and glows under a '
                  'finger.',
              framed: false,
              child: _Materials(system: system),
            ),
            Block(
              caption: 'Sizes',
              footer: 'Glass takes the size of what it holds: '
                  '${_sizeWidth.round()} × ${_heights[_size].round()}pt.',
              framed: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  // The kit's own size comparison: capsules 300pt wide,
                  // 30, 44, 62 and 100pt high. Glass does not animate a
                  // change of size, so neither does this.
                  GlassSegmentedControl<int>(
                    children: const <int, Widget>{
                      0: SegmentLabel('Small'),
                      1: SegmentLabel('Medium'),
                      2: SegmentLabel('Large'),
                      3: SegmentLabel('Very Large'),
                    },
                    groupValue: _size,
                    onValueChanged: (int i) => setState(() => _size = i),
                  ),
                  SizedBox(height: t.space16),
                  // The tallest size's room, always: what is below never
                  // moves when the size changes.
                  SizedBox(
                    height: _heights.last,
                    child: Center(
                      child: LayoutBuilder(
                        builder: (BuildContext context, BoxConstraints c) =>
                            Glass(
                              child: SizedBox(
                                width: c.maxWidth < _sizeWidth
                                    ? c.maxWidth
                                    : _sizeWidth,
                                height: _heights[_size],
                              ),
                            ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        (BuildContext context) => Columns(
          children: <Widget>[
            Block(
              caption: 'Corners',
              footer: 'Continuous corners, 12 and 40pt, as UIKit draws '
                  'them.',
              framed: false,
              child: Row(
                children: <Widget>[
                  // The same comparison's rounded rectangles: 120pt
                  // high, radius 12 and 40.
                  const Expanded(
                    child: Glass(radius: 12, child: SizedBox(height: 120)),
                  ),
                  SizedBox(width: t.space16),
                  const Expanded(
                    child: Glass(radius: 40, child: SizedBox(height: 120)),
                  ),
                ],
              ),
            ),
            Block(
              caption: 'Groups',
              footer: 'In a group, glass melts where it comes close, and '
                  'new glass grows out of its neighbours.',
              framed: false,
              child: _Groups(
                more: _more,
                onMore: () => setState(() => _more = !_more),
              ),
            ),
          ],
        ),
        (BuildContext context) => Columns(
          children: <Widget>[
            Block(
              caption: 'Press',
              framed: false,
              // Any glass can take a finger: it swells, glows and
              // stretches toward a drag.
              child: Glass(
                interactive: true,
                radius: 30,
                child: SizedBox(
                  height: 96,
                  child: Center(
                    child: Text(
                      'Press and drag',
                      style: TextStyle(
                        fontSize: t.body,
                        fontWeight: t.emphasis,
                        color: t.colors.label.resolveFrom(context),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Block(
              caption: 'Show and hide',
              framed: false,
              child: Row(
                children: <Widget>[
                  GlassButton(
                    label: _shown ? 'Hide' : 'Show',
                    onPressed: () => setState(() => _shown = !_shown),
                  ),
                  SizedBox(width: t.space16),
                  // Glass materializes and dematerializes.
                  Flexible(
                    child: Glass(
                      visible: _shown,
                      radius: t.radiusPhoto,
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: t.space24,
                          vertical: t.space16,
                        ),
                        child: GlassLabel(
                          'Materializes',
                          icon: CupertinoIcons.sparkles,
                          brightness: system,
                          wrap: true,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        (BuildContext context) => Block(
          caption: 'Tuned in Settings',
          child: Panel(child: _Tuned(settings: AppScope.of(context))),
        ),
      ],
    );
  }
}

/// Regular, clear, tinted and dark glass (the kit's README and showcase),
/// each taking a finger with the kit's own press (`interactive`).
///
/// Their look is the system's, set rather than read: over the background
/// photo, small glass left to itself would follow the luma behind it
/// (UIKit's switch: dark below 0.210, light only above 0.492) and could
/// flip between a bright and a dark part of the photo. Their labels take
/// the same look.
class _Materials extends StatelessWidget {
  const _Materials({required this.system});

  final Brightness system;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    return Wrap(
      spacing: t.space8,
      runSpacing: t.space8,
      children: <Widget>[
        Glass(
          interactive: true,
          brightness: system,
          child: Pill('Regular', brightness: system),
        ),
        Glass(
          interactive: true,
          brightness: system,
          style: GlassStyle.clear,
          child: Pill('Clear', brightness: system),
        ),
        Glass(
          interactive: true,
          brightness: system,
          tint: t.colors.orangeTint,
          child: Pill('Tinted', brightness: system),
        ),
        const Glass(
          interactive: true,
          brightness: Brightness.dark,
          child: Pill('Dark', brightness: Brightness.dark),
        ),
      ],
    );
  }
}

/// Three groups: one whose glass grows out of its button, a pair that
/// melts, and two labels melted together.
class _Groups extends StatelessWidget {
  const _Groups({required this.more, required this.onMore});

  final bool more;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final Brightness system = MediaQuery.platformBrightnessOf(context);
    final Color glyph = system == Brightness.dark
        ? t.colors.onDarkGlass
        : t.colors.onLightGlass;
    return Wrap(
      spacing: t.space24,
      runSpacing: t.space16,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        GlassGroup(
          spacing: 20,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              GlassButton(
                icon: more ? CupertinoIcons.xmark : CupertinoIcons.ellipsis,
                onPressed: onMore,
              ),
              for (final (IconData icon, String name)
                  in const <(IconData, String)>[
                    (CupertinoIcons.share, 'Share'),
                    (CupertinoIcons.bookmark, 'Bookmark'),
                    (CupertinoIcons.trash, 'Delete'),
                  ]) ...<Widget>[
                SizedBox(width: t.space4),
                // The kit's small button's size (34.33pt).
                Glass(
                  visible: more,
                  brightness: system,
                  child: SizedBox.square(
                    dimension: 34.33,
                    child: more
                        ? Icon(
                            icon,
                            size: 18,
                            color: glyph,
                            semanticLabel: name,
                          )
                        : null,
                  ),
                ),
              ],
            ],
          ),
        ),
        // The kit's showcase pair (studio.dart): 48 and 60pt, 4pt apart.
        const GlassGroup(
          spacing: 24,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Glass(child: SizedBox.square(dimension: 48)),
              SizedBox(width: 4),
              Glass(child: SizedBox.square(dimension: 60)),
            ],
          ),
        ),
        GlassGroup(
          spacing: 16,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Glass(
                brightness: system,
                child: Pill('Melted', brightness: system),
              ),
              const SizedBox(width: 2),
              Glass(
                brightness: system,
                child: Pill('together', brightness: system),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The glass Settings tunes, saying how it is tuned, with the way there.
class _Tuned extends StatelessWidget {
  const _Tuned({required this.settings});

  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final AppSettings s = settings;
    final String style = switch (s.glassStyle) {
      GlassStyle.regular => 'Regular',
      GlassStyle.clear => 'Clear',
    };
    final String look = switch (s.glassBrightness) {
      null => 'adapts to what is behind it',
      Brightness.light => 'light',
      Brightness.dark => 'dark',
    };
    final String tint = s.glassTint == null ? 'no tint' : 'tinted';
    final String press = s.glassInteractive ? 'takes a finger' : 'still';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        PanelTitle(
          'This glass follows Settings',
          subtitle: '$style, $tint, $look, $press.',
        ),
        SizedBox(height: t.space12),
        GlassButton(
          label: 'Open Settings',
          icon: CupertinoIcons.slider_horizontal_3,
          onPressed: () => TabScope.of(context).index = Tabs.settings,
        ),
      ],
    );
  }
}
