import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:liquidum/liquidum.dart';

import '../settings/app_settings.dart';
import '../widgets/art.dart';
import '../widgets/section_page.dart';

/// Part 4 — the lens controls: `GlassSwitch`, `GlassSlider` and
/// `GlassSegmentedControl`, whose thumbs and selection are the tab bar's
/// liquid lens. The app's own segmented control (SONGS / PROJECT /
/// SETTINGS / UPDATES) is at the top, recreated with the kit.
///
/// Its selection at rest is glassy: the kit's segmented control takes one
/// color for it, `tint` (UIKit's `selectedSegmentTintColor`); a translucent
/// one "shows the blurred track through it" (the kit). The labels' color
/// is left to the kit. See [SegmentSelection].
class ControlsSection extends StatefulWidget {
  const ControlsSection({super.key});

  @override
  State<ControlsSection> createState() => _ControlsSectionState();
}

class _ControlsSectionState extends State<ControlsSection> {
  String _segment = 'SONGS';
  String _scene = 'Evening';
  String _compare = 'Day';
  bool _lights = true;
  double _brightness = 0.7;
  double _warmth = 0.35;
  double _steps = 0.6;
  final Map<String, bool> _devices = <String, bool>{
    'Floor Lamp': true,
    'Ceiling Fan': false,
    'Blinds': true,
    'Front Door': true,
  };

  static const Map<String, String> _photos = <String, String>{
    'SONGS': 'sunset',
    'PROJECT': 'lisbon',
    'SETTINGS': 'milky_way',
    'UPDATES': 'golden_gate',
  };

  @override
  Widget build(BuildContext context) {
    final AppSettings s = AppScope.of(context);
    final bool dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    return SectionPage(
      title: 'Controls',
      children: <Widget>[
        const Caption('Segmented control · selection glassy at rest'),
        SizedBox(
          // Taller in portrait, where the views stack.
          height: MediaQuery.sizeOf(context).width < Columns.sideBySide
              ? 440
              : 320,
          child: Stack(
            children: <Widget>[
              Positioned.fill(child: Photo(_photos[_segment]!, radius: 28)),
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: <Widget>[
                      SizedBox(
                        width: double.infinity,
                        child: GlassSegmentedControl<String>(
                          children: const <String, Widget>{
                            'SONGS': SegmentLabel('SONGS'),
                            'PROJECT': SegmentLabel('PROJECT'),
                            'SETTINGS': SegmentLabel('SETTINGS'),
                            'UPDATES': SegmentLabel('UPDATES'),
                          },
                          groupValue: _segment,
                          tint: s.segmentTint,
                          onValueChanged: (String v) =>
                              setState(() => _segment = v),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Expanded(
                        child: switch (_segment) {
                          'SONGS' => const _Songs(),
                          'PROJECT' => const _Project(),
                          'SETTINGS' => const _Settings(),
                          _ => const _Updates(),
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const Caption('Switches and sliders · their thumbs lift into a lens'),
        Stage(
          photo: dark ? 'milky_way' : 'sunset',
          height: 330,
          alignment: Alignment.topCenter,
          child: Columns(
            children: <Widget>[
              Panel(
                child: Column(
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        const _Badge(
                          icon: CupertinoIcons.lightbulb_fill,
                          color: Color(0xFFFFB340),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TitleText(
                            'Living Room',
                            _lights
                                ? '${(_brightness * 100).round()}% · warm'
                                : 'Off',
                          ),
                        ),
                        GlassSwitch(
                          value: _lights,
                          activeColor: s.controlColor,
                          onChanged: (bool v) => setState(() => _lights = v),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    _SliderRow(
                      icon: CupertinoIcons.sun_max_fill,
                      child: GlassSlider(
                        value: _brightness,
                        activeColor: s.controlColor,
                        onChanged: (double v) =>
                            setState(() => _brightness = v),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _SliderRow(
                      icon: CupertinoIcons.flame_fill,
                      child: GlassSlider(
                        value: _warmth,
                        activeColor: const Color(0xFFFF8D28),
                        onChanged: (double v) => setState(() => _warmth = v),
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: GlassSegmentedControl<String>(
                        children: const <String, Widget>{
                          'Morning': Text('Morning'),
                          'Day': Text('Day'),
                          'Evening': Text('Evening'),
                          'Night': Text('Night'),
                        },
                        groupValue: _scene,
                        tint: s.segmentTint,
                        onValueChanged: (String v) =>
                            setState(() => _scene = v),
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                children: <Widget>[
                  for (final List<String> row in const <List<String>>[
                    <String>['Floor Lamp', 'Ceiling Fan'],
                    <String>['Blinds', 'Front Door'],
                  ])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Row(
                        children: <Widget>[
                          for (final String name in row) ...<Widget>[
                            if (name != row.first) const SizedBox(width: 14),
                            Expanded(
                              child: _Device(
                                name: name,
                                on: _devices[name]!,
                                activeColor: s.controlColor,
                                onChanged: (bool v) =>
                                    setState(() => _devices[name] = v),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const Caption('The selection at rest · compare'),
        Stage(
          photo: 'cinque_terre',
          height: 200,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              _Compare(
                label: 'The kit\u2019s default',
                child: GlassSegmentedControl<String>(
                  children: const <String, Widget>{
                    'Day': Text('Day'),
                    'Week': Text('Week'),
                    'Month': Text('Month'),
                  },
                  groupValue: _compare,
                  onValueChanged: (String v) => setState(() => _compare = v),
                ),
              ),
              const SizedBox(height: 24),
              _Compare(
                label: 'Tinted · the dark pill, in any appearance',
                child: GlassSegmentedControl<String>(
                  children: const <String, Widget>{
                    'Day': Text('Day'),
                    'Week': Text('Week'),
                    'Month': Text('Month'),
                  },
                  groupValue: _compare,
                  tint: AppSettings.glassSelection,
                  onValueChanged: (String v) => setState(() => _compare = v),
                ),
              ),
              const SizedBox(height: 24),
              _Compare(
                label: 'Disabled · no handler',
                child: GlassSegmentedControl<String>(
                  children: const <String, Widget>{
                    'Day': Text('Day'),
                    'Week': Text('Week'),
                    'Month': Text('Month'),
                  },
                  groupValue: _compare,
                  tint: s.segmentTint,
                  onValueChanged: null,
                ),
              ),
            ],
          ),
        ),
        const Caption('Steps and disabled'),
        Stage(
          photo: 'skye',
          height: 120,
          child: Panel(
            child: Row(
              children: <Widget>[
                Expanded(
                  child: GlassSlider(
                    value: _steps,
                    divisions: 5,
                    activeColor: s.controlColor,
                    onChanged: (double v) => setState(() => _steps = v),
                  ),
                ),
                const SizedBox(width: 20),
                const Expanded(
                  child: GlassSlider(value: 0.4, onChanged: null),
                ),
                const SizedBox(width: 20),
                const GlassSwitch(value: true, onChanged: null),
                const SizedBox(width: 12),
                const GlassSwitch(value: false, onChanged: null),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Compare extends StatelessWidget {
  const _Compare({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final Widget bubble = Glass(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: GlassLabel(label, wrap: true),
      ),
    );
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) {
        // Where there is the room (landscape): the label beside its
        // control, 300pt at most. Otherwise (portrait) the label above its
        // control, 8pt apart, and the control the full width: neither
        // squeezes the other, nothing is cut off.
        if (c.maxWidth >= Columns.sideBySide) {
          return Row(
            children: <Widget>[
              SizedBox(
                width: math.min(300, c.maxWidth * 0.45),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: bubble,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(child: child),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            bubble,
            const SizedBox(height: 8),
            SizedBox(width: double.infinity, child: child),
          ],
        );
      },
    );
  }
}

/// SONGS: album art and a now-playing bar.
class _Songs extends StatefulWidget {
  const _Songs();

  @override
  State<_Songs> createState() => _SongsState();
}

class _SongsState extends State<_Songs> {
  double _progress = 0.32;
  bool _playing = true;

  static const List<(String, double, double)> _songs =
      <(String, double, double)>[
        ('Late Night Radio', 282, 342),
        ('Amber Skies', 24, 48),
        ('Glass Harbor', 190, 230),
        ('Northern Lines', 140, 200),
        ('Soft Static', 320, 260),
      ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        // Album art at its own shape (square, 120pt), side by side and
        // scrolled sideways, as a music app's shelf: the names have the
        // width they need, on up to two lines, never cut off.
        Expanded(
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints c) {
            // The art 120pt square, smaller only if the stage is shorter
            // than art and two lines of name (48pt) need.
            final double art = math.max(0.0, math.min(120.0, c.maxHeight - 56));
            return Align(
            alignment: AlignmentDirectional.centerStart,
            child: SizedBox(
              height: art + 56,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _songs.length,
                separatorBuilder: (BuildContext context, int i) =>
                    const SizedBox(width: 12),
                itemBuilder: (BuildContext context, int i) {
                  final (String name, double a, double b) = _songs[i];
                  return SizedBox(
                    width: 120,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Container(
                          width: art,
                          height: art,
                          decoration: ShapeDecoration(
                            shape: RoundedSuperellipseBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: <Color>[
                                HSVColor.fromAHSV(1, a, 0.75, 0.95).toColor(),
                                HSVColor.fromAHSV(1, b, 0.9, 0.55).toColor(),
                              ],
                            ),
                          ),
                          child: const Center(
                            child: Icon(
                              CupertinoIcons.music_note_2,
                              color: Color(0xCCFFFFFF),
                              size: 30,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          name,
                          maxLines: 2,
                          style: const TextStyle(
                            fontSize: 14,
                            height: 1.25,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFFFFFFF),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          );
            },
          ),
        ),
        const SizedBox(height: 12),
        TunedGlass(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 6, 18, 6),
            child: Row(
              children: <Widget>[
                GlassButton(
                  icon: _playing
                      ? CupertinoIcons.pause_fill
                      : CupertinoIcons.play_fill,
                  style: GlassStyle.clear,
                  onPressed: () => setState(() => _playing = !_playing),
                ),
                const SizedBox(width: 12),
                const GlassLabel('Late Night Radio'),
                const SizedBox(width: 18),
                Expanded(
                  child: GlassSlider(
                    value: _progress,
                    activeColor: AppScope.of(context).controlColor,
                    onChanged: (double v) => setState(() => _progress = v),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// PROJECT: glass chips and a panel with the README's segmented control.
class _Project extends StatefulWidget {
  const _Project();

  @override
  State<_Project> createState() => _ProjectState();
}

class _ProjectState extends State<_Project> {
  int _span = 1;
  double _done = 0.64;

  @override
  Widget build(BuildContext context) {
    final AppSettings s = AppScope.of(context);
    const Widget chips = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: <Widget>[
        Glass(child: Pill('Mini Glass', icon: CupertinoIcons.folder_fill)),
        Glass(child: Pill('12 widgets', icon: CupertinoIcons.square_grid_2x2_fill)),
        Glass(child: Pill('Landscape', icon: CupertinoIcons.device_phone_landscape)),
        Glass(child: Pill('Android', icon: CupertinoIcons.hammer_fill)),
      ],
    );
    final Widget panel = Panel(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                TitleText('Progress', '${(_done * 100).round()}% done'),
                const SizedBox(height: 10),
                GlassSlider(
                  value: _done,
                  activeColor: s.controlColor,
                  onChanged: (double v) => setState(() => _done = v),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: GlassSegmentedControl<int>(
                    children: const <int, Widget>{
                      0: Text('Day'),
                      1: Text('Week'),
                      2: Text('Month'),
                    },
                    groupValue: _span,
                    tint: s.segmentTint,
                    onValueChanged: (int v) => setState(() => _span = v),
                  ),
                ),
              ],
            ),
    );
    // Side by side where there is the room (landscape); the chips above
    // the panel in portrait.
    if (MediaQuery.sizeOf(context).width < Columns.sideBySide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[chips, const SizedBox(height: 12), panel],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: <Widget>[
        const Expanded(child: chips),
        const SizedBox(width: 16),
        SizedBox(width: 380, child: panel),
      ],
    );
  }
}

/// SETTINGS: switches and a slider on a panel.
class _Settings extends StatefulWidget {
  const _Settings();

  @override
  State<_Settings> createState() => _SettingsState();
}

class _SettingsState extends State<_Settings> {
  final Map<String, bool> _on = <String, bool>{
    'Wi-Fi': true,
    'Bluetooth': false,
    'Airplane Mode': false,
  };
  double _volume = 0.5;

  @override
  Widget build(BuildContext context) {
    final AppSettings s = AppScope.of(context);
    return Align(
      alignment: Alignment.topCenter,
      child: SizedBox(
        width: 520,
        child: Panel(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (final String name in _on.keys)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: <Widget>[
                      Expanded(child: TitleText(name, _on[name]! ? 'On' : 'Off')),
                      GlassSwitch(
                        value: _on[name]!,
                        activeColor: s.controlColor,
                        onChanged: (bool v) => setState(() => _on[name] = v),
                      ),
                    ],
                  ),
                ),
              _SliderRow(
                icon: CupertinoIcons.speaker_2_fill,
                child: GlassSlider(
                  value: _volume,
                  activeColor: s.controlColor,
                  onChanged: (double v) => setState(() => _volume = v),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// UPDATES: news on capsules of small glass.
class _Updates extends StatelessWidget {
  const _Updates();

  @override
  Widget build(BuildContext context) {
    return const Align(
      alignment: Alignment.topLeft,
      child: Wrap(
        direction: Axis.vertical,
        spacing: 10,
        children: <Widget>[
          Glass(
            child: Pill(
              'liquidum 1.0.3: the whole kit in one app',
              icon: CupertinoIcons.sparkles,
            ),
          ),
          Glass(
            child: Pill(
              'A new gradient engine with four palettes',
              icon: CupertinoIcons.paintbrush_fill,
            ),
          ),
          Glass(
            child: Pill(
              'Settings: tune the glass live, saved for next time',
              icon: CupertinoIcons.slider_horizontal_3,
            ),
          ),
          Glass(
            child: Pill(
              'The segmented selection is glassy at rest',
              icon: CupertinoIcons.checkmark_seal_fill,
            ),
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Icon(icon, size: 21, color: const Color(0xFFFFFFFF)),
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({required this.icon, required this.child});

  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Icon(
          icon,
          size: 20,
          color: CupertinoColors.secondaryLabel.resolveFrom(context),
        ),
        const SizedBox(width: 10),
        Expanded(child: child),
      ],
    );
  }
}

/// A device on interactive glass: it swells under a finger (the kit's
/// showcase's home devices).
class _Device extends StatelessWidget {
  const _Device({
    required this.name,
    required this.on,
    required this.activeColor,
    required this.onChanged,
  });

  static const Map<String, (IconData, Color)> _looks =
      <String, (IconData, Color)>{
        'Floor Lamp': (CupertinoIcons.lightbulb_fill, Color(0xFFFFB340)),
        'Ceiling Fan': (CupertinoIcons.wind, Color(0xFF30B0C7)),
        'Blinds': (CupertinoIcons.sun_haze_fill, Color(0xFF5E5CE6)),
        'Front Door': (CupertinoIcons.lock_fill, Color(0xFF34C759)),
      };

  final String name;
  final bool on;
  final Color? activeColor;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final (IconData icon, Color color) = _looks[name]!;
    return Glass(
      radius: 26,
      interactive: true,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                _Badge(icon: icon, color: on ? color : const Color(0xFF8E8E93)),
                const Spacer(),
                GlassSwitch(
                  value: on,
                  activeColor: activeColor,
                  onChanged: onChanged,
                ),
              ],
            ),
            const SizedBox(height: 14),
            TitleText(name, on ? 'On' : 'Off'),
          ],
        ),
      ),
    );
  }
}
