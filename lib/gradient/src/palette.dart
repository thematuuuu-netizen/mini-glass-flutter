import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';

/// The colors of an animated gradient: a [base] linear gradient, and the
/// colors of the soft radial [blobs] that drift over it.
///
/// Palettes are layered, many-colored and harmonious, in the spirit of
/// Grabient (grabient.com): never a flat two-color blend.
@immutable
class GradientPalette {
  /// A palette named [name].
  const GradientPalette({
    required this.name,
    required this.base,
    required this.blobs,
  }) : assert(base.length >= 2, 'A base gradient needs two colors.'),
       assert(blobs.length >= 1, 'A palette needs a blob color.');

  /// What the palette is called (shown in Settings, and used to save it).
  final String name;

  /// The base linear gradient's colors, from one corner to the other.
  final List<Color> base;

  /// The blobs' colors; blob `i` takes `blobs[i % blobs.length]`.
  final List<Color> blobs;

  /// Warm oranges and ambers, with a touch of magenta and gold.
  static const GradientPalette ember = GradientPalette(
    name: 'Ember',
    base: <Color>[
      Color(0xFF8C1C13),
      Color(0xFFE5481F),
      Color(0xFFFF8A00),
      Color(0xFFFFB703),
    ],
    blobs: <Color>[
      Color(0xFFFFD166),
      Color(0xFFFF4D6D),
      Color(0xFFFF7B00),
      Color(0xFFFFE29A),
      Color(0xFFD62828),
      Color(0xFFF77F00),
    ],
  );

  /// Deep violets and electric blues, with pink and cyan light.
  static const GradientPalette aurora = GradientPalette(
    name: 'Aurora',
    base: <Color>[
      Color(0xFF240046),
      Color(0xFF3A0CA3),
      Color(0xFF4361EE),
      Color(0xFF7209B7),
    ],
    blobs: <Color>[
      Color(0xFF4CC9F0),
      Color(0xFFF72585),
      Color(0xFF7B2FF7),
      Color(0xFF48BFE3),
      Color(0xFFB5179E),
      Color(0xFF80FFDB),
    ],
  );

  /// Teals and greens, with lime and ocean blue.
  static const GradientPalette lagoon = GradientPalette(
    name: 'Lagoon',
    base: <Color>[
      Color(0xFF013A3A),
      Color(0xFF0B7A75),
      Color(0xFF14B8A6),
      Color(0xFF2A9D8F),
    ],
    blobs: <Color>[
      Color(0xFFCAF97A),
      Color(0xFF06D6A0),
      Color(0xFF118AB2),
      Color(0xFFA7F3D0),
      Color(0xFF3A86FF),
      Color(0xFF2DD4BF),
    ],
  );

  /// Peach, rose and lilac.
  static const GradientPalette blossom = GradientPalette(
    name: 'Blossom',
    base: <Color>[
      Color(0xFF6A0572),
      Color(0xFFD9467C),
      Color(0xFFFF8E72),
      Color(0xFFFFC09F),
    ],
    blobs: <Color>[
      Color(0xFFFBC2EB),
      Color(0xFFA18CD1),
      Color(0xFFFF6A88),
      Color(0xFFFFE5B4),
      Color(0xFFFF99AC),
      Color(0xFF8E7DFF),
    ],
  );

  /// Every built-in palette, in order.
  static const List<GradientPalette> all = <GradientPalette>[
    ember,
    aurora,
    lagoon,
    blossom,
  ];

  /// The built-in palette called [name], or [ember].
  static GradientPalette named(String? name) => all.firstWhere(
    (GradientPalette p) => p.name == name,
    orElse: () => ember,
  );

  /// The palette [t] of the way from [a] to [b], color by color.
  static GradientPalette lerp(GradientPalette a, GradientPalette b, double t) {
    if (t <= 0) {
      return a;
    }
    if (t >= 1) {
      return b;
    }
    List<Color> mix(List<Color> x, List<Color> y) {
      final int n = x.length > y.length ? x.length : y.length;
      return <Color>[
        for (var i = 0; i < n; i++)
          Color.lerp(x[i % x.length], y[i % y.length], t)!,
      ];
    }

    return GradientPalette(
      name: t < 0.5 ? a.name : b.name,
      base: mix(a.base, b.base),
      blobs: mix(a.blobs, b.blobs),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is GradientPalette &&
      other.name == name &&
      listEquals(other.base, base) &&
      listEquals(other.blobs, blobs);

  @override
  int get hashCode =>
      Object.hash(name, Object.hashAll(base), Object.hashAll(blobs));
}
