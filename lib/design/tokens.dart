// The app's one token source (skill 18, `references/tokens.md`): every
// spacing, type size, weight, radius, size and colour the showcase lays out
// with, mounted once as a `ThemeExtension` and read with `context.tokens`.
// Widgets never hold a raw hex, radius or spacing; a value changes here.
//
// Where each value comes from (RULE 1: a Section B skill or liquidum, never
// taste):
//   spacing   skill 15 (8-pt grid: 4 for tight pairs, 8, 12, 16, 24, 32, 48;
//             the next level of grouping doubles the gap)
//   type      skill 10 (17pt body, nothing under 11pt) and skill 15 (one
//             family, at most four sizes and two weights): 22 / 17 / 15 / 13,
//             w400 and w600
//   radii     liquidum's showcase (panel 28, grouped list 26, photo tile 22)
//             and skill 20 (concentric: inner = outer - padding, 28 - 16 = 12)
//   sizes     skill 10 (44pt targets), skill 09 (600 breakpoint, 800 max
//             content width), liquidum's showcase (photo tile 200)
//   colours   liquidum's showcase and the app's existing palette only (no
//             colour invented here); the outline is skill 20's 1px at 10%
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
// The `ThemeExtension` mount the skill prescribes is Material's mechanism;
// only it is used (no Material widget, look or default anywhere).
// ignore: deprecated_member_use
import 'package:flutter/material.dart'
    show NoSplash, Theme, ThemeData, ThemeExtension;

/// The showcase's design tokens.
@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.colors,
  });

  /// The shipped tokens. One set: light and dark are the system's dynamic
  /// colours, resolved where they are used (no dark palette is invented).
  static const AppTokens standard = AppTokens(colors: AppColors());

  // Spacing (skill 15, the 8-pt grid).
  double get space4 => 4;
  double get space8 => 8;
  double get space12 => 12;
  double get space16 => 16;
  double get space24 => 24;
  double get space32 => 32;
  double get space48 => 48;

  // Type sizes (skills 10 and 15: four sizes).
  /// A group's title over content (liquidum's showcase `SectionTitle`).
  double get title => 22;

  /// Body text, row labels, panel titles (skill 10: 17pt body).
  double get body => 17;

  /// Text in small glass (liquidum's showcase `GlassLabel`), subtitles.
  double get label => 15;

  /// Captions, footers, secondary lines (skill 10: never under 11pt).
  double get caption => 13;

  /// A page's large title where the page draws its own (the Search tab):
  /// the kit's `GlassPage` large title, 34pt bold, -0.6 tracking
  /// (lib/src/bars/page.dart, and its showcase's search page), so it
  /// matches the large title of every other tab. Not one of the four
  /// content sizes: it is the kit's.
  double get largeTitle => 34;
  FontWeight get largeTitleWeight => FontWeight.w700;
  double get largeTitleTracking => -0.6;

  // Weights (skill 15: two).
  FontWeight get regular => FontWeight.w400;
  FontWeight get emphasis => FontWeight.w600;

  /// A caption's tracking (liquidum's showcase `_Caption`).
  double get captionTracking => 0.4;

  // Radii (liquidum's showcase; skill 20, concentric).
  /// A panel of glass (`showcase/home.dart`).
  double get radiusPanel => 28;

  /// A plain grouped list (`showcase/plan.dart`, `_Group`).
  double get radiusGroup => 26;

  /// A photo tile (`showcase/explore.dart`, `_PlaceTile`).
  double get radiusPhoto => 22;

  /// Something inside a panel: 28 - 16 of padding (skill 20).
  double get radiusInner => radiusPanel - space16;

  // Sizes.
  /// The smallest tap target (skill 10).
  double get target => 44;

  /// An icon in a row or a label (liquidum's showcase `GlassLabel`).
  double get iconSmall => 16;

  /// An icon in a badge (liquidum's showcase `_Badge`).
  double get iconBadge => 21;

  /// A checkmark circle in a list (liquidum's showcase packing list).
  double get iconCheck => 26;

  /// A colour swatch's side, and its ring when chosen (the app's Settings
  /// swatches).
  double get swatch => 28;
  double get ringSelected => 2.5;

  /// An icon beside a slider (liquidum's showcase `_SliderRow`).
  double get iconRow => 20;

  /// A coloured badge's side (liquidum's showcase `_Badge`).
  double get badge => 40;

  /// The now-playing accessory's album art and its corners (liquidum's
  /// playground `_NowPlaying`).
  double get nowPlayingArt => 30;
  double get radiusArt => 6;

  /// The hairline between rows of a grouped list (`showcase/plan.dart`).
  double get hairline => 0.5;

  /// An image's outline (skill 20: 1px).
  double get outline => 1;

  /// A photo tile's height (`showcase/explore.dart`, `_PlaceTile`).
  double get photoTile => 200;

  /// A label's padding in a capsule of small glass (liquidum's showcase
  /// `_Pill`: 18 by 11, so the capsule is 44pt high with 15pt text).
  EdgeInsets get pill => const EdgeInsets.symmetric(horizontal: 18, vertical: 11);

  /// A grouped row's padding (liquidum's showcase `plan.dart`, `_Row`).
  EdgeInsets get row => const EdgeInsets.fromLTRB(16, 8, 12, 8);

  /// The house pressable: scale and duration (skill 18,
  /// `references/pressable.md`).
  double get pressScale => 0.975;
  Duration get press => const Duration(milliseconds: 90);

  /// Wider than this, content goes side by side (skill 09).
  double get wide => 600;

  /// Content never grows wider than this (skill 09).
  double get contentMaxWidth => 800;

  /// The colours.
  final AppColors colors;

  /// The tokens in [context].
  static AppTokens of(BuildContext context) {
    final AppTokens? tokens = Theme.of(context).extension<AppTokens>();
    assert(tokens != null, 'AppTokens missing from ThemeData.extensions');
    return tokens!;
  }

  /// The theme the app mounts above its `CupertinoApp` (so the app's own
  /// `CupertinoTheme`, inside, still decides every Cupertino and kit look):
  /// the tokens, and no Material splash anywhere (skill 18,
  /// `references/pressable.md`).
  static final ThemeData theme = ThemeData(
    splashFactory: NoSplash.splashFactory,
    highlightColor: const Color(0x00000000),
    splashColor: const Color(0x00000000),
    hoverColor: const Color(0x00000000),
    extensions: const <ThemeExtension<dynamic>>[standard],
  );

  @override
  AppTokens copyWith({AppColors? colors}) =>
      AppTokens(colors: colors ?? this.colors);

  @override
  AppTokens lerp(ThemeExtension<AppTokens>? other, double t) =>
      other is AppTokens && t >= 0.5 ? other : this;
}

/// The colour roles. Every value is liquidum's (its showcase) or the app's
/// existing palette; the system's dynamic colours resolve light or dark.
@immutable
class AppColors {
  const AppColors();

  /// Text on large glass and grouped lists.
  CupertinoDynamicColor get label => CupertinoColors.label;
  CupertinoDynamicColor get secondaryLabel => CupertinoColors.secondaryLabel;
  CupertinoDynamicColor get separator => CupertinoColors.separator;

  /// A disclosure chevron (liquidum's showcase search page).
  CupertinoDynamicColor get tertiaryLabel => CupertinoColors.tertiaryLabel;

  /// A plain grouped list's fill (`showcase/plan.dart`).
  CupertinoDynamicColor get groupFill =>
      CupertinoColors.secondarySystemGroupedBackground;

  /// A caption straight on the background photo (liquidum's showcase
  /// `_Caption` over its photo).
  Color get onGradient => const Color(0xE6FFFFFF);

  /// Text in small glass: lerped from black (light glass) to white (dark
  /// glass) by `GlassBrightness` (liquidum's showcase `GlassLabel`).
  Color get onLightGlass => const Color(0xFF000000);
  Color get onDarkGlass => const Color(0xFFFFFFFF);

  /// White on a coloured badge or a photo.
  Color get onColor => const Color(0xFFFFFFFF);

  /// Secondary white on a photo (the app's existing value).
  Color get onColorSecondary => const Color(0xCCFFFFFF);

  /// An image's 1px outline at 10% (skill 20), black on light and white on
  /// dark.
  CupertinoDynamicColor get outline =>
      const CupertinoDynamicColor.withBrightness(
        color: Color(0x1A000000),
        darkColor: Color(0x1AFFFFFF),
      );

  /// Nothing.
  Color get clear => const Color(0x00000000);

  /// Accents, from liquidum's showcase: its orange (tinted buttons, the
  /// warmth slider) and its amber (the lamp badge).
  Color get orange => const Color(0xFFFF8D28);
  Color get amber => const Color(0xFFFFB340);

  /// The orange as a glass tint, at 70% (the app's `glassTints`).
  Color get orangeTint => const Color(0xB3FF8D28);

  /// Device badges (liquidum's showcase `home.dart`).
  Color get teal => const Color(0xFF30B0C7);
  Color get indigo => const Color(0xFF5E5CE6);
  Color get green => const Color(0xFF34C759);
  Color get gray => const Color(0xFF8E8E93);

  /// The kit's tab bar colours, which it does not export, mirrored for the
  /// two-row tab host: its badge, `GlassTabBarStyle.systemRed` (UIKit's
  /// systemRed), and its unselected tab (`TabContent`), light and dark.
  CupertinoDynamicColor get tabBadge =>
      const CupertinoDynamicColor.withBrightness(
        color: Color(0xFFFF383C),
        darkColor: Color(0xFFFF4245),
      );
  CupertinoDynamicColor get tabUnselected =>
      const CupertinoDynamicColor.withBrightness(
        color: Color(0xFF191919),
        darkColor: Color(0xFFF3F3F3),
      );

  /// The now-playing art's gradient (liquidum's playground `_NowPlaying`,
  /// its album 7).
  Color get artFrom => const HSVColor.fromAHSV(1, 282, 0.75, 0.95).toColor();
  Color get artTo => const HSVColor.fromAHSV(1, 342, 0.9, 0.55).toColor();

  /// The tab-bar demo's custom colours (the app's existing values).
  Color get demoIndicator => const Color(0x4D5E5CE6);
  Color get demoLens => const Color(0x99FF2D55);
  Color get demoTile => const Color(0xC21C1C24);
  Color get demoShadow => const Color(0x33000000);
  Color get purple => const Color(0xFFBF5AF2);
  Color get demoRow => const Color(0xF2FFFFFF);

  /// The rim colours the Glass section's tint picker offers (the app's
  /// existing values).
  List<Color> get rims => const <Color>[
    Color(0xFFFFFFFF),
    Color(0xFFFFE066),
    Color(0xFF7CF5FF),
    Color(0xFFFF8FAB),
    Color(0xFFB9FBC0),
  ];

  /// The dark ink of the Glass section's swatch (the app's existing value).
  Color get ink => const Color(0xFF14121F);
}

/// `context.tokens`: the one accessor (skill 18).
extension AppTokensX on BuildContext {
  AppTokens get tokens => AppTokens.of(this);
}
