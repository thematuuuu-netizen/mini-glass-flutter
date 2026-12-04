import 'package:flutter/widgets.dart';
import 'package:liquidum/liquidum.dart';

import '../debug/rebuild_counter.dart';
import 'tab_scope.dart';

/// A tab's page that exists only while its tab is shown: culling, as games
/// cull what is out of view.
///
/// The kit's tab scaffold builds a tab's page the first time it is shown
/// and then keeps it mounted, offstage with its tickers off (`TickerMode`).
/// Offstage pages are still laid out, and the kit's glass on them goes on
/// reading the backdrop after drawn frames (every glass and every
/// `GlassBrightness`), hidden or not; glass also reads its look from the
/// most recently mounted backdrop under it, shown or not.
///
/// So while its tab is hidden, this builds nothing: the page, its glass
/// and its backdrop are gone, and only the shown page costs anything. The
/// tab's navigator and route stay (the kit's), so the page's scroll
/// position comes back with it (its list's `PageStorageKey`); what it holds
/// in its own state starts afresh, as on a first visit.
class Dormant extends StatelessWidget {
  const Dormant({super.key, required this.tab, required this.child});

  /// The page's tab, by its index in the scaffold's tabs.
  final int tab;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    // The scaffold's selected tab (not the tickers: they also stop while a
    // page pushed over the whole app covers it, and the page must stay for
    // the bars' morph back).
    final GlassTabController tabs = TabScope.of(context);
    return ListenableBuilder(
      listenable: tabs,
      builder: (BuildContext context, Widget? child) {
        // Counted here (not in Dormant.build): this builder runs for every
        // mounted page on every tab change — the per-switch work the
        // profile must account for.
        RebuildCounter.record(Dormant);
        return tabs.index == tab ? child! : const SizedBox.shrink();
      },
      child: child,
    );
  }
}
