// Helpers taken from the kit's own showcase (example/lib/showcase/art.dart
// and studio.dart): photos, and labels in the colours of the glass under
// them; on the design tokens.
import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:liquidum/liquidum.dart';

import '../design/tokens.dart';
import 'backdrop_keep_alive.dart';
import 'pressable.dart';

/// The photos in `assets/photos` (from Unsplash: see
/// `assets/photos/CREDITS.md`) shown at full size, for precaching at
/// start-up.
const List<String> photoNames = <String>[
  'fjords',
  'golden_gate',
  'lisbon',
  'neuschwanstein',
  'wanaka',
  'yosemite',
];

/// The photos shown as row thumbnails ([Photo.thumbnail]), for precaching
/// at start-up as [thumbnailAsset]s.
const List<String> thumbnailNames = <String>['aurora', 'fjords', 'milky_way'];

/// The app's background (Round 8, Phase B): one static photo behind the
/// whole scaffold, the way liquidum's showcase lays its photo
/// (`example/lib/showcase/home.dart`). The user picked it (2026-12-05);
/// it replaces the animated gradient. Full size — it is the first screen,
/// so it decodes during the launch, not at rest with the others.
const String backgroundPhotoName = 'milky_way';

/// The asset of photo [name].
AssetImage photoAsset(String name) => AssetImage('assets/photos/$name.jpg');

const int _backgroundSourceWidth = 1000;
const int _backgroundSourceHeight = 2170;

/// The app's background photo (`milky_way`, 1000×2170) capped to
/// [physicalSize] when the source asset is oversized on both axes for a
/// `BoxFit.cover` fill; returns the raw [AssetImage] when the display needs
/// the full source resolution (e.g. 1220×2712).
ImageProvider backgroundAsset(Size physicalSize) {
  final AssetImage raw = photoAsset(backgroundPhotoName);
  if (physicalSize.isEmpty) {
    return raw;
  }
  final double scale = math.max(
    physicalSize.width / _backgroundSourceWidth,
    physicalSize.height / _backgroundSourceHeight,
  );
  if (scale >= 1.0) {
    return raw;
  }
  return ResizeImage(
    raw,
    width: (scale * _backgroundSourceWidth).ceil(),
    allowUpscaling: false,
  );
}

/// Photo [name] decoded only as wide as a thumbnail needs (skill 02, sized
/// image decode). A thumbnail is a 44pt square (`AppTokens.target`); 176
/// pixels covers it at up to 4 pixels per point. Decoded at full size, a
/// 1000×2170 photo is 8.3 MB of memory for a 121-pixel square on the POCO X6
/// Pro. The aspect ratio is kept, so `BoxFit.cover` crops it as before.
ImageProvider thumbnailAsset(String name) =>
    ResizeImage(photoAsset(name), width: _thumbnailPixels);

const int _thumbnailPixels = 176;

/// One of the photos, filling its box. With a [radius], its corners are
/// continuous (as iOS's) and it gets skill 20's 1px outline at 10%, so a
/// light photo keeps its edge on a light page.
///
/// A photo is content here, never a stage built for glass: the
/// [semanticLabel] names what it shows; without one it is decorative.
class Photo extends StatelessWidget {
  const Photo(this.name, {super.key, this.radius, this.semanticLabel})
    : _thumbnail = false;

  /// The photo as a row thumbnail, decoded at a thumbnail's size
  /// ([thumbnailAsset]).
  const Photo.thumbnail(
    this.name, {
    super.key,
    this.radius,
    this.semanticLabel,
  }) : _thumbnail = true;

  final String name;
  final double? radius;
  final String? semanticLabel;
  final bool _thumbnail;

  @override
  Widget build(BuildContext context) {
    final ImageProvider provider;
    if (_thumbnail) {
      provider = thumbnailAsset(name);
    } else if (name == backgroundPhotoName) {
      MediaQuery.sizeOf(context);
      provider = backgroundAsset(View.of(context).physicalSize);
    } else {
      provider = photoAsset(name);
    }
    final Widget image = Image(
      image: provider,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      gaplessPlayback: true,
      semanticLabel: semanticLabel,
      excludeFromSemantics: semanticLabel == null,
    );
    final double? radius = this.radius;
    if (radius == null) {
      return image;
    }
    final AppTokens t = context.tokens;
    final ShapeBorder shape = RoundedSuperellipseBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(
        width: t.outline,
        color: t.colors.outline.resolveFrom(context),
        strokeAlign: BorderSide.strokeAlignInside,
      ),
    );
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: ShapeDecoration(shape: shape),
      child: ClipRSuperellipse(
        borderRadius: BorderRadius.circular(radius),
        child: image,
      ),
    );
  }
}

/// An icon and a short text in the colours of the small glass under them:
/// black on light glass and white on dark, turning with it as it adapts to
/// what is behind it (liquidum's showcase `GlassLabel`).
class GlassLabel extends StatelessWidget {
  const GlassLabel(
    this.text, {
    super.key,
    this.icon,
    this.wrap = false,
    this.brightness,
  });

  final String text;
  final IconData? icon;

  /// The glass's appearance, when it is set rather than read from what is
  /// behind it (`GlassBrightness`): the text takes it at once, and reads
  /// nothing.
  final Brightness? brightness;

  /// Wraps onto more lines when the width is too narrow for one. Only where
  /// the width is bounded.
  final bool wrap;

  @override
  Widget build(BuildContext context) {
    final Brightness? fixed = brightness;
    if (fixed != null) {
      return _row(context, fixed == Brightness.dark ? 1 : 0);
    }
    return GlassBrightness(
      builder: (BuildContext context, double dark, Widget? child) =>
          _row(context, dark),
    );
  }

  Widget _row(BuildContext context, double dark) {
    final AppTokens t = context.tokens;
    final Color color = Color.lerp(
      t.colors.onLightGlass,
      t.colors.onDarkGlass,
      dark,
    )!;
    final Widget label = Text(
      text,
      style: TextStyle(
        fontSize: t.label,
        fontWeight: t.emphasis,
        color: color,
        // A count in a label keeps its width as it changes (skill 21,
        // tabular-figures).
        fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
      ),
    );
    final IconData? icon = this.icon;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (icon != null) ...<Widget>[
          Icon(icon, size: t.iconSmall, color: color),
          SizedBox(width: t.space8),
        ],
        if (wrap) Flexible(child: label) else label,
      ],
    );
  }
}

/// A label inside a capsule of small glass (liquidum's showcase `_Pill`).
class Pill extends StatelessWidget {
  const Pill(
    this.text, {
    super.key,
    this.icon,
    this.wrap = false,
    this.brightness,
  });

  final String text;
  final IconData? icon;

  /// See [GlassLabel.brightness].
  final Brightness? brightness;

  /// See [GlassLabel.wrap].
  final bool wrap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: context.tokens.pill,
      child: GlassLabel(
        text,
        icon: icon,
        wrap: wrap,
        brightness: brightness,
      ),
    );
  }
}

/// A segment's label in a `GlassSegmentedControl`: the kit's text, scaled
/// down (never up) when a segment is narrower than its word, so a label is
/// never cut off with an ellipsis (a phone's own font can be wider than the
/// one the layout was measured with).
class SegmentLabel extends StatelessWidget {
  const SegmentLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    // Short words ('Small', 'Large', 'Day', 'SONGS' etc.) always fit inside
    // even the narrowest 4-segment row at 375pt / 1.2x text scale without
    // scaling down, so skip `FittedBox` (`RenderFittedBox` intrinsic + dry
    // layout pass) for them while preserving scale-down on longer labels
    // ('Medium', 'Very Large', 'PROJECT', 'SETTINGS', 'UPDATES' etc.).
    // The threshold (≤5) is conservative: at the narrowest viewport
    // (375pt, 4 segments → ~74pt content per segment) a 5-char word at
    // 13.45pt never exceeds the segment width, even for all-caps (verified
    // against `liquidum/lib/src/controls/segmented.dart:550,565,740-749`
    // intrinsic/dry-layout calls). Longer words keep `FittedBox` so no text
    // clips or overflows.
    if (text.length <= 5) {
      return Text(text, maxLines: 1, softWrap: false);
    }
    return FittedBox(fit: BoxFit.scaleDown, child: Text(text));
  }
}

/// A photo as content, with glass on it: liquidum's showcase featured card
/// (`explore.dart`, `_Featured`): a clear glass button at its top corner,
/// and a panel of glass along its bottom with a title, a line under it and
/// an action. The photo is a photo tile's height (200pt); its corners are
/// the panel's plus the 12pt between them (skill 20, concentric: 22 + 12).
class FeaturedPhoto extends StatelessWidget {
  const FeaturedPhoto({
    super.key,
    required this.photo,
    required this.title,
    required this.subtitle,
    required this.saved,
    required this.onSave,
    required this.action,
    required this.onAction,
    this.onOpen,
  });

  final String photo;
  final String title;
  final String subtitle;
  final bool saved;
  final VoidCallback onSave;
  final String action;
  final VoidCallback onAction;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final Widget image = Photo(
      photo,
      radius: t.radiusPhoto + t.space12,
      semanticLabel: title,
    );
    final VoidCallback? onOpen = this.onOpen;
    return SizedBox(
      height: t.photoTile,
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: SafeGlassBackdrop(
              child: onOpen == null
                  ? image
                  : Pressable(onPressed: onOpen, child: image),
            ),
          ),
          PositionedDirectional(
            top: t.space12,
            end: t.space12,
            child: GlassButton(
              icon: saved ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
              style: GlassStyle.clear,
              onPressed: onSave,
            ),
          ),
          PositionedDirectional(
            start: t.space12,
            end: t.space12,
            bottom: t.space12,
            child: Glass(
              radius: t.radiusPhoto,
              child: Padding(
                padding: EdgeInsetsDirectional.fromSTEB(
                  t.space16,
                  t.space12,
                  t.space12,
                  t.space12,
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            title,
                            style: TextStyle(
                              fontSize: t.body,
                              fontWeight: t.emphasis,
                              color: t.colors.label.resolveFrom(context),
                            ),
                          ),
                          Text(
                            subtitle,
                            style: TextStyle(
                              fontSize: t.label,
                              fontWeight: t.regular,
                              color: t.colors.secondaryLabel.resolveFrom(
                                context,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: t.space8),
                    GlassButton(
                      label: action,
                      prominent: true,
                      onPressed: onAction,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
