// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:liquidum/liquidum.dart';
import 'package:liquidum/liquidum_debug.dart' show GlassTabBarOptics;

import '../debug/rebuild_counter.dart';
import '../settings/app_settings.dart';
import '../design/tokens.dart';
import '../widgets/art.dart';
import '../widgets/pressable.dart';
import '../widgets/section_page.dart';

/// Settings: everything here changes the app live (every section
/// reads [AppSettings]) and is saved with `shared_preferences`.
///
/// The kit has no API for the glass's thickness, blur, light intensity,
/// chromatic aberration, index of refraction or light angle: its optics are
/// measured from UIKit and fixed. What it offers is here: its styles,
/// tints, light and dark, Reduce Transparency and Increase Contrast, the
/// tab bar's colors and decorations, and the switches of its comparison
/// harness (`liquidum_debug.dart`) that turn each optical stage of the tab
/// bar's glass on or off. See BUILD_CHECKLIST.md, Part 10.
///
/// Laid out as iOS's Settings and the kit's showcase's Plan tab: a live
/// preview on glass, then plain grouped lists (example/lib/showcase/
/// plan.dart, `_Group`) of 17pt rows, a choice's segments under its label.
///
/// ```text
/// compact                          regular
/// Settings               (Reset)   Settings                       (Reset)
/// PREVIEW                          PREVIEW
/// [[SONGS|PROJECT|..] (o) --- (B)] [[SONGS | PROJECT | ...] (o) ---- (B)]
/// GLASS                            TAB BAR
/// [Style                           [Badges               (on)]
/// [[Regular|Clear]]                ...
/// APPEARANCE AND ACCESSIBILITY / CONTROLS / BUTTONS / OPTICS,
/// one under the other              side by side
/// ```
class SettingsSection extends StatelessWidget {
  const SettingsSection({super.key});

  @override
  Widget build(BuildContext context) {
    RebuildCounter.record(SettingsSection);
    final AppSettings s = AppScope.of(context);
    return SectionPage(
      title: 'Settings',
      actions: <GlassBarItem>[
        GlassBarItem(label: 'Reset', onPressed: () => _confirmReset(context, s)),
      ],
      slots: <SectionSlot>[
        SectionSlot.single(
          (BuildContext context) =>
              const Block(caption: 'Preview', child: _Preview()),
        ),
        // Round 8, Phase B: the Background block (Gradient toggle,
        // palette, drift speed) is gone with the animated gradient —
        // the background is the static photo now, not a setting.
        SectionSlot.single(
          (BuildContext context) => Block(
            caption: 'Glass',
            child: Group(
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
                  onChanged: (int v) => s.glassBrightness = _brightnessOf(v),
                ),
                _Swatches(
                  label: 'Tint',
                  colors: AppSettings.glassTints,
                  selected: s.glassTintIndex,
                  onChanged: (int i) => s.glassTintIndex = i,
                ),
                SwitchRow(
                  label: 'Interactive',
                  detail: 'Swells and glows under a finger',
                  value: s.glassInteractive,
                  onChanged: (bool v) => s.glassInteractive = v,
                ),
              ],
            ),
          ),
        ),
        SectionSlot.pair(
          (BuildContext context) => Block(
            caption: 'Tab bar',
            child: Group(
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
                  label: 'Indicator, at rest',
                  colors: AppSettings.swatches,
                  selected: s.indicatorColorIndex,
                  onChanged: (int i) => s.indicatorColorIndex = i,
                ),
                _Swatches(
                  label: 'Lens, while moving',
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
                SwitchRow(
                  label: 'Adaptive',
                  detail: 'Follows what is behind it',
                  value: s.barAdaptive,
                  onChanged: (bool v) => s.barAdaptive = v,
                ),
                SwitchRow(
                  label: 'Badges',
                  detail: 'On Tab Bar and Menus',
                  value: s.badges,
                  onChanged: (bool v) => s.badges = v,
                ),
                SwitchRow(
                  label: 'Accessory',
                  detail: 'A now-playing capsule above the bar',
                  value: s.accessory,
                  onChanged: (bool v) => s.accessory = v,
                ),
                SwitchRow(
                  label: 'Minimize on scroll',
                  detail: 'Collapses as a page scrolls down',
                  value: s.minimizeOnScroll,
                  onChanged: (bool v) => s.minimizeOnScroll = v,
                ),
                SwitchRow(
                  label: 'Bold labels',
                  detail: 'The tab bar\u2019s labels in bold',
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
          ),
          (BuildContext context) => Block(
            caption: 'Appearance and accessibility',
            child: Group(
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
                SwitchRow(
                  label: 'Rotate with the device',
                  detail: 'Follows the phone; off locks the orientation',
                  value: s.rotateWithDevice,
                  onChanged: (bool v) => s.rotateWithDevice = v,
                ),
                SwitchRow(
                  label: 'Reduce Transparency',
                  detail: 'The bar\u2019s glass stops refracting',
                  value: s.reduceTransparency,
                  onChanged: (bool v) => s.reduceTransparency = v,
                ),
                SwitchRow(
                  label: 'Increase Contrast',
                  detail: 'The bar\u2019s glass nearly white',
                  value: s.increaseContrast,
                  onChanged: (bool v) => s.increaseContrast = v,
                ),
                SwitchRow(
                  label: 'Reduce Motion',
                  detail: 'The selection slides without a lens',
                  value: s.reduceMotion,
                  onChanged: (bool v) => s.reduceMotion = v,
                ),
                SwitchRow(
                  label: 'Bold Text',
                  detail: 'Heavier text, as the system\u2019s',
                  value: s.boldText,
                  onChanged: (bool v) => s.boldText = v,
                ),
                SwitchRow(
                  label: 'Right to left',
                  detail: 'Mirrors the bars and controls',
                  value: s.rtl,
                  onChanged: (bool v) => s.rtl = v,
                ),
              ],
            ),
          ),
        ),
        SectionSlot.pair(
          (BuildContext context) => Block(
            caption: 'Controls',
            child: Group(
              children: <Widget>[
                _Choice<SegmentSelection>(
                  label: 'Segment at rest',
                  value: s.segmentSelection,
                  options: const <SegmentSelection, String>{
                    SegmentSelection.kit: 'Kit default',
                    SegmentSelection.glass: 'Translucent',
                  },
                  onChanged: (SegmentSelection v) => s.segmentSelection = v,
                ),
                _Swatches(
                  label: 'Switches and sliders',
                  colors: AppSettings.swatches,
                  selected: s.controlColorIndex,
                  onChanged: (int i) => s.controlColorIndex = i,
                ),
              ],
            ),
          ),
          (BuildContext context) => Block(
            caption: 'Buttons',
            child: Group(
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
                SwitchRow(
                  label: 'Enabled',
                  detail: 'Off shows the disabled look',
                  value: s.buttonsEnabled,
                  onChanged: (bool v) => s.buttonsEnabled = v,
                ),
              ],
            ),
          ),
        ),
        SectionSlot.single(
          (BuildContext context) => Block(
            caption: 'Optics: the kit\u2019s stages',
            footer: 'The kit has no thickness, blur, light, aberration, '
                'refraction index or light angle to set: its optics are '
                'measured from UIKit. Its own harness switches each stage of '
                'the tab bar\u2019s glass on or off: watch the bar as you do.',
            child: Group(
              children: <Widget>[
                for (final (int bit, String label, String detail) in _stages)
                  SwitchRow(
                    label: label,
                    detail: detail,
                    value: (s.optics & bit) != 0,
                    onChanged: (bool v) =>
                        s.optics = v ? s.optics | bit : s.optics & ~bit,
                  ),
              ],
            ),
          ),
        ),
        // measurement-fix 3: the master switch for ALL measurement work
        // (frames, rebuilds, the launch window, the panel's auto-open).
        // Stored, read at start-up before any recording, default ON; OFF
        // leaves the bubble and this switch as the way back in.
        SectionSlot.single(
          (BuildContext context) => Block(
            caption: 'Measurements',
            footer: 'The QA surface: frame and rebuild recording, the cold-'
                'launch window and the history panel with Copy/Save. Off '
                'records nothing at all — the bubble and this switch stay, '
                'so the way back in is always here.',
            child: Group(
              children: <Widget>[
                SwitchRow(
                  label: 'Record measurements',
                  detail: 'Frames, rebuilds and the history panel',
                  value: s.measurements,
                  onChanged: (bool v) => s.measurements = v,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  static const List<(int, String, String)> _stages = <(int, String, String)>[
    (GlassTabBarOptics.platter, 'Material', 'Refraction, frost (blur), colour'),
    (GlassTabBarOptics.warp, 'Lens warp', 'Samples pushed out near its edge'),
    (GlassTabBarOptics.inner, 'Lens refraction', 'And its material\u2019s tone'),
    (GlassTabBarOptics.dispersion, 'Chromatic dispersion', 'The lens\u2019s'),
    (GlassTabBarOptics.rim, 'Lit rims', 'The light on the edges'),
    (GlassTabBarOptics.rest, 'Resting selection', 'Its tint'),
    (GlassTabBarOptics.content, 'Lifted content', 'The tab grown in the lens'),
    (GlassTabBarOptics.shadow, 'Shadows', 'Of the platter and the lens'),
    (GlassTabBarOptics.press, 'Press', 'The wash and the fingertip glow'),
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

/// The result, live: tuned glass with a segmented control, a switch, a
/// slider and a button on it.
class _Preview extends StatefulWidget {
  const _Preview();

  @override
  State<_Preview> createState() => _PreviewState();
}

class _PreviewState extends State<_Preview> {
  final ValueNotifier<String> _segment = ValueNotifier<String>('SONGS');
  final ValueNotifier<bool> _on = ValueNotifier<bool>(true);
  final ValueNotifier<double> _level = ValueNotifier<double>(0.6);

  @override
  void dispose() {
    _segment.dispose();
    _on.dispose();
    _level.dispose();
    super.dispose();
  }

  void _setLevel(double v) {
    if (v == 0.0 || v == 1.0 || (v - _level.value).abs() >= 0.0005) {
      _level.value = v;
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final AppSettings s = AppScope.of(context);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          ValueListenableBuilder<String>(
            valueListenable: _segment,
            builder: (BuildContext context, String segment, _) =>
                GlassSegmentedControl<String>(
                  tint: s.segmentTint,
                  groupValue: segment,
                  onValueChanged: (String v) => _segment.value = v,
                  children: const <String, Widget>{
                    'SONGS': SegmentLabel('SONGS'),
                    'PROJECT': SegmentLabel('PROJECT'),
                    'SETTINGS': SegmentLabel('SETTINGS'),
                    'UPDATES': SegmentLabel('UPDATES'),
                  },
                ),
          ),
          SizedBox(height: t.space16),
          Row(
            children: <Widget>[
              ValueListenableBuilder<bool>(
                valueListenable: _on,
                builder: (BuildContext context, bool on, _) => GlassSwitch(
                  value: on,
                  activeColor: s.controlColor,
                  onChanged: (bool v) => _on.value = v,
                ),
              ),
              SizedBox(width: t.space16),
              Expanded(
                child: ValueListenableBuilder<double>(
                  valueListenable: _level,
                  builder: (BuildContext context, double level, _) =>
                      GlassSlider(
                        value: level,
                        activeColor: s.controlColor,
                        onChanged: _setLevel,
                      ),
                ),
              ),
              SizedBox(width: t.space16),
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
    );
  }
}

/// A row whose label sits over its control, the control the row's full
/// width: a choice of segments, a slider or swatches never squeezes its
/// label, at any width or text size.
class _Stacked extends StatelessWidget {
  const _Stacked({required this.label, this.value, required this.child});

  final String label;
  final String? value;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final String? value = this.value;
    return Padding(
      padding: t.row.copyWith(bottom: t.space12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: t.body,
                    fontWeight: t.regular,
                    color: t.colors.label.resolveFrom(context),
                  ),
                ),
              ),
              if (value != null)
                Text(
                  value,
                  style: TextStyle(
                    fontSize: t.body,
                    fontWeight: t.regular,
                    color: t.colors.secondaryLabel.resolveFrom(context),
                    // A number that changes as the slider moves (skill 21,
                    // tabular-figures).
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
            ],
          ),
          SizedBox(height: t.space8),
          child,
        ],
      ),
    );
  }
}

/// A choice of segments under its label.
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

  @override
  Widget build(BuildContext context) {
    final AppSettings s = AppScope.of(context);
    return _Stacked(
      label: label,
      child: GlassSegmentedControl<T>(
        tint: s.segmentTint,
        groupValue: value,
        onValueChanged: onChanged,
        children: <T, Widget>{
          for (final MapEntry<T, String> o in options.entries)
            o.key: SegmentLabel(o.value),
        },
      ),
    );
  }
}

/// A slider under its label, its value at the label's end.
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
    return _Stacked(
      label: label,
      value: text,
      child: GlassSlider(
        value: value.clamp(min, max),
        min: min,
        max: max,
        activeColor: s.controlColor,
        onChanged: onChanged,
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
        SwitchRow(
          label: label,
          detail: v == null
              ? 'The kit\u2019s ${kit.round()}pt; on to set it yourself'
              : 'Set by you',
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

/// Colour swatches under their label; the first, null, is the kit's
/// default. Each 28pt swatch has a 44pt target (skill 10).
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
    final AppTokens t = context.tokens;
    final Color ring = t.colors.label.resolveFrom(context);
    final Color faint = t.colors.separator.resolveFrom(context);
    return _Stacked(
      label: label,
      child: Wrap(
        children: <Widget>[
          for (var i = 0; i < colors.length; i++)
            Semantics(
              selected: i == selected,
              child: Pressable(
                semanticLabel: colors[i] == null
                    ? 'Kit default'
                    : 'Colour ${i + 1}',
                onPressed: () => onChanged(i),
                child: SizedBox.square(
                  dimension: t.target,
                  child: Center(
                    child: Container(
                      width: t.swatch,
                      height: t.swatch,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: colors[i] ?? t.colors.clear,
                        border: Border.all(
                          color: i == selected ? ring : faint,
                          width: i == selected ? t.ringSelected : t.outline,
                        ),
                      ),
                      child: colors[i] == null
                          ? ExcludeSemantics(
                              child: Text(
                                'A',
                                style: TextStyle(
                                  fontSize: t.caption,
                                  fontWeight: t.emphasis,
                                  color: ring,
                                ),
                              ),
                            )
                          : null,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
