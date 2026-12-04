// Helpers taken from the kit's own showcase (example/lib/showcase/art.dart
// and studio.dart): photos, captions, and labels in the colors of the glass
// under them.
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:liquidum/liquidum.dart';

/// One of the photos (`assets/photos`, from Unsplash: see
/// `assets/photos/CREDITS.md`), filling its box.
class Photo extends StatelessWidget {
  const Photo(this.name, {super.key, this.radius = 0});

  final String name;

  /// Rounds its corners (continuous, as iOS's).
  final double radius;

  @override
  Widget build(BuildContext context) {
    final Widget image = Image.asset(
      'assets/photos/$name.jpg',
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      gaplessPlayback: true,
    );
    if (radius == 0) {
      return image;
    }
    return ClipRSuperellipse(
      borderRadius: BorderRadius.circular(radius),
      child: image,
    );
  }
}

/// An icon and a short text in the colors of the small glass under them:
/// black on light glass and white on dark, turning with it as it adapts to
/// what is behind it.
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
      return _row(fixed == Brightness.dark ? 1 : 0);
    }
    return GlassBrightness(
      builder: (BuildContext context, double dark, Widget? child) =>
          _row(dark),
    );
  }

  Widget _row(double dark) {
    final Color color = Color.lerp(
      const Color(0xFF000000),
      const Color(0xFFFFFFFF),
      dark,
    )!;
    return Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
            ],
            if (wrap) Flexible(child: _text(color)) else _text(color),
          ],
        );
  }

  Widget _text(Color color) => Text(
    text,
    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: color),
  );
}

/// A label inside a capsule of small glass.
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
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
      child: GlassLabel(
        text,
        icon: icon,
        wrap: wrap,
        brightness: brightness,
      ),
    );
  }
}

/// A caption over the background.
class Caption extends StatelessWidget {
  const Caption(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      // 24pt from what is above (another group), 8pt to what it names.
      padding: const EdgeInsetsDirectional.fromSTEB(4, 24, 0, 8),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.4,
          color: Color(0xE6FFFFFF),
        ),
      ),
    );
  }
}

/// A title and a subtitle, in the label colors (for text on large glass,
/// which follows the system's light or dark).
class TitleText extends StatelessWidget {
  const TitleText(this.title, this.subtitle, {super.key});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          title,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: CupertinoColors.label.resolveFrom(context),
          ),
        ),
        Text(
          subtitle,
          style: TextStyle(
            fontSize: 14,
            color: CupertinoColors.secondaryLabel.resolveFrom(context),
          ),
        ),
      ],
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
  Widget build(BuildContext context) =>
      FittedBox(fit: BoxFit.scaleDown, child: Text(text));
}
