// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:liquidum/liquidum.dart';

import '../settings/app_settings.dart';
import '../shell.dart';
import '../widgets/art.dart';
import '../widgets/section_page.dart';
import '../widgets/tab_scope.dart';

/// Part 2 — the material: `Glass` (regular, clear, tinted, dark; capsules
/// and continuous corners; the kit's sizes, one at a time; interactive;
/// visible) and `GlassGroup` (glass that melts together), over photos, text
/// and the gradient. Usage as in the kit's README and its showcase's Glass tab
/// (example/lib/showcase/studio.dart).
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
  int _size = 2;

  @override
  Widget build(BuildContext context) {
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
      children: <Widget>[
        const Caption('Material · over a photo and over text'),
        const Columns(
          children: <Widget>[
            Stage(photo: 'jellyfish', height: 190, child: _Materials()),
            _OverText(child: _Materials()),
          ],
        ),
        const Caption('Sizes · one at a time'),
        // The kit's own size comparison (example/lib/native_glass.dart,
        // `glassSets['sizes']`; doc/comparison/glass-widgets/stage1):
        // capsules 300pt wide, 30, 44, 62 and 100pt high, each with the
        // inputs UIKit gives its size. Glass takes its child's size and
        // does not animate a change of size, so neither does this.
        SizedBox(
          width: double.infinity,
          child: GlassSegmentedControl<int>(
            children: const <int, Widget>{
              0: SegmentLabel('Small'),
              1: SegmentLabel('Medium'),
              2: SegmentLabel('Large'),
              3: SegmentLabel('Very Large'),
            },
            groupValue: _size,
            onValueChanged: (int i) => setState(() => _size = i),
          ),
        ),
        const SizedBox(height: 16),
        Stage(
          photo: 'lisbon',
          height: 140,
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints c) => Glass(
              child: SizedBox(
                width: c.maxWidth < 300 ? c.maxWidth : 300,
                height: _heights[_size],
              ),
            ),
          ),
        ),
        const Caption('Continuous corners'),
        const Stage(
          photo: 'lisbon',
          height: 152,
          child: Row(
            children: <Widget>[
              // The same comparison's rounded rectangles: 120pt high,
              // radius 12 and 40.
              Expanded(
                child: Glass(radius: 12, child: SizedBox(height: 120)),
              ),
              SizedBox(width: 14),
              Expanded(
                child: Glass(radius: 40, child: SizedBox(height: 120)),
              ),
            ],
          ),
        ),
        const Caption('Groups · glass melts where it comes close'),
        Stage(
          photo: 'cinque_terre',
          height: 120,
          child: Builder(
            builder: (BuildContext context) {
              // Glass in a group melts where it comes close; glass
              // appearing grows out of its neighbors.
              final Widget more = GlassGroup(
                spacing: 20,
                child: Row(
                  children: <Widget>[
                    GlassButton(
                      icon: _more
                          ? CupertinoIcons.xmark
                          : CupertinoIcons.ellipsis,
                      onPressed: () => setState(() => _more = !_more),
                    ),
                    for (final IconData icon in const <IconData>[
                      CupertinoIcons.share,
                      CupertinoIcons.bookmark,
                      CupertinoIcons.trash,
                    ]) ...<Widget>[
                      const SizedBox(width: 6),
                      Glass(
                        visible: _more,
                        child: SizedBox.square(
                          dimension: 34.33,
                          child: _more
                              ? Icon(
                                  icon,
                                  size: 18,
                                  color: const Color(0xFFFFFFFF),
                                )
                              : null,
                        ),
                      ),
                    ],
                  ],
                ),
              );
              const Widget pair = GlassGroup(
                spacing: 24,
                child: Row(
                  children: <Widget>[
                    Glass(child: SizedBox.square(dimension: 48)),
                    SizedBox(width: 4),
                    Glass(child: SizedBox.square(dimension: 60)),
                  ],
                ),
              );
              const Widget melted = GlassGroup(
                spacing: 16,
                child: Row(
                  children: <Widget>[
                    Glass(child: Pill('Melted')),
                    SizedBox(width: 2),
                    Glass(child: Pill('together')),
                  ],
                ),
              );
              // Portrait: the three groups wrap onto two lines.
              if (MediaQuery.sizeOf(context).width < Columns.sideBySide) {
                return Wrap(
                  spacing: 24,
                  runSpacing: 16,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[more, pair, melted],
                );
              }
              return Row(
                children: <Widget>[
                  more,
                  const Spacer(),
                  pair,
                  const SizedBox(width: 24),
                  melted,
                ],
              );
            },
          ),
        ),
        const Caption('Interactive and visible'),
        Columns(
          children: <Widget>[
            // Any glass can take a finger: it swells, glows and stretches
            // toward a drag.
            Stage(
              photo: 'aurora',
              height: 130,
              child: Glass(
                interactive: true,
                radius: 30,
                child: SizedBox(
                  height: 96,
                  child: Center(
                    child: Text(
                      'Press and drag',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: CupertinoColors.label.resolveFrom(context),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Stage(
              photo: 'golden_gate',
              height: 130,
              child: Row(
                children: <Widget>[
                  GlassButton(
                    label: _shown ? 'Hide' : 'Show',
                    onPressed: () => setState(() => _shown = !_shown),
                  ),
                  const SizedBox(width: 16),
                  // Glass materializes and dematerializes.
                  Glass(
                    visible: _shown,
                    radius: 22,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 16,
                      ),
                      child: GlassLabel(
                        'Materializes',
                        icon: CupertinoIcons.sparkles,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const Caption('Tuned in Settings'),
        Stage(
          photo: 'fjords',
          height: 150,
          child: TunedGlass(
            radius: 28,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: _TunedDescription(settings: AppScope.of(context)),
            ),
          ),
        ),
      ],
    );
  }
}

/// Regular, clear, tinted and dark glass (the kit's README and showcase).
///
/// The showcase's are still glass, with no action. Here they also take a
/// finger, with the kit's own press (`interactive`, as the showcase's
/// "Press and drag" glass): on pointer-down they swell and glow under the
/// finger, and stretch toward a drag. No action: the showcase gives them
/// none.
///
/// Their appearance is the system's, as the showcase shows them. Small glass
/// left to itself follows the luma behind it (the kit's `Glass.brightness`,
/// UIKit's switch: dark below 0.210, light again only above 0.492). The
/// showcase's pills float over one full-screen photo fixed behind the list
/// (luma 0.3-0.4 under them: always the system's look). Ours scroll in small
/// cards beside darker ones, and a pill reads its backdrop at its place of
/// the frame before, so a fast scroll can read the dark card next to it:
/// the pill turns dark, and the photo is never bright enough to turn it back.
/// The glass's colors still follow what is behind it. Their labels read
/// the backdrop the same way (`GlassBrightness`, in the showcase's
/// `GlassLabel`) and could turn white on light glass; they take the system's
/// appearance too, which is what the showcase's labels show over its photo
/// (luma above 0.210: no switch).
class _Materials extends StatelessWidget {
  const _Materials();

  @override
  Widget build(BuildContext context) {
    final Brightness system = MediaQuery.platformBrightnessOf(context);
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      alignment: WrapAlignment.center,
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
          tint: const Color(0xB3FF8D28),
          child: Pill('Tinted', brightness: system),
        ),
        Glass(
          interactive: true,
          brightness: Brightness.dark,
          child: Pill('Dark', brightness: system),
        ),
      ],
    );
  }
}

/// Dense, many-colored text for glass to bend: refraction reads best over
/// detail.
class _OverText extends StatelessWidget {
  const _OverText({required this.child});

  final Widget child;

  static const List<Color> _colors = <Color>[
    Color(0xFFFFFFFF),
    Color(0xFFFFE066),
    Color(0xFF7CF5FF),
    Color(0xFFFF8FAB),
    Color(0xFFB9FBC0),
  ];

  static const List<String> _words = <String>[
    'LIQUID',
    'GLASS',
    'REFRACTS',
    'FROSTS',
    'LIGHTS',
    'ITS',
    'RIM',
    'BENDS',
    'WHAT',
    'IS',
    'BEHIND',
    'IT',
  ];

  @override
  Widget build(BuildContext context) {
    // As a Stage: 190pt, or taller when the pills need more (they wrap
    // onto more rows on a narrow screen), so they never spill over its edge
    // or over one another. The words are the backdrop the glass bends, as a
    // photo is (a picture to screen readers: excluded from semantics).
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 190),
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          Positioned.fill(
            child: ExcludeSemantics(
              child: ClipRSuperellipse(
              borderRadius: BorderRadius.circular(28),
              child: ColoredBox(
                color: const Color(0xFF14121F),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Text.rich(
                    TextSpan(
                      children: <TextSpan>[
                        for (var i = 0; i < 60; i++)
                          TextSpan(
                            text: '${_words[i % _words.length]} ',
                            style: TextStyle(
                              color: _colors[i % _colors.length],
                              fontWeight: i.isEven
                                  ? FontWeight.w800
                                  : FontWeight.w400,
                            ),
                          ),
                      ],
                    ),
                    style: const TextStyle(fontSize: 19, height: 1.15),
                    overflow: TextOverflow.clip,
                  ),
                ),
              ),
            ),
            ),
          ),
          Padding(padding: const EdgeInsets.all(16), child: child),
        ],
      ),
    );
  }
}

class _TunedDescription extends StatelessWidget {
  const _TunedDescription({required this.settings});

  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    final AppSettings s = settings;
    final String brightness = switch (s.glassBrightness) {
      null => 'adaptive',
      Brightness.light => 'light',
      Brightness.dark => 'dark',
    };
    return Row(
      children: <Widget>[
        Expanded(
          child: TitleText(
            'This glass follows Settings',
            '${s.glassStyle.name} · ${s.glassTint == null ? 'no tint' : 'tinted'}'
                ' · $brightness · '
                '${s.glassInteractive ? 'interactive' : 'still'}',
          ),
        ),
        GlassButton(
          label: 'Settings',
          icon: CupertinoIcons.slider_horizontal_3,
          onPressed: () => TabScope.of(context).index = Tabs.settings,
        ),
      ],
    );
  }
}
