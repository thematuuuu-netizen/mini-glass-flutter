// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:liquidum/liquidum.dart';

import '../gradient/gradient.dart';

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

  GradientPalette _palette = GradientPalette.ember;
  GradientPalette get palette => _palette;
  set palette(GradientPalette v) => _set(() => _palette = v);

  double _speed = 1;

  /// How fast the gradient drifts (1: a 60 s loop).
  double get speed => _speed;
  set speed(double v) => _set(() => _speed = v);

  // --- Appearance and accessibility ---------------------------------------

  Brightness? _appearance;

  /// Light or dark for the whole app (the kit follows the system's
  /// appearance); null follows the system.
  Brightness? get appearance => _appearance;
  set appearance(Brightness? v) => _set(() => _appearance = v);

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

  SegmentSelection _segmentSelection = SegmentSelection.glass;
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

  // --- Optics (the kit's debug hooks, for the tab bar) ---------------------

  int _optics = _allOptics;

  /// The tab bar's optical stages drawn, as a mask of
  /// `GlassTabBarOptics` bits (all by default: the bar as it ships).
  int get optics => _optics;
  set optics(int v) => _set(() => _optics = v);

  static const int _allOptics = 511;

  /// Every setting back to the kit's defaults.
  void reset() => _set(() {
    _palette = GradientPalette.ember;
    _speed = 1;
    _appearance = null;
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
    _segmentSelection = SegmentSelection.glass;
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
    _optics = _allOptics;
  });

  void _set(VoidCallback change) {
    change();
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
