import 'package:flutter/widgets.dart';

/// A tab's page that costs nothing while its tab is hidden.
///
/// The kit's tab scaffold keeps every visited tab's page mounted, offstage
/// with its tickers off (`TickerMode`), so each tab comes back as it was
/// left. But offstage pages are still laid out, and two things in the kit
/// do not look at whether a page is shown:
///
/// - Every glass and every `GlassBrightness` reads the backdrop under it
///   after each drawn frame (every 50ms and 250ms), hidden ones too. With
///   the gradients moving, frames are drawn all the time, so the glass of
///   every visited tab kept reading the backdrop.
/// - Glass reads its light or dark look from the most recently mounted
///   `GlassBackdrop` under it, shown or not: once another tab had been
///   visited, the glass of the shown page read that hidden page's last
///   picture instead of its own page.
///
/// While hidden, this maps the page to a single point far off screen (it is
/// not painted anyway): nothing on it lies under any backdrop, nor its own
/// backdrop under anything, so its glass stops reading and the shown
/// page's glass reads its own page. Shown, the transform is the identity: a
/// plain offset of zero, no layer, nothing changes in how it is drawn. The
/// page keeps its state, scroll position and pushed pages.
class Dormant extends StatelessWidget {
  const Dormant({super.key, required this.child});

  final Widget child;

  // Every point to one point, far away. Its determinant is 0: nothing is
  // painted or hit through it (it is offstage while hidden anyway).
  static final Matrix4 _away = Matrix4.diagonal3Values(0, 0, 1)
    ..setTranslationRaw(-1e6, -1e6, 0);

  @override
  Widget build(BuildContext context) {
    final bool shown = TickerMode.valuesOf(context).enabled;
    return Transform(
      transform: shown ? Matrix4.identity() : _away,
      child: child,
    );
  }
}
