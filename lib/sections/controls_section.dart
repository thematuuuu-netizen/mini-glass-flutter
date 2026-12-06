// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:liquidum/liquidum.dart';

import '../debug/rebuild_counter.dart';
import '../design/tokens.dart';
import '../settings/app_settings.dart';
import '../widgets/art.dart';
import '../widgets/section_page.dart';

/// The lens controls: `GlassSwitch`, `GlassSlider` and
/// `GlassSegmentedControl`, whose thumbs and selection are the tab bar's
/// liquid lens. The app's own segmented control (SONGS / PROJECT /
/// SETTINGS / UPDATES) is at the top, recreated with the kit. Laid out as
/// the kit's showcase's Home tab: a panel of glass for a room, glass tiles
/// for its devices, all floating over one backdrop (showcase/home.dart).
///
/// Its selection at rest is glassy: the kit's segmented control takes one
/// colour for it, `tint` (UIKit's `selectedSegmentTintColor`); a
/// translucent one "shows the blurred track through it" (the kit). The
/// labels' colour is left to the kit.
///
/// ```text
/// compact                            regular
/// Controls                           Controls
/// SEGMENTED CONTROL                  SEGMENTED CONTROL
/// [SONGS|PROJECT|SETTINGS|UPDATES]   [SONGS | PROJECT | SETTINGS | UPDATES]
/// [art][art][art][art] ->            [art][art][art][art][art]
/// [(>) Late Night Radio  ----o---]   [(>) Late Night Radio  -------o------]
/// LIVING ROOM                        LIVING ROOM          DEVICES
/// [(o) Living Room 70%     (on)]     [(o) Living Room (on)] [Lamp ][Fan  ]
/// [ sun ------o------          ]     [ sun ----o----      ] [Blinds][Door]
/// DEVICES                            SELECTION AT REST    STEPS AND DISABLED
/// [Lamp  (on)] [Fan   (off)]         Default [Day|Week|Month]  [--|--o--|--]
/// [Blinds(on)] [Door  (on) ]         ...
/// SELECTION AT REST / STEPS AND DISABLED
/// ```
class ControlsSection extends StatefulWidget {
  const ControlsSection({super.key});

  @override
  State<ControlsSection> createState() => _ControlsSectionState();
}

// Updates a slider's ValueNotifier only when the value moved by at least half
// a thousandth of the range (or hit an exact endpoint), filtering sub-pixel
// 240–480 Hz touch-sensor jitter while keeping visual motion, division snaps,
// and exact 0.0 / 1.0 endpoints untouched.
void _updateSliderValue(ValueNotifier<double> target, double value) {
  if (value == 0.0 ||
      value == 1.0 ||
      (value - target.value).abs() >= 0.0005) {
    target.value = value;
  }
}

class _ControlsSectionState extends State<ControlsSection> {
  String _segment = 'SONGS';
  final ValueNotifier<String> _scene = ValueNotifier<String>('Evening');
  final ValueNotifier<String> _compare = ValueNotifier<String>('Day');
  final ValueNotifier<bool> _lights = ValueNotifier<bool>(true);
  final ValueNotifier<double> _brightness = ValueNotifier<double>(0.7);
  final ValueNotifier<double> _warmth = ValueNotifier<double>(0.35);
  final ValueNotifier<double> _steps = ValueNotifier<double>(0.6);
  final Map<String, ValueNotifier<bool>> _devices =
      <String, ValueNotifier<bool>>{
        'Floor Lamp': ValueNotifier<bool>(true),
        'Ceiling Fan': ValueNotifier<bool>(false),
        'Blinds': ValueNotifier<bool>(true),
        'Front Door': ValueNotifier<bool>(true),
      };

  @override
  void dispose() {
    _scene.dispose();
    _compare.dispose();
    _lights.dispose();
    _brightness.dispose();
    _warmth.dispose();
    _steps.dispose();
    for (final ValueNotifier<bool> notifier in _devices.values) {
      notifier.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    RebuildCounter.record(ControlsSection);
    final AppTokens t = context.tokens;
    final AppSettings s = AppScope.of(context);
    const Map<String, Widget> spans = <String, Widget>{
      'Day': Text('Day'),
      'Week': Text('Week'),
      'Month': Text('Month'),
    };
    return SectionPage(
      title: 'Controls',
      slots: <SectionSlot>[
        SectionSlot.single(
          (BuildContext context) => Block(
            caption: 'Segmented control',
            framed: false,
            child: GlassSegmentedControl<String>(
              children: const <String, Widget>{
                'SONGS': SegmentLabel('SONGS'),
                'PROJECT': SegmentLabel('PROJECT'),
                'SETTINGS': SegmentLabel('SETTINGS'),
                'UPDATES': SegmentLabel('UPDATES'),
              },
              groupValue: _segment,
              tint: s.segmentTint,
              onValueChanged: (String v) {
                // The segment tap window (Fix Prompt 9, A11).
                RebuildCounter.pulse('tap segment');
                setState(() => _segment = v);
              },
            ),
          ),
        ),
        // The selected view, 16pt under its control (the gap inside a
        // group); the shelf of songs runs to the screen's edges.
        SectionSlot.single(
          (BuildContext context) => _segment == 'SONGS'
              ? const Block(bleed: true, framed: false, child: _Songs())
              : Block(
                  framed: false,
                  child: switch (_segment) {
                    'PROJECT' => const _Project(),
                    'SETTINGS' => const _Settings(),
                    _ => const _Updates(),
                  },
                ),
        ),
        SectionSlot.pair(
          (BuildContext context) => Block(
            caption: 'Living room',
            child: Panel(
              child: Column(
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      _Badge(
                        icon: CupertinoIcons.lightbulb_fill,
                        color: t.colors.amber,
                      ),
                      SizedBox(width: t.space12),
                      Expanded(
                        child: _LivingRoomTitle(
                          lights: _lights,
                          brightness: _brightness,
                        ),
                      ),
                      SizedBox(width: t.space8),
                      ValueListenableBuilder<bool>(
                        valueListenable: _lights,
                        builder: (BuildContext context, bool on, _) =>
                            GlassSwitch(
                              value: on,
                              activeColor: s.controlColor,
                              onChanged: (bool v) => _lights.value = v,
                            ),
                      ),
                    ],
                  ),
                  SizedBox(height: t.space16),
                  _SliderRow(
                    icon: CupertinoIcons.sun_max_fill,
                    label: 'Brightness',
                    child: ValueListenableBuilder<double>(
                      valueListenable: _brightness,
                      builder: (BuildContext context, double value, _) =>
                          GlassSlider(
                            value: value,
                            activeColor: s.controlColor,
                            onChanged: (double v) {
                              // The slider-drag measurement window (Fix Prompt
                              // 8, Phase 1).
                              RebuildCounter.flow('slider drag');
                              _updateSliderValue(_brightness, v);
                            },
                          ),
                    ),
                  ),
                  SizedBox(height: t.space8),
                  _SliderRow(
                    icon: CupertinoIcons.flame_fill,
                    label: 'Warmth',
                    child: ValueListenableBuilder<double>(
                      valueListenable: _warmth,
                      builder: (BuildContext context, double value, _) =>
                          GlassSlider(
                            value: value,
                            activeColor: t.colors.orange,
                            onChanged: (double v) =>
                                _updateSliderValue(_warmth, v),
                          ),
                    ),
                  ),
                  SizedBox(height: t.space16),
                  SizedBox(
                    width: double.infinity,
                    child: ValueListenableBuilder<String>(
                      valueListenable: _scene,
                      builder: (BuildContext context, String scene, _) =>
                          GlassSegmentedControl<String>(
                            children: const <String, Widget>{
                              'Morning': SegmentLabel('Morning'),
                              'Day': SegmentLabel('Day'),
                              'Evening': SegmentLabel('Evening'),
                              'Night': SegmentLabel('Night'),
                            },
                            groupValue: scene,
                            tint: s.segmentTint,
                            onValueChanged: (String v) => _scene.value = v,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          (BuildContext context) => Block(
            caption: 'Devices',
            footer: 'Each tile is interactive glass: it swells under a '
                'finger.',
            framed: false,
            child: Column(
              children: <Widget>[
                for (final List<String> row in const <List<String>>[
                  <String>['Floor Lamp', 'Ceiling Fan'],
                  <String>['Blinds', 'Front Door'],
                ]) ...<Widget>[
                  if (row.first != 'Floor Lamp') SizedBox(height: t.space16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      for (final String name in row) ...<Widget>[
                        if (name != row.first) SizedBox(width: t.space16),
                        Expanded(
                          child: ValueListenableBuilder<bool>(
                            valueListenable: _devices[name]!,
                            builder: (BuildContext context, bool on, _) =>
                                _Device(
                                  name: name,
                                  on: on,
                                  activeColor: s.controlColor,
                                  onChanged: (bool v) =>
                                      _devices[name]!.value = v,
                                ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        SectionSlot.pair(
          (BuildContext context) => Block(
            caption: 'Selection at rest',
            framed: false,
            child: ValueListenableBuilder<String>(
              valueListenable: _compare,
              builder: (BuildContext context, String compare, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _Labeled(
                    label: 'The kit\u2019s default',
                    child: GlassSegmentedControl<String>(
                      children: spans,
                      groupValue: compare,
                      onValueChanged: (String v) => _compare.value = v,
                    ),
                  ),
                  SizedBox(height: t.space16),
                  _Labeled(
                    label: 'Tinted: the dark pill, in any appearance',
                    child: GlassSegmentedControl<String>(
                      children: spans,
                      groupValue: compare,
                      tint: AppSettings.glassSelection,
                      onValueChanged: (String v) => _compare.value = v,
                    ),
                  ),
                  SizedBox(height: t.space16),
                  _Labeled(
                    label: 'Disabled: no action',
                    child: GlassSegmentedControl<String>(
                      children: spans,
                      groupValue: compare,
                      tint: s.segmentTint,
                      onValueChanged: null,
                    ),
                  ),
                ],
              ),
            ),
          ),
          (BuildContext context) => Block(
            caption: 'Steps and disabled',
            footer: 'The first slider stops at six steps; the rest have '
                'no action.',
            child: Panel(
              child: Column(
                children: <Widget>[
                  ValueListenableBuilder<double>(
                    valueListenable: _steps,
                    builder: (BuildContext context, double steps, _) =>
                        GlassSlider(
                          value: steps,
                          divisions: 5,
                          activeColor: s.controlColor,
                          onChanged: (double v) =>
                              _updateSliderValue(_steps, v),
                        ),
                  ),
                  SizedBox(height: t.space16),
                  Row(
                    children: <Widget>[
                      const Expanded(
                        child: GlassSlider(value: 0.4, onChanged: null),
                      ),
                      SizedBox(width: t.space16),
                      const GlassSwitch(value: true, onChanged: null),
                      SizedBox(width: t.space8),
                      const GlassSwitch(value: false, onChanged: null),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Leaf title for the Living Room panel: rebuilds ONLY when the integer
/// percentage (`0..100`) or the lights switch changes, never on sub-percent
/// drag samples.
class _LivingRoomTitle extends StatefulWidget {
  const _LivingRoomTitle({required this.lights, required this.brightness});

  final ValueNotifier<bool> lights;
  final ValueNotifier<double> brightness;

  @override
  State<_LivingRoomTitle> createState() => _LivingRoomTitleState();
}

class _LivingRoomTitleState extends State<_LivingRoomTitle> {
  late bool _on = widget.lights.value;
  late int _percent = (widget.brightness.value * 100).round();

  @override
  void initState() {
    super.initState();
    widget.lights.addListener(_sync);
    widget.brightness.addListener(_sync);
  }

  @override
  void didUpdateWidget(_LivingRoomTitle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lights != widget.lights) {
      oldWidget.lights.removeListener(_sync);
      widget.lights.addListener(_sync);
    }
    if (oldWidget.brightness != widget.brightness) {
      oldWidget.brightness.removeListener(_sync);
      widget.brightness.addListener(_sync);
    }
    _sync();
  }

  @override
  void dispose() {
    widget.lights.removeListener(_sync);
    widget.brightness.removeListener(_sync);
    super.dispose();
  }

  void _sync() {
    final bool on = widget.lights.value;
    final int percent = (widget.brightness.value * 100).round();
    if (on != _on || percent != _percent) {
      setState(() {
        _on = on;
        _percent = percent;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PanelTitle(
      'Living Room',
      subtitle: _on ? '$_percent% · warm' : 'Off',
    );
  }
}

/// A control with a short line naming it, over the page.
class _Labeled extends StatelessWidget {
  const _Labeled({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Padding(
          padding: EdgeInsetsDirectional.only(
            start: t.space4,
            bottom: t.space8,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: t.label,
              fontWeight: t.regular,
              color: Block.captionColor(context),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// SONGS: a shelf of album art scrolled sideways, and a now-playing bar.
class _Songs extends StatefulWidget {
  const _Songs();

  @override
  State<_Songs> createState() => _SongsState();
}

class _SongsState extends State<_Songs> {
  final ValueNotifier<double> _progress = ValueNotifier<double>(0.32);
  final ValueNotifier<bool> _playing = ValueNotifier<bool>(true);

  @override
  void dispose() {
    _progress.dispose();
    _playing.dispose();
    super.dispose();
  }

  // The art's two hues (HSV), from the app's earlier shelf.
  static const List<(String, double, double)> _songs =
      <(String, double, double)>[
        ('Late Night Radio', 282, 342),
        ('Amber Skies', 24, 48),
        ('Glass Harbor', 190, 230),
        ('Northern Lines', 140, 200),
        ('Soft Static', 320, 260),
      ];

  /// The art's side: three fit a phone's width with the next one peeking.
  static const double _art = 120;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final EdgeInsets page = PageInsets.of(context);
    final Color text = Block.captionColor(context);
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    // Two lines of a name under the art, at the reader's text size.
    final double names = 2 * scaler.scale(t.label) * 1.3 + t.space8;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SizedBox(
          height: _art + names,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.only(left: page.left, right: page.right),
            itemCount: _songs.length,
            separatorBuilder: (BuildContext context, int i) =>
                SizedBox(width: t.space12),
            itemBuilder: (BuildContext context, int i) {
              final (String name, double a, double b) = _songs[i];
              return SizedBox(
                width: _art,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    DecoratedBox(
                      decoration: ShapeDecoration(
                        shape: RoundedSuperellipseBorder(
                          borderRadius: BorderRadius.circular(t.radiusInner),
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
                      child: SizedBox.square(
                        dimension: _art,
                        child: Icon(
                          CupertinoIcons.music_note_2,
                          color: t.colors.onColorSecondary,
                          size: t.space32,
                        ),
                      ),
                    ),
                    SizedBox(height: t.space8),
                    Text(
                      name,
                      maxLines: 2,
                      style: TextStyle(
                        fontSize: t.label,
                        height: 1.3,
                        fontWeight: t.emphasis,
                        color: text,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        SizedBox(height: t.space16),
        Padding(
          padding: EdgeInsets.only(left: page.left, right: page.right),
          child: TunedGlass(
            child: Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                t.space8,
                t.space4,
                t.space16,
                t.space4,
              ),
              child: Row(
                children: <Widget>[
                  ValueListenableBuilder<bool>(
                    valueListenable: _playing,
                    builder: (BuildContext context, bool playing, _) =>
                        GlassButton(
                          icon: playing
                              ? CupertinoIcons.pause_fill
                              : CupertinoIcons.play_fill,
                          style: GlassStyle.clear,
                          onPressed: () => _playing.value = !playing,
                        ),
                  ),
                  SizedBox(width: t.space12),
                  const Flexible(
                    child: GlassLabel('Late Night Radio', wrap: true),
                  ),
                  SizedBox(width: t.space16),
                  Expanded(
                    child: ValueListenableBuilder<double>(
                      valueListenable: _progress,
                      builder: (BuildContext context, double progress, _) =>
                          GlassSlider(
                            value: progress,
                            activeColor: AppScope.of(context).controlColor,
                            onChanged: (double v) =>
                                _updateSliderValue(_progress, v),
                          ),
                    ),
                  ),
                ],
              ),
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
  final ValueNotifier<int> _span = ValueNotifier<int>(1);
  final ValueNotifier<double> _done = ValueNotifier<double>(0.64);

  @override
  void dispose() {
    _span.dispose();
    _done.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final AppSettings s = AppScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Wrap(
          spacing: t.space8,
          runSpacing: t.space8,
          children: const <Widget>[
            Glass(child: Pill('Mini Glass', icon: CupertinoIcons.folder_fill)),
            Glass(
              child: Pill(
                '12 widgets',
                icon: CupertinoIcons.square_grid_2x2_fill,
              ),
            ),
            Glass(
              child: Pill(
                'Landscape',
                icon: CupertinoIcons.device_phone_landscape,
              ),
            ),
            Glass(child: Pill('Android', icon: CupertinoIcons.hammer_fill)),
          ],
        ),
        SizedBox(height: t.space16),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _PercentTitle(title: 'Progress', suffix: '% done', value: _done),
              SizedBox(height: t.space12),
              ValueListenableBuilder<double>(
                valueListenable: _done,
                builder: (BuildContext context, double done, _) => GlassSlider(
                  value: done,
                  activeColor: s.controlColor,
                  onChanged: (double v) => _updateSliderValue(_done, v),
                ),
              ),
              SizedBox(height: t.space12),
              ValueListenableBuilder<int>(
                valueListenable: _span,
                builder: (BuildContext context, int span, _) =>
                    GlassSegmentedControl<int>(
                      children: const <int, Widget>{
                        0: SegmentLabel('Day'),
                        1: SegmentLabel('Week'),
                        2: SegmentLabel('Month'),
                      },
                      groupValue: span,
                      tint: s.segmentTint,
                      onValueChanged: (int v) => _span.value = v,
                    ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PercentTitle extends StatefulWidget {
  const _PercentTitle({
    required this.title,
    required this.suffix,
    required this.value,
  });

  final String title;
  final String suffix;
  final ValueNotifier<double> value;

  @override
  State<_PercentTitle> createState() => _PercentTitleState();
}

class _PercentTitleState extends State<_PercentTitle> {
  late int _percent = (widget.value.value * 100).round();

  @override
  void initState() {
    super.initState();
    widget.value.addListener(_sync);
  }

  @override
  void didUpdateWidget(_PercentTitle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      oldWidget.value.removeListener(_sync);
      widget.value.addListener(_sync);
      _sync();
    }
  }

  @override
  void dispose() {
    widget.value.removeListener(_sync);
    super.dispose();
  }

  void _sync() {
    final int next = (widget.value.value * 100).round();
    if (next != _percent) {
      setState(() => _percent = next);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PanelTitle(widget.title, subtitle: '$_percent${widget.suffix}');
  }
}

/// SETTINGS: switches and a slider on a panel.
class _Settings extends StatefulWidget {
  const _Settings();

  @override
  State<_Settings> createState() => _SettingsState();
}

class _SettingsState extends State<_Settings> {
  final Map<String, ValueNotifier<bool>> _on = <String, ValueNotifier<bool>>{
    'Wi-Fi': ValueNotifier<bool>(true),
    'Bluetooth': ValueNotifier<bool>(false),
    'Airplane Mode': ValueNotifier<bool>(false),
  };
  final ValueNotifier<double> _volume = ValueNotifier<double>(0.5);

  @override
  void dispose() {
    for (final ValueNotifier<bool> notifier in _on.values) {
      notifier.dispose();
    }
    _volume.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final AppSettings s = AppScope.of(context);
    return Panel(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (final String name in _on.keys) ...<Widget>[
            ValueListenableBuilder<bool>(
              valueListenable: _on[name]!,
              builder: (BuildContext context, bool on, _) => Row(
                children: <Widget>[
                  Expanded(
                    child: PanelTitle(name, subtitle: on ? 'On' : 'Off'),
                  ),
                  SizedBox(width: t.space8),
                  GlassSwitch(
                    value: on,
                    activeColor: s.controlColor,
                    onChanged: (bool v) => _on[name]!.value = v,
                  ),
                ],
              ),
            ),
            SizedBox(height: t.space12),
          ],
          _SliderRow(
            icon: CupertinoIcons.speaker_2_fill,
            label: 'Volume',
            child: ValueListenableBuilder<double>(
              valueListenable: _volume,
              builder: (BuildContext context, double volume, _) => GlassSlider(
                value: volume,
                activeColor: s.controlColor,
                onChanged: (double v) => _updateSliderValue(_volume, v),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// UPDATES: news on small glass, one item a line, wrapping when long.
class _Updates extends StatelessWidget {
  const _Updates();

  static const List<(String, IconData)> _news = <(String, IconData)>[
    ('liquidum 1.0.3: the whole kit in one app', CupertinoIcons.sparkles),
    (
      'A new gradient engine with four palettes',
      CupertinoIcons.paintbrush_fill,
    ),
    (
      'Settings: tune the glass live, saved for next time',
      CupertinoIcons.slider_horizontal_3,
    ),
    (
      'The segmented selection is glassy at rest',
      CupertinoIcons.checkmark_seal_fill,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (var i = 0; i < _news.length; i++) ...<Widget>[
          if (i > 0) SizedBox(height: t.space8),
          // Half of a one-line label's 44pt: a capsule on one line, a
          // rounded rectangle when it wraps.
          Glass(
            radius: t.radiusPhoto,
            child: Pill(_news[i].$1, icon: _news[i].$2, wrap: true),
          ),
        ],
      ],
    );
  }
}

/// A round coloured badge with a white icon (liquidum's showcase
/// `_Badge`).
class _Badge extends StatelessWidget {
  const _Badge({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    return Container(
      width: t.badge,
      height: t.badge,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Icon(icon, size: t.iconBadge, color: t.colors.onColor),
    );
  }
}

/// A slider with its icon before it (liquidum's showcase `_SliderRow`);
/// the icon names the slider to screen readers.
class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.icon,
    required this.label,
    required this.child,
  });

  final IconData icon;
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    return Row(
      children: <Widget>[
        Icon(
          icon,
          size: t.iconRow,
          color: t.colors.secondaryLabel.resolveFrom(context),
          semanticLabel: label,
        ),
        SizedBox(width: t.space12),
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

  final String name;
  final bool on;
  final Color? activeColor;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final AppColors c = t.colors;
    final (IconData icon, Color color) = switch (name) {
      'Floor Lamp' => (CupertinoIcons.lightbulb_fill, c.amber),
      'Ceiling Fan' => (CupertinoIcons.wind, c.teal),
      'Blinds' => (CupertinoIcons.sun_haze_fill, c.indigo),
      _ => (CupertinoIcons.lock_fill, c.green),
    };
    return Glass(
      radius: t.radiusGroup,
      interactive: true,
      child: Padding(
        padding: EdgeInsets.all(t.space16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                _Badge(icon: icon, color: on ? color : c.gray),
                const Spacer(),
                GlassSwitch(
                  value: on,
                  activeColor: activeColor,
                  onChanged: onChanged,
                ),
              ],
            ),
            SizedBox(height: t.space12),
            PanelTitle(name, subtitle: on ? 'On' : 'Off'),
          ],
        ),
      ),
    );
  }
}
