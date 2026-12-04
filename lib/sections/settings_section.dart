// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:liquidum/liquidum.dart';
import 'package:liquidum/liquidum_debug.dart' show GlassTabBarOptics;

import '../gradient/gradient.dart';
import '../settings/app_settings.dart';
import '../widgets/art.dart';
import '../widgets/section_page.dart';

/// Part 10 — Settings: everything here changes the app live (every section
/// reads [AppSettings]) and is saved with `shared_preferences`.
///
/// The kit has no API for the glass's thickness, blur, light intensity,
/// chromatic aberration, index of refraction or light angle: its optics are
/// measured from UIKit and fixed. What it offers is here: its styles,
/// tints, light and dark, Reduce Transparency and Increase Contrast, the
/// tab bar's colors and decorations, and the switches of its comparison
/// harness (`liquidum_debug.dart`) that turn each optical stage of the tab
/// bar's glass on or off. See BUILD_CHECKLIST.md, Part 10.
class SettingsSection extends StatelessWidget {
  const SettingsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final AppSettings s = AppScope.of(context);
    return SectionPage(
      title: 'Settings',
      actions: <GlassBarItem>[
        GlassBarItem(label: 'Reset', onPressed: () => _confirmReset(context, s)),
      ],
      children: <Widget>[
        const _Preview(),
        Columns(
          children: <Widget>[
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Caption('Background'),
                _Card(
                  children: <Widget>[
                    _Toggle(
                      label: 'Gradient',
                      detail: 'the animated background, behind everything',
                      value: s.gradient,
                      onChanged: (bool v) => s.gradient = v,
                    ),
                    _Choice<GradientPalette>(
                      label: 'Palette',
                      value: s.palette,
                      options: <GradientPalette, String>{
                        for (final GradientPalette p in GradientPalette.all)
                          p: p.name,
                      },
                      onChanged: (GradientPalette p) => s.palette = p,
                    ),
                    _SliderRow(
                      label: 'Drift speed',
                      value: s.speed,
                      min: 0,
                      max: 3,
                      text: '${s.speed.toStringAsFixed(1)}\u00d7',
                      onChanged: (double v) => s.speed = v,
                    ),
                  ],
                ),
                const Caption('Glass'),
                _Card(
                  children: <Widget>[
                    _Choice<GlassStyle>(
                      label: 'Style',
                      value: s.glassStyle,
                      options: const <GlassStyle, String>{
                        GlassStyle.regular: 'Regular',
                        GlassStyle.clear: 'Clear',
                      },
                      onChanged: (GlassStyle v) => s.glassStyle = v,
                    ),
                    _Choice<int>(
                      label: 'Light or dark',
                      value: _brightnessIndex(s.glassBrightness),
                      options: _brightnessOptions,
                      onChanged: (int v) =>
                          s.glassBrightness = _brightnessOf(v),
                    ),
                    _Swatches(
                      label: 'Tint',
                      colors: AppSettings.glassTints,
                      selected: s.glassTintIndex,
                      onChanged: (int i) => s.glassTintIndex = i,
                    ),
                    _Toggle(
                      label: 'Interactive',
                      detail: 'swells and glows under a finger',
                      value: s.glassInteractive,
                      onChanged: (bool v) => s.glassInteractive = v,
                    ),
                  ],
                ),
                const Caption('Optics · the kit\u2019s stages (tab bar)'),
                _Card(
                  children: <Widget>[
                    const _Note(
                      'The kit has no thickness, blur, light, aberration, '
                      'IOR or light-angle values to set: its optics are '
                      'measured from UIKit. Its own harness can switch each '
                      'stage of the tab bar\u2019s glass on or off. Watch '
                      'the bar below as you do.',
                    ),
                    for (final (int bit, String label, String detail)
                        in _stages)
                      _Toggle(
                        label: label,
                        detail: detail,
                        value: (s.optics & bit) != 0,
                        onChanged: (bool v) =>
                            s.optics = v ? s.optics | bit : s.optics & ~bit,
                      ),
                  ],
                ),
                const Caption('Appearance and accessibility'),
                _Card(
                  children: <Widget>[
                    _Choice<int>(
                      label: 'Appearance',
                      value: _brightnessIndex(s.appearance),
                      options: const <int, String>{
                        0: 'System',
                        1: 'Light',
                        2: 'Dark',
                      },
                      onChanged: (int v) => s.appearance = _brightnessOf(v),
                    ),
                    _Choice<AppOrientation>(
                      label: 'Orientation',
                      value: s.orientation,
                      options: const <AppOrientation, String>{
                        AppOrientation.portrait: 'Portrait',
                        AppOrientation.landscape: 'Landscape',
                      },
                      onChanged: (AppOrientation v) => s.orientation = v,
                    ),
                    _Toggle(
                      label: 'Rotate with the device',
                      detail: 'follows the phone; off locks the orientation',
                      value: s.rotateWithDevice,
                      onChanged: (bool v) => s.rotateWithDevice = v,
                    ),
                    _Toggle(
                      label: 'Reduce Transparency',
                      detail: 'the bar\u2019s glass stops refracting',
                      value: s.reduceTransparency,
                      onChanged: (bool v) => s.reduceTransparency = v,
                    ),
                    _Toggle(
                      label: 'Increase Contrast',
                      detail: 'the bar\u2019s glass nearly white',
                      value: s.increaseContrast,
                      onChanged: (bool v) => s.increaseContrast = v,
                    ),
                    _Toggle(
                      label: 'Reduce Motion',
                      detail: 'the selection slides without a lens',
                      value: s.reduceMotion,
                      onChanged: (bool v) => s.reduceMotion = v,
                    ),
                    _Toggle(
                      label: 'Bold Text',
                      detail: 'heavier text, as the system\u2019s',
                      value: s.boldText,
                      onChanged: (bool v) => s.boldText = v,
                    ),
                    _Toggle(
                      label: 'Right to left',
                      detail: 'mirrors the bars and controls',
                      value: s.rtl,
                      onChanged: (bool v) => s.rtl = v,
                    ),
                  ],
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Caption('Tab bar'),
                _Card(
                  children: <Widget>[
                    _Swatches(
                      label: 'Selected',
                      colors: AppSettings.swatches,
                      selected: s.selectedColorIndex,
                      onChanged: (int i) => s.selectedColorIndex = i,
                    ),
                    _Swatches(
                      label: 'Unselected',
                      colors: AppSettings.swatches,
                      selected: s.unselectedColorIndex,
                      onChanged: (int i) => s.unselectedColorIndex = i,
                    ),
                    _Swatches(
                      label: 'Badge',
                      colors: AppSettings.swatches,
                      selected: s.badgeColorIndex,
                      onChanged: (int i) => s.badgeColorIndex = i,
                    ),
                    _Swatches(
                      label: 'Glass',
                      colors: AppSettings.swatches,
                      selected: s.glassColorIndex,
                      onChanged: (int i) => s.glassColorIndex = i,
                    ),
                    _Swatches(
                      label: 'Indicator (at rest)',
                      colors: AppSettings.swatches,
                      selected: s.indicatorColorIndex,
                      onChanged: (int i) => s.indicatorColorIndex = i,
                    ),
                    _Swatches(
                      label: 'Lens (moving)',
                      colors: AppSettings.swatches,
                      selected: s.lensColorIndex,
                      onChanged: (int i) => s.lensColorIndex = i,
                    ),
                    _Choice<int>(
                      label: 'Light or dark',
                      value: _brightnessIndex(s.barBrightness),
                      options: _brightnessOptions,
                      onChanged: (int v) => s.barBrightness = _brightnessOf(v),
                    ),
                    _Toggle(
                      label: 'Adaptive',
                      detail: 'follows what is behind it',
                      value: s.barAdaptive,
                      onChanged: (bool v) => s.barAdaptive = v,
                    ),
                    _Toggle(
                      label: 'Badges',
                      detail: 'on Tab Bar and Menus',
                      value: s.badges,
                      onChanged: (bool v) => s.badges = v,
                    ),
                    _Toggle(
                      label: 'Accessory',
                      detail: 'a now-playing capsule above the bar',
                      value: s.accessory,
                      onChanged: (bool v) => s.accessory = v,
                    ),
                    _Toggle(
                      label: 'Minimize on scroll',
                      detail: 'collapses as a page scrolls down',
                      value: s.minimizeOnScroll,
                      onChanged: (bool v) => s.minimizeOnScroll = v,
                    ),
                    _Toggle(
                      label: 'Bold labels',
                      detail: 'the tab bar\u2019s labels in bold',
                      value: s.boldLabels,
                      onChanged: (bool v) => s.boldLabels = v,
                    ),
                    _Optional(
                      label: 'Margin',
                      kit: 21,
                      value: s.barMargin,
                      max: 48,
                      onChanged: (double? v) => s.barMargin = v,
                    ),
                    _Optional(
                      label: 'Padding',
                      kit: 4,
                      value: s.barPadding,
                      max: 12,
                      onChanged: (double? v) => s.barPadding = v,
                    ),
                  ],
                ),
                const Caption('Controls'),
                _Card(
                  children: <Widget>[
                    _Choice<SegmentSelection>(
                      label: 'Segment at rest',
                      value: s.segmentSelection,
                      options: const <SegmentSelection, String>{
                        SegmentSelection.kit: 'Kit default',
                        SegmentSelection.glass: 'Translucent',
                      },
                      onChanged: (SegmentSelection v) =>
                          s.segmentSelection = v,
                    ),
                    _Swatches(
                      label: 'Switches and sliders',
                      colors: AppSettings.swatches,
                      selected: s.controlColorIndex,
                      onChanged: (int i) => s.controlColorIndex = i,
                    ),
                  ],
                ),
                const Caption('Buttons'),
                _Card(
                  children: <Widget>[
                    _Choice<GlassStyle>(
                      label: 'Style',
                      value: s.buttonStyle,
                      options: const <GlassStyle, String>{
                        GlassStyle.regular: 'Regular',
                        GlassStyle.clear: 'Clear',
                      },
                      onChanged: (GlassStyle v) => s.buttonStyle = v,
                    ),
                    _Choice<GlassButtonSize>(
                      label: 'Size',
                      value: s.buttonSize,
                      options: const <GlassButtonSize, String>{
                        GlassButtonSize.mini: 'Mini',
                        GlassButtonSize.small: 'Small',
                        GlassButtonSize.medium: 'Medium',
                        GlassButtonSize.large: 'Large',
                      },
                      onChanged: (GlassButtonSize v) => s.buttonSize = v,
                    ),
                    _Swatches(
                      label: 'Tint',
                      colors: AppSettings.swatches,
                      selected: s.buttonTintIndex,
                      onChanged: (int i) => s.buttonTintIndex = i,
                    ),
                    _Toggle(
                      label: 'Enabled',
                      detail: 'off shows the disabled look',
                      value: s.buttonsEnabled,
                      onChanged: (bool v) => s.buttonsEnabled = v,
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  static const List<(int, String, String)> _stages = <(int, String, String)>[
    (GlassTabBarOptics.platter, 'Material', 'refraction, frost (blur), color'),
    (GlassTabBarOptics.warp, 'Lens warp', 'samples pushed out near its edge'),
    (GlassTabBarOptics.inner, 'Lens refraction', 'and its material\u2019s tone'),
    (GlassTabBarOptics.dispersion, 'Chromatic dispersion', 'the lens\u2019s'),
    (GlassTabBarOptics.rim, 'Lit rims', 'the light on the edges'),
    (GlassTabBarOptics.rest, 'Resting selection', 'its tint'),
    (GlassTabBarOptics.content, 'Lifted content', 'the tab grown in the lens'),
    (GlassTabBarOptics.shadow, 'Shadows', 'of the platter and the lens'),
    (GlassTabBarOptics.press, 'Press', 'the wash and the fingertip glow'),
  ];

  static const Map<int, String> _brightnessOptions = <int, String>{
    0: 'Adapt',
    1: 'Light',
    2: 'Dark',
  };

  static int _brightnessIndex(Brightness? b) => switch (b) {
    null => 0,
    Brightness.light => 1,
    Brightness.dark => 2,
  };

  static Brightness? _brightnessOf(int i) => switch (i) {
    1 => Brightness.light,
    2 => Brightness.dark,
    _ => null,
  };

  static Future<void> _confirmReset(BuildContext context, AppSettings s) async {
    final GlassAlertAction? choice = await showGlassAlert(
      context: context,
      title: 'Reset Settings?',
      message: 'Every setting goes back to the kit\u2019s defaults.',
      actions: const <GlassAlertAction>[
        GlassAlertAction(label: 'Cancel', cancel: true),
        GlassAlertAction(label: 'Reset', destructive: true),
      ],
    );
    if (choice?.label == 'Reset') s.reset();
  }
}

/// The result, live: tuned glass, a segmented control, a switch, a slider
/// and a button over a photo.
class _Preview extends StatefulWidget {
  const _Preview();

  @override
  State<_Preview> createState() => _PreviewState();
}

class _PreviewState extends State<_Preview> {
  String _segment = 'SONGS';
  bool _on = true;
  double _level = 0.6;

  @override
  Widget build(BuildContext context) {
    final AppSettings s = AppScope.of(context);
    return Stage(
      photo: 'lisbon',
      height: 170,
      child: TunedGlass(
        radius: 28,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              GlassSegmentedControl<String>(
                tint: s.segmentTint,
                groupValue: _segment,
                onValueChanged: (String v) => setState(() => _segment = v),
                children: const <String, Widget>{
                  'SONGS': SegmentLabel('SONGS'),
                  'PROJECT': SegmentLabel('PROJECT'),
                  'SETTINGS': SegmentLabel('SETTINGS'),
                  'UPDATES': SegmentLabel('UPDATES'),
                },
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  GlassSwitch(
                    value: _on,
                    activeColor: s.controlColor,
                    onChanged: (bool v) => setState(() => _on = v),
                  ),
                  const SizedBox(width: 16),
                  // 220pt where there is the room; narrower in portrait.
                  Flexible(
                    child: SizedBox(
                      width: 220,
                      child: GlassSlider(
                        value: _level,
                        activeColor: s.controlColor,
                        onChanged: (double v) => setState(() => _level = v),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  GlassButton(
                    label: 'Button',
                    style: s.buttonStyle,
                    size: s.buttonSize,
                    tint: s.buttonTint,
                    onPressed: s.buttonsEnabled ? () {} : null,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A group of settings: a plain grouped section, no glass, as the kit's
/// showcase groups its settings-like rows (example/lib/showcase/plan.dart,
/// `_Group`). Each row has that showcase's row padding, 16, 8, 12, 8 (the
/// rows below keep 6pt of their own above and below).
class _Card extends StatelessWidget {
  const _Card({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Group(
      children: <Widget>[
        for (final Widget child in children)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 12, 2),
            child: child,
          ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, this.detail, required this.child});

  final String label;
  final String? detail;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: <Widget>[
          Expanded(
            child: detail == null
                ? Text(
                    label,
                    style: TextStyle(
                      fontSize: 16,
                      color: CupertinoColors.label.resolveFrom(context),
                    ),
                  )
                : TitleText(label, detail!),
          ),
          const SizedBox(width: 10),
          child,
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
    return _Row(
      label: label,
      detail: detail,
      child: GlassSwitch(value: value, onChanged: onChanged),
    );
  }
}

class _Choice<T extends Object> extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String label;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;

  // The kit's segment metrics (lib/src/controls/segmented.dart,
  // `_SegmentMetrics`): labels 13.45pt, medium when selected, 10pt each side.
  static final Map<String, double> _widths = <String, double>{};

  static const TextStyle _segment = TextStyle(
    fontSize: 13.45,
    fontWeight: FontWeight.w500,
  );

  @override
  Widget build(BuildContext context) {
    final AppSettings s = AppScope.of(context);
    final Widget control = GlassSegmentedControl<T>(
      tint: s.segmentTint,
      groupValue: value,
      onValueChanged: onChanged,
      children: <T, Widget>{
        for (final MapEntry<T, String> o in options.entries)
          o.key: SegmentLabel(o.value),
      },
    );
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    // Measured once per word, size and text scale: the page rebuilds on
    // every settings change (each frame of a slider drag), and laying the
    // words out again each time would be wasted work.
    double width(String text, TextStyle style) =>
        _widths['$text|${style.fontSize}|${style.fontWeight}|$scaler'] ??= () {
          final TextPainter p = TextPainter(
            text: TextSpan(text: text, style: style),
            textDirection: TextDirection.ltr,
            textScaler: scaler,
          )..layout();
          final double w = p.width;
          p.dispose();
          return w;
        }();

    var widest = 0.0;
    for (final String o in options.values) {
      final double w = width(o, _segment);
      if (w > widest) {
        widest = w;
      }
    }
    // The control's own width (each segment as wide as the widest label
    // plus 10pt each side), with 15% to spare for a phone's wider font.
    final double needed =
        (widest + 20) * options.length * 1.15 +
        10 +
        width(label, const TextStyle(fontSize: 16)) * 1.15;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) {
        if (needed <= c.maxWidth) {
          return _Row(label: label, child: control);
        }
        // Not enough room beside the label: the label on its own line and
        // the control the full width under it, 8pt apart.
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                label,
                style: TextStyle(
                  fontSize: 16,
                  color: CupertinoColors.label.resolveFrom(context),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(width: double.infinity, child: control),
            ],
          ),
        );
      },
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.text,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final String text;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppSettings s = AppScope.of(context);
    return _Row(
      label: '$label  $text',
      child: SizedBox(
        width: 200,
        child: GlassSlider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          activeColor: s.controlColor,
          onChanged: onChanged,
        ),
      ),
    );
  }
}

/// A length the kit has a default for: a switch to override it, and a
/// slider once it is.
class _Optional extends StatelessWidget {
  const _Optional({
    required this.label,
    required this.kit,
    required this.value,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final double kit;
  final double? value;
  final double max;
  final ValueChanged<double?> onChanged;

  @override
  Widget build(BuildContext context) {
    final double? v = value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _Toggle(
          label: '$label: ${v == null ? 'kit (${kit.round()}pt)' : '${v.round()}pt'}',
          detail: 'on to set it yourself',
          value: v != null,
          onChanged: (bool on) => onChanged(on ? kit : null),
        ),
        if (v != null)
          _SliderRow(
            label: label,
            value: v,
            min: 0,
            max: max,
            text: '${v.round()}pt',
            onChanged: (double x) => onChanged(x.roundToDouble()),
          ),
      ],
    );
  }
}

/// A row of color swatches; the first, null, is the kit's default.
class _Swatches extends StatelessWidget {
  const _Swatches({
    required this.label,
    required this.colors,
    required this.selected,
    required this.onChanged,
  });

  final String label;
  final List<Color?> colors;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final Color ring = CupertinoColors.label.resolveFrom(context);
    return _Row(
      label: label,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (var i = 0; i < colors.length; i++)
            Semantics(
              button: true,
              selected: i == selected,
              label: colors[i] == null ? 'Kit default' : 'Color ${i + 1}',
              // A 44pt target around each 28pt swatch.
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(i),
                child: Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  child: Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: colors[i] ?? const Color(0x00000000),
                    border: Border.all(
                      color: i == selected ? ring : ring.withValues(alpha: 0.3),
                      width: i == selected ? 2.5 : 1,
                    ),
                  ),
                  child: colors[i] == null
                      ? Text(
                          'A',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: ring,
                          ),
                        )
                      : null,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          height: 1.3,
          color: CupertinoColors.secondaryLabel.resolveFrom(context),
        ),
      ),
    );
  }
}
