// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:liquidum/liquidum.dart';

import '../debug/rebuild_counter.dart';

/// The segmented control's selection at rest (`GlassSegmentedControl.tint`,
/// UIKit's `selectedSegmentTintColor`).
enum SegmentSelection {
  /// Translucent, so the resting pill shows the blurred content behind it
  /// (the kit: "a translucent one shows the blurred track through it"). The
  /// color is the kit's own measured translucent selection, UIKit's dark
  /// appearance's: (193, 193, 204) at 0.47.
  glass,

  /// The kit's default, as UIKit draws it: white in the light appearance, a
  /// translucent light gray in the dark.
  kit,
}

/// The orientation the app opens in, and keeps when it doesn't rotate with
/// the device.
enum AppOrientation { portrait, landscape }

/// Everything the Settings section changes, live. Every section reads it,
/// so a change shows at once everywhere.
class AppSettings extends ChangeNotifier {
  AppSettings();

  /// The colors offered for every color setting: none (the kit's default)
  /// and the swatches of the kit's own playground (`example/lib/playground.dart`).
  static const List<Color?> swatches = <Color?>[
    null,
    CupertinoColors.systemPink,
    CupertinoColors.systemOrange,
    CupertinoColors.systemGreen,
    CupertinoColors.systemPurple,
    Color(0xFF000000),
  ];

  /// Tints offered for glass: none, the kit's README's tinted glass
  /// (`Glass(tint: Color(0xB3FF8D28))`) and the playground's swatches.
  static const List<Color?> glassTints = <Color?>[
    null,
    Color(0xB3FF8D28),
    CupertinoColors.systemPink,
    CupertinoColors.systemGreen,
    CupertinoColors.systemPurple,
  ];

  /// The kit's translucent segmented selection (see [SegmentSelection.glass]).
  static const Color glassSelection = Color(0x78C1C1CC);

  // --- Background --------------------------------------------------------

  /// The color the kit's backgrounds (`GlassTabScaffold.backgroundColor`,
  /// `GlassPage.backgroundColor`) take: clear over the background photo
  /// layer, so the photo shows through.
  ///
  /// Clear, but [kitBackground]'s red, green and blue: `GlassPage`'s
  /// scroll-edge effect washes the content under its bars toward the
  /// page's background by its color alone (its shader takes the red, green
  /// and blue, not the alpha), so a clear black washed the top of every
  /// page 80% toward black.
  Color? pageBackground(Color kitBackground) => kitBackground.withAlpha(0);

  // --- Appearance and accessibility ---------------------------------------

  Brightness? _appearance;

  /// Light or dark for the whole app (the kit follows the system's
  /// appearance); null follows the system.
  Brightness? get appearance => _appearance;
  set appearance(Brightness? v) => _set(() => _appearance = v);

  AppOrientation _orientation = AppOrientation.portrait;

  /// The orientation the app opens in (portrait by default).
  AppOrientation get orientation => _orientation;
  set orientation(AppOrientation v) => _set(() => _orientation = v);

  bool _rotateWithDevice = true;

  /// Whether the app turns with the phone (portrait and landscape), as the
  /// system's auto-rotate allows; off locks it to [orientation].
  bool get rotateWithDevice => _rotateWithDevice;
  set rotateWithDevice(bool v) => _set(() => _rotateWithDevice = v);

  bool _rtl = false;
  bool get rtl => _rtl;
  set rtl(bool v) => _set(() => _rtl = v);

  bool _reduceMotion = false;

  /// Reduce Motion, on top of the system's: the kit reads it from
  /// `MediaQuery.disableAnimations`.
  bool get reduceMotion => _reduceMotion;
  set reduceMotion(bool v) => _set(() => _reduceMotion = v);

  bool _increaseContrast = false;

  /// Increase Contrast, on top of the system's (`MediaQuery.highContrast`).
  bool get increaseContrast => _increaseContrast;
  set increaseContrast(bool v) => _set(() => _increaseContrast = v);

  bool _boldText = false;
  bool get boldText => _boldText;
  set boldText(bool v) => _set(() => _boldText = v);

  bool _reduceTransparency = false;

  /// Reduce Transparency: Flutter doesn't report it, so the kit takes it as
  /// `reduceTransparency: true`.
  bool get reduceTransparency => _reduceTransparency;
  set reduceTransparency(bool v) => _set(() => _reduceTransparency = v);

  // --- Glass ---------------------------------------------------------------

  GlassStyle _glassStyle = GlassStyle.regular;
  GlassStyle get glassStyle => _glassStyle;
  set glassStyle(GlassStyle v) => _set(() => _glassStyle = v);

  int _glassTint = 0;

  /// An index into [glassTints].
  int get glassTintIndex => _glassTint;
  set glassTintIndex(int v) => _set(() => _glassTint = v);
  Color? get glassTint => glassTints[_glassTint];

  Brightness? _glassBrightness;

  /// Forces the tuned glass light or dark; null lets it adapt.
  Brightness? get glassBrightness => _glassBrightness;
  set glassBrightness(Brightness? v) => _set(() => _glassBrightness = v);

  bool _glassInteractive = false;
  bool get glassInteractive => _glassInteractive;
  set glassInteractive(bool v) => _set(() => _glassInteractive = v);

  // --- Buttons (as the kit's playground) ---------------------------------

  GlassStyle _buttonStyle = GlassStyle.regular;
  GlassStyle get buttonStyle => _buttonStyle;
  set buttonStyle(GlassStyle v) => _set(() => _buttonStyle = v);

  GlassButtonSize _buttonSize = GlassButtonSize.medium;
  GlassButtonSize get buttonSize => _buttonSize;
  set buttonSize(GlassButtonSize v) => _set(() => _buttonSize = v);

  int _buttonTint = 0;
  int get buttonTintIndex => _buttonTint;
  set buttonTintIndex(int v) => _set(() => _buttonTint = v);
  Color? get buttonTint => swatches[_buttonTint];

  bool _buttonsEnabled = true;
  bool get buttonsEnabled => _buttonsEnabled;
  set buttonsEnabled(bool v) => _set(() => _buttonsEnabled = v);

  // --- Controls -------------------------------------------------------------

  // The kit's own default, as every example of the kit uses the control
  // (README, showcase, playground: no tint).
  SegmentSelection _segmentSelection = SegmentSelection.kit;
  SegmentSelection get segmentSelection => _segmentSelection;
  set segmentSelection(SegmentSelection v) =>
      _set(() => _segmentSelection = v);

  /// What to pass as `GlassSegmentedControl.tint`.
  Color? get segmentTint => switch (_segmentSelection) {
    SegmentSelection.glass => glassSelection,
    SegmentSelection.kit => null,
  };

  int _controlColor = 0;

  /// An index into [swatches]: the switches' and sliders' `activeColor`.
  int get controlColorIndex => _controlColor;
  set controlColorIndex(int v) => _set(() => _controlColor = v);
  Color? get controlColor => swatches[_controlColor];

  // --- Tab bar (as the kit's playground) ---------------------------------

  int _selectedColor = 0;
  int get selectedColorIndex => _selectedColor;
  set selectedColorIndex(int v) => _set(() => _selectedColor = v);
  Color? get selectedColor => swatches[_selectedColor];

  int _unselectedColor = 0;
  int get unselectedColorIndex => _unselectedColor;
  set unselectedColorIndex(int v) => _set(() => _unselectedColor = v);
  Color? get unselectedColor => swatches[_unselectedColor];

  int _glassColor = 0;
  int get glassColorIndex => _glassColor;
  set glassColorIndex(int v) => _set(() => _glassColor = v);
  Color? get glassColor => swatches[_glassColor];

  int _indicatorColor = 0;

  /// The tab bar's selection at rest.
  int get indicatorColorIndex => _indicatorColor;
  set indicatorColorIndex(int v) => _set(() => _indicatorColor = v);
  Color? get indicatorColor => swatches[_indicatorColor];

  int _lensColor = 0;

  /// The tab bar's lens, while it moves.
  int get lensColorIndex => _lensColor;
  set lensColorIndex(int v) => _set(() => _lensColor = v);
  Color? get lensColor => swatches[_lensColor];

  Brightness? _barBrightness;
  Brightness? get barBrightness => _barBrightness;
  set barBrightness(Brightness? v) => _set(() => _barBrightness = v);

  bool _barAdaptive = true;
  bool get barAdaptive => _barAdaptive;
  set barAdaptive(bool v) => _set(() => _barAdaptive = v);

  bool _badges = true;
  bool get badges => _badges;
  set badges(bool v) => _set(() => _badges = v);

  bool _accessory = false;
  bool get accessory => _accessory;
  set accessory(bool v) => _set(() => _accessory = v);

  bool _minimizeOnScroll = false;
  bool get minimizeOnScroll => _minimizeOnScroll;
  set minimizeOnScroll(bool v) => _set(() => _minimizeOnScroll = v);

  int _badgeColor = 0;

  /// An index into [swatches]: the tab bar's `badgeColor`.
  int get badgeColorIndex => _badgeColor;
  set badgeColorIndex(int v) => _set(() => _badgeColor = v);
  Color? get badgeColor => swatches[_badgeColor];

  double? _barMargin;

  /// The tab bar's `barMargin` on every side; null keeps UIKit's 21pt.
  double? get barMargin => _barMargin;
  set barMargin(double? v) => _set(() => _barMargin = v);

  double? _barPadding;

  /// The tab bar's `barPadding` on every side; null keeps UIKit's 4pt.
  double? get barPadding => _barPadding;
  set barPadding(double? v) => _set(() => _barPadding = v);

  bool _boldLabels = false;

  /// Merges a bold weight into the tab bar's labels (its `labelStyle`).
  bool get boldLabels => _boldLabels;
  set boldLabels(bool v) => _set(() => _boldLabels = v);

  // --- Optics (the kit's debug hooks, for the tab bar) ---------------------

  int _optics = _allOptics;

  /// The tab bar's optical stages drawn, as a mask of
  /// `GlassTabBarOptics` bits (all by default: the bar as it ships).
  int get optics => _optics;
  set optics(int v) => _set(() => _optics = v);

  static const int _allOptics = 511;

  // --- Measurements (the master toggle, measurement-fix 3) ---------------

  bool _measurements = true;

  /// The master switch for ALL measurement work: frame capture, scenario
  /// runs, the launch window, auto-opening the history panel. Default ON;
  /// persisted, and read at start-up BEFORE any recording begins (the
  /// `apply` inside `SettingsStore.read` is where a stored `false` lands —
  /// [_set] hands every change to `RebuildCounter`, so the counter can
  /// never drift from this field). While false the DevTools bubble and
  /// this switch stay — the way back in.
  bool get measurements => _measurements;
  set measurements(bool v) => _set(() => _measurements = v);

  /// Every setting back to the kit's defaults.
  void reset() => _set(() {
    _appearance = null;
    _orientation = AppOrientation.portrait;
    _rotateWithDevice = true;
    _rtl = false;
    _reduceMotion = false;
    _increaseContrast = false;
    _boldText = false;
    _reduceTransparency = false;
    _glassStyle = GlassStyle.regular;
    _glassTint = 0;
    _glassBrightness = null;
    _glassInteractive = false;
    _buttonStyle = GlassStyle.regular;
    _buttonSize = GlassButtonSize.medium;
    _buttonTint = 0;
    _buttonsEnabled = true;
    _segmentSelection = SegmentSelection.kit;
    _controlColor = 0;
    _selectedColor = 0;
    _unselectedColor = 0;
    _glassColor = 0;
    _indicatorColor = 0;
    _lensColor = 0;
    _barBrightness = null;
    _barAdaptive = true;
    _badges = true;
    _accessory = false;
    _minimizeOnScroll = false;
    _badgeColor = 0;
    _barMargin = null;
    _barPadding = null;
    _boldLabels = false;
    _optics = _allOptics;
    _measurements = true;
  });

  // --- Persistence -----------------------------------------------------------

  /// The saved settings' format: 2 since the segmented control's default is
  /// the kit's.
  static const int version = 2;

  /// Every setting, as plain values (saved by `SettingsStore`).
  Map<String, Object?> toMap() => <String, Object?>{
    'version': version,
    'appearance': _appearance?.name,
    'orientation': _orientation.name,
    'rotateWithDevice': _rotateWithDevice,
    'rtl': _rtl,
    'reduceMotion': _reduceMotion,
    'increaseContrast': _increaseContrast,
    'boldText': _boldText,
    'reduceTransparency': _reduceTransparency,
    'glassStyle': _glassStyle.name,
    'glassTint': _glassTint,
    'glassBrightness': _glassBrightness?.name,
    'glassInteractive': _glassInteractive,
    'buttonStyle': _buttonStyle.name,
    'buttonSize': _buttonSize.name,
    'buttonTint': _buttonTint,
    'buttonsEnabled': _buttonsEnabled,
    'segmentSelection': _segmentSelection.name,
    'controlColor': _controlColor,
    'selectedColor': _selectedColor,
    'unselectedColor': _unselectedColor,
    'glassColor': _glassColor,
    'indicatorColor': _indicatorColor,
    'lensColor': _lensColor,
    'barBrightness': _barBrightness?.name,
    'barAdaptive': _barAdaptive,
    'badges': _badges,
    'accessory': _accessory,
    'minimizeOnScroll': _minimizeOnScroll,
    'badgeColor': _badgeColor,
    'barMargin': _barMargin,
    'barPadding': _barPadding,
    'boldLabels': _boldLabels,
    'optics': _optics,
    'measurements': _measurements,
  };

  /// Takes the settings in [map] (from [toMap]); anything missing or
  /// unreadable keeps its current value.
  void apply(Map<String, Object?> map) {
    T pick<T>(String key, T current) {
      final Object? v = map[key];
      return v is T ? v : current;
    }

    double? number(String key, double? current) {
      if (!map.containsKey(key)) return current;
      final Object? v = map[key];
      return v is num ? v.toDouble() : null;
    }

    E? named<E extends Enum>(List<E> values, String key, E? current) {
      if (!map.containsKey(key)) return current;
      final Object? v = map[key];
      for (final E e in values) {
        if (e.name == v) return e;
      }
      return null;
    }

    int index(String key, int current, int length) {
      final int v = pick<int>(key, current);
      return v >= 0 && v < length ? v : current;
    }

    _set(() {
      _appearance = named(Brightness.values, 'appearance', _appearance);
      _orientation =
          named(AppOrientation.values, 'orientation', _orientation) ??
          _orientation;
      _rotateWithDevice = pick('rotateWithDevice', _rotateWithDevice);
      _rtl = pick('rtl', _rtl);
      _reduceMotion = pick('reduceMotion', _reduceMotion);
      _increaseContrast = pick('increaseContrast', _increaseContrast);
      _boldText = pick('boldText', _boldText);
      _reduceTransparency = pick('reduceTransparency', _reduceTransparency);
      _glassStyle =
          named(GlassStyle.values, 'glassStyle', _glassStyle) ?? _glassStyle;
      _glassTint = index('glassTint', _glassTint, glassTints.length);
      _glassBrightness = named(
        Brightness.values,
        'glassBrightness',
        _glassBrightness,
      );
      _glassInteractive = pick('glassInteractive', _glassInteractive);
      _buttonStyle =
          named(GlassStyle.values, 'buttonStyle', _buttonStyle) ??
          _buttonStyle;
      _buttonSize =
          named(GlassButtonSize.values, 'buttonSize', _buttonSize) ??
          _buttonSize;
      _buttonTint = index('buttonTint', _buttonTint, swatches.length);
      _buttonsEnabled = pick('buttonsEnabled', _buttonsEnabled);
      // Saved before version 2, the selection was the old default (a
      // translucent pill the kit only draws in the dark): the kit's
      // default now, as the kit's examples use it.
      if (pick<int>('version', 1) >= 2) {
        _segmentSelection =
            named(
              SegmentSelection.values,
              'segmentSelection',
              _segmentSelection,
            ) ??
            _segmentSelection;
      }
      _controlColor = index('controlColor', _controlColor, swatches.length);
      _selectedColor = index('selectedColor', _selectedColor, swatches.length);
      _unselectedColor = index(
        'unselectedColor',
        _unselectedColor,
        swatches.length,
      );
      _glassColor = index('glassColor', _glassColor, swatches.length);
      _indicatorColor = index(
        'indicatorColor',
        _indicatorColor,
        swatches.length,
      );
      _lensColor = index('lensColor', _lensColor, swatches.length);
      _barBrightness = named(Brightness.values, 'barBrightness', _barBrightness);
      _barAdaptive = pick('barAdaptive', _barAdaptive);
      _badges = pick('badges', _badges);
      _accessory = pick('accessory', _accessory);
      _minimizeOnScroll = pick('minimizeOnScroll', _minimizeOnScroll);
      _badgeColor = index('badgeColor', _badgeColor, swatches.length);
      _barMargin = number('barMargin', _barMargin);
      _barPadding = number('barPadding', _barPadding);
      _boldLabels = pick('boldLabels', _boldLabels);
      _optics = pick('optics', _optics) & _allOptics;
      // Missing from an older save keeps the default: ON.
      _measurements = pick('measurements', _measurements);
    });
  }

  void _set(VoidCallback change) {
    change();
    // The counter's master switch follows every change through here —
    // setters, apply (the start-up read) and reset alike — so the stored
    // setting and the recording can never disagree.
    RebuildCounter.setMeasurementOn(_measurements);
    notifyListeners();
  }
}

/// Gives the [AppSettings] to the app.
class AppScope extends InheritedNotifier<AppSettings> {
  const AppScope({
    super.key,
    required AppSettings settings,
    required super.child,
  }) : super(notifier: settings);

  /// The settings, rebuilding [context] when they change.
  static AppSettings of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
