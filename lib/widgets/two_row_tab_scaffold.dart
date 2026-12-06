import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:liquidum/liquidum.dart';

import '../debug/rebuild_counter.dart';
import '../design/tokens.dart';
import 'backdrop_keep_alive.dart';

/// The portrait tab host: the app's tabs in two rows of the kit's
/// [GlassTabBar], one above the other, over the pages.
///
/// The kit has no two-row bar: its `GlassTabScaffold` lays every tab in one
/// `GlassTabBar` row, and with nine tabs on a phone held upright the labels
/// run into each other. Neither the kit's README, example nor docs show a
/// two-row bar, so the rows follow Apple's principles (legibility, one
/// clear hierarchy, a floating translucent layer over the content) with the
/// kit's own values:
/// - each row is the kit's `GlassTabBar`, untouched: its height
///   (`GlassTabBar.heightWith`), padding, press, lens and appearance;
/// - the bottom row holds four tabs and the search tab, the most the kit's
///   bar takes beside a search tab ("up to four, as in UIKit",
///   `GlassTab.search`); the top row the other five;
/// - the rows float where the kit floats its bar (21pt from the sides and
///   the bottom, `GlassTabScaffold`), one above the other with the kit's gap
///   between stacked bottom glass (`GlassTabBar.accessoryGap`, 8pt);
/// - the pages are laid out as the kit's scaffold lays them: under the bars,
///   over one `GlassBackdrop`, with the bars' room in their bottom padding;
///   one navigator per tab; the selected tab again goes back to its first
///   page; the search field lifts the bars over the keyboard; the bars
///   expand when the tab changes.
///
/// The kit's bar always rests its selection on one of its tabs, so the row
/// without the shown page keeps its last tab's resting pill, drawn in the
/// unselected color.
///
/// Badges show as small dots in this host ([dots]): the kit's badge is a
/// 20⅓pt capsule with text (`TabBadge`) and has no dot form, so the dots
/// are drawn over the bar, where the kit puts its badge (6pt below the top
/// of the row, overlapping the icon's trailing edge by 5pt, `TabContent`),
/// in the kit's badge color.
class TwoRowTabScaffold extends StatefulWidget {
  const TwoRowTabScaffold({
    super.key,
    required this.controller,
    required this.items,
    required this.pages,
    required this.topRow,
    this.searchController,
    this.searchPlaceholder = 'Search',
    this.dots = const <int>{},
    this.selectedColor,
    this.unselectedColor,
    this.badgeColor,
    this.brightness,
    this.adaptive = true,
    this.labelStyle,
    this.glassColor,
    this.indicatorColor,
    this.lensColor,
    this.backgroundColor,
    this.barMargin,
    this.barPadding,
    this.accessory,
    this.minimizeOnScroll = false,
    this.reduceTransparency = false,
  }) : assert(pages.length == items.length + 1);

  /// The selected tab: an index into [pages] (the last is the search tab's).
  final GlassTabController controller;

  /// The tabs, in order, without the search tab.
  final List<GlassTabItem> items;

  /// One page per item, then the search tab's page.
  final List<Widget> pages;

  /// How many of [items] go in the top row; the rest, and the search tab,
  /// in the bottom row.
  final int topRow;

  /// The search tab's field (see `GlassTab.search`).
  final TextEditingController? searchController;
  final String searchPlaceholder;

  /// The tabs (indices into [items]) that show a badge, as a dot.
  final Set<int> dots;

  // As `GlassTabScaffold`'s.
  final Color? selectedColor;
  final Color? unselectedColor;
  final Color? badgeColor;
  final Brightness? brightness;
  final bool adaptive;
  final TextStyle? labelStyle;
  final Color? glassColor;
  final Color? indicatorColor;
  final Color? lensColor;
  final Color? backgroundColor;
  final double? barMargin;
  final double? barPadding;
  final Widget? accessory;
  final bool minimizeOnScroll;
  final bool reduceTransparency;

  /// The dots' diameter. Not a kit or Apple value: the kit has no dot badge.
  static const double dotSize = 8;

  @override
  State<TwoRowTabScaffold> createState() => _TwoRowTabScaffoldState();
}

class _TwoRowTabScaffoldState extends State<TwoRowTabScaffold> {
  final List<GlobalKey<NavigatorState>> _navigators =
      <GlobalKey<NavigatorState>>[];
  final List<HeroController> _heroes = <HeroController>[];
  // A Navigator's configuration never changes for a tab. Cache the widget
  // itself so a scaffold rebuild only updates the active/inactive pop handler
  // around it; Flutter can then skip every hidden Navigator by identity.
  final List<Widget?> _navigatorPages = <Widget?>[];
  // Cache each tab slot's Offstage > TickerMode > ExcludeFocus > HeroMode
  // subtree so a tab switch only rebuilds the outgoing and incoming slots
  // (2x instead of 10x), and non-tab rebuilds rebuild 0 slots.
  final List<Widget?> _slotWidgets = <Widget?>[];
  final List<bool?> _slotActive = <bool?>[];
  final List<bool> _slotBuilt = <bool>[];
  final FocusNode _searchFocus = FocusNode();
  // Tabs whose navigator has been built, and is kept.
  final Set<int> _built = <int>{};

  // The tab each row rests its selection on while the other row holds the
  // shown page.
  late int _topRest = 0;
  late int _bottomRest = 0;

  bool _minimized = false;
  double _scrolled = 0;

  // As the kit's scaffold: how far a page scrolls before the bars turn.
  static const double _turn = 8;

  int get _search => widget.items.length;
  int get _index => widget.controller.index.clamp(0, _search);

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_changed);
    _searchFocus.addListener(_focusChanged);
    _remember();
  }

  @override
  void didUpdateWidget(TwoRowTabScaffold oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_changed);
      widget.controller.addListener(_changed);
    }
    if (!widget.minimizeOnScroll) {
      _minimized = false;
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    _searchFocus
      ..removeListener(_focusChanged)
      ..dispose();
    for (final HeroController hero in _heroes) {
      hero.dispose();
    }
    super.dispose();
  }

  void _focusChanged() => setState(() {});

  void _remember() {
    final int i = _index;
    if (i < widget.topRow) {
      _topRest = i;
    } else if (i < _search) {
      _bottomRest = i - widget.topRow;
    }
  }

  void _changed() {
    // The tab-switch measurement window (Fix Prompt 8, Phase 1).
    RebuildCounter.pulse('tab switch');
    setState(() {
      _minimized = false;
      _remember();
    });
  }

  void _select(int tab) => widget.controller.index = tab;

  // The selected tab again: back to its first page (as the kit's scaffold).
  void _reselect(int tab) {
    if (tab != _index) {
      _select(tab);
      return;
    }
    _navigators[tab].currentState?.popUntil((Route<dynamic> r) => r.isFirst);
  }

  bool _onScroll(ScrollUpdateNotification notification) {
    if (!widget.minimizeOnScroll ||
        notification.metrics.axis != Axis.vertical) {
      return false;
    }
    final double delta = notification.scrollDelta ?? 0;
    if (delta == 0) {
      return false;
    }
    if ((delta > 0) != (_scrolled > 0)) {
      _scrolled = 0;
    }
    _scrolled += delta;
    final ScrollMetrics m = notification.metrics;
    final bool atTop = m.pixels <= m.minScrollExtent;
    final bool minimize = atTop
        ? false
        : _scrolled > _turn
        ? true
        : _scrolled < -_turn
        ? false
        : _minimized;
    if (minimize != _minimized) {
      setState(() => _minimized = minimize);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    RebuildCounter.record(TwoRowTabScaffold);
    while (_navigators.length < widget.pages.length) {
      _navigators.add(GlobalKey<NavigatorState>());
      _heroes.add(HeroController());
      _navigatorPages.add(null);
      _slotWidgets.add(null);
      _slotActive.add(null);
      _slotBuilt.add(false);
    }
    // Subscribe ONLY to `viewPadding` (system safe area), never to unscoped
    // `MediaQuery.of(context)`. Keyboard `viewInsets` only matters for lifting
    // the bars when the search field itself is focused (`_searchFocus`), so
    // opening the keyboard in an Alert or page never rebuilds the scaffold,
    // the 10 tab slots, or either `GlassTabBar` (`didUpdateWidget -> _wake`).
    final EdgeInsets inset = MediaQuery.viewPaddingOf(context);
    final TextDirection direction = Directionality.of(context);
    final bool rtl = direction == TextDirection.rtl;
    // The kit scaffold's margin: 21pt from the sides and the bottom (13pt
    // into a home indicator's 34pt), clear of wider system insets.
    final EdgeInsets margin = widget.barMargin == null
        ? EdgeInsets.fromLTRB(
            21 + inset.left,
            0,
            21 + inset.right,
            math.max(21, inset.bottom - 13),
          )
        : EdgeInsets.all(widget.barMargin!);
    final EdgeInsets? padding = widget.barPadding == null
        ? null
        : EdgeInsets.all(widget.barPadding!);
    final double bottomHeight = GlassTabBar.heightWith(padding);
    final double topHeight = GlassTabBar.heightWith(
      padding,
      accessory: widget.accessory != null,
    );
    const double gap = GlassTabBar.accessoryGap;
    final double barSpace = margin.bottom + bottomHeight + gap + topHeight;
    final int index = _index;
    _built.add(index);
    final bool searching = index == _search;
    final bool inTop = index < widget.topRow;

    final List<GlassTabItem> top = widget.items.sublist(0, widget.topRow);
    final List<GlassTabItem> bottom = widget.items.sublist(widget.topRow);
    // The kit's unselected tab color, resolved by each bar for its own
    // light or dark look (`TabContent`: 0xFF191919 light, 0xFFF3F3F3 dark).
    final Color normal =
        widget.unselectedColor ?? context.tokens.colors.tabUnselected;

    GlassTabBar bar({
      required List<GlassTabItem> items,
      required int selected,
      required bool active,
      required int offset,
      GlassTabItem? search,
      Widget? accessory,
    }) => GlassTabBar(
      items: items,
      search: search,
      searchController: search == null ? null : widget.searchController,
      searchFocusNode: search == null ? null : _searchFocus,
      searchPlaceholder: widget.searchPlaceholder,
      accessory: accessory,
      minimized: _minimized,
      onExpand: () => setState(() => _minimized = false),
      selectedIndex: selected,
      onSelected: (int i) => _select(offset + i),
      onReselected: (int i) => _reselect(offset + i),
      // The row without the shown page: nothing in the selected color.
      selectedColor: active ? widget.selectedColor : normal,
      unselectedColor: widget.unselectedColor,
      badgeColor: widget.badgeColor,
      brightness: widget.brightness,
      adaptive: widget.adaptive,
      labelStyle: widget.labelStyle,
      glassColor: widget.glassColor,
      indicatorColor: widget.indicatorColor,
      lensColor: widget.lensColor,
      padding: padding,
      reduceTransparency: widget.reduceTransparency,
    );

    Widget row({
      required GlassTabBar child,
      required int count,
      required bool search,
      required List<int> dots,
    }) {
      if (dots.isEmpty || _minimized) {
        return child;
      }
      return LayoutBuilder(
        builder: (BuildContext context, BoxConstraints c) {
          final double width = c.maxWidth;
          final Color color = CupertinoDynamicColor.resolve(
            widget.badgeColor ?? context.tokens.colors.tabBadge,
            context,
          );
          final double top =
              (child.accessory == null
                  ? 0
                  : GlassTabBar.accessoryHeight + GlassTabBar.accessoryGap) +
              (padding?.top ?? 4) -
              4 +
              _badgeTop;
          return Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              child,
              for (final int i in dots)
                Positioned(
                  top: top,
                  left: _dotLeft(width, count, i, search, padding, rtl),
                  child: IgnorePointer(
                    child: SizedBox.square(
                      dimension: TwoRowTabScaffold.dotSize,
                      child: DecoratedBox(
                        decoration: ShapeDecoration(
                          color: color,
                          shape: const CircleBorder(),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      );
    }

    final List<int> topDots = <int>[
      for (final int d in widget.dots)
        if (d < widget.topRow) d,
    ];
    final List<int> bottomDots = <int>[
      if (!searching)
        for (final int d in widget.dots)
          if (d >= widget.topRow) d - widget.topRow,
    ];

    final Widget topRowWidget = row(
      count: top.length,
      search: false,
      dots: topDots,
      child: bar(
        items: top,
        selected: inTop ? index : _topRest,
        active: inTop,
        offset: 0,
        accessory: widget.accessory,
      ),
    );
    final Widget bottomRowWidget = row(
      count: bottom.length,
      search: true,
      dots: bottomDots,
      child: bar(
        items: bottom,
        // The search tab is the bar's last index (`GlassTabBar.search`).
        selected: searching
            ? bottom.length
            : inTop
            ? _bottomRest
            : index - widget.topRow,
        active: !inTop,
        offset: widget.topRow,
        search: GlassTabItem(
          icon: const Icon(CupertinoIcons.search),
          label: 'Search',
        ),
      ),
    );

    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: SafeGlassBackdrop(
            child: ColoredBox(
              color:
                  widget.backgroundColor ??
                  CupertinoDynamicColor.resolve(
                    CupertinoTheme.of(context).scaffoldBackgroundColor,
                    context,
                  ),
              child: _BarSpaceMediaQuery(
                barSpace: barSpace,
                child: NotificationListener<ScrollUpdateNotification>(
                  onNotification: _onScroll,
                  child: _Pages(
                    pages: widget.pages,
                    child: Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        // As the kit's scaffold: a visited tab keeps its
                        // navigator, offstage; its page itself is culled
                        // by `Dormant` (R3-10).
                        for (var i = 0; i < widget.pages.length; i++)
                          _slot(i, index),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        _TabBarPositioned(
          left: margin.left,
          right: margin.right,
          marginBottom: margin.bottom,
          extraBottom: bottomHeight + gap,
          liftWithKeyboard: _searchFocus.hasFocus,
          child: topRowWidget,
        ),
        _TabBarPositioned(
          left: margin.left,
          right: margin.right,
          marginBottom: margin.bottom,
          extraBottom: 0,
          liftWithKeyboard: _searchFocus.hasFocus,
          child: bottomRowWidget,
        ),
      ],
    );
  }


  // The kit's badge: 6pt below the top of the tab's row, its leading edge
  // 5pt inside the icon's trailing edge (`TabContent`); the icon 26pt.
  static const double _badgeTop = 6;
  static const double _badgeOverlap = 5;
  static const double _icon = 26;

  // Where the kit's bar centers tab [i] of [count], in a row [width] wide
  // (`GlassTabBarPhysics.pillWidth`, `tabCenter`; the platter beside a
  // search circle as in `GlassTabBar`'s layout): the pills overlap by 33pt
  // in all for five tabs, 22pt for four beside the search tab; the end
  // pills sit at the padding and the others are evenly spaced between.
  static double _dotLeft(
    double width,
    int count,
    int i,
    bool search,
    EdgeInsets? padding,
    bool rtl,
  ) {
    final EdgeInsets pad =
        padding ?? const EdgeInsets.all(GlassTabBarPhysicsValues.inset);
    final double row = GlassTabBarPhysicsValues.tabHeight + pad.vertical;
    final double platter = search
        ? math.max(width - row - GlassTabBarPhysicsValues.minimizedGap, 0)
        : width;
    final double overlap = switch ((count, search)) {
      (<= 2, true) || (<= 3, false) => 8.0 * (count - 1),
      (3, true) => 20,
      (_, true) => 22,
      (4, false) => 40,
      _ => 33,
    };
    final double pill = (platter - pad.horizontal + overlap) / count;
    final double first = pad.left + pill / 2;
    final double last = platter - pad.right - pill / 2;
    // In a right-to-left app the first tab is on the right.
    final int slot = rtl ? count - 1 - i : i;
    final double center = count == 1
        ? (first + last) / 2
        : first + slot * (last - first) / (count - 1);
    final double x = rtl && search ? width - platter + center : center;
    return rtl
        ? x - _icon / 2 + _badgeOverlap - TwoRowTabScaffold.dotSize
        : x + _icon / 2 - _badgeOverlap;
  }

  Widget _slot(int i, int activeIndex) {
    final bool active = i == activeIndex;
    final bool built = _built.contains(i);
    final Widget? cached = _slotWidgets[i];
    if (cached != null && _slotActive[i] == active && _slotBuilt[i] == built) {
      return cached;
    }
    _slotActive[i] = active;
    _slotBuilt[i] = built;
    return _slotWidgets[i] = Offstage(
      offstage: !active,
      child: TickerMode(
        enabled: active,
        child: ExcludeFocus(
          excluding: !active,
          child: HeroMode(
            enabled: active,
            child: built ? _page(i, active) : const SizedBox(),
          ),
        ),
      ),
    );
  }

  // A tab's navigator, whose first route is the tab's page (as the kit's).
  // Only the pop handler follows the active tab; the Navigator widget is
  // stable for the lifetime of the tab.
  Widget _page(int i, bool active) {
    final GlobalKey<NavigatorState> key = _navigators[i];
    return NavigatorPopHandler<Object?>(
      enabled: active,
      onPopWithResult: (_) => key.currentState?.maybePop(),
      child: _navigator(i),
    );
  }

  Widget _navigator(int i) {
    return _navigatorPages[i] ??= Navigator(
      key: _navigators[i],
      observers: <NavigatorObserver>[_heroes[i]],
      onGenerateRoute: (RouteSettings settings) => PageRouteBuilder<void>(
        settings: settings,
        pageBuilder: (BuildContext context, _, _) => _Root(index: i),
      ),
    );
  }
}

class _BarSpaceMediaQuery extends StatelessWidget {
  const _BarSpaceMediaQuery({required this.barSpace, required this.child});

  final double barSpace;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final MediaQueryData media = MediaQuery.of(context);
    return MediaQuery(
      data: media.copyWith(
        padding: media.padding.copyWith(
          bottom: math.max(media.padding.bottom, barSpace),
        ),
        viewPadding: media.viewPadding.copyWith(
          bottom: math.max(media.viewPadding.bottom, barSpace),
        ),
      ),
      child: child,
    );
  }
}

class _TabBarPositioned extends StatelessWidget {
  const _TabBarPositioned({
    required this.left,
    required this.right,
    required this.marginBottom,
    required this.extraBottom,
    required this.liftWithKeyboard,
    required this.child,
  });

  final double left;
  final double right;
  final double marginBottom;
  final double extraBottom;
  final bool liftWithKeyboard;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final double keyboard = liftWithKeyboard
        ? MediaQuery.viewInsetsOf(context).bottom
        : 0;
    final double barBottom = liftWithKeyboard && keyboard > 0
        ? keyboard + 8
        : marginBottom;
    return Positioned(
      left: left,
      right: right,
      bottom: barBottom + extraBottom,
      child: child,
    );
  }
}

/// A tab's first page, from the host's current pages, so that it follows
/// the host's rebuilds (as the kit's `_TabRoot`).
class _Root extends StatelessWidget {
  const _Root({required this.index});

  final int index;

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = context
        .dependOnInheritedWidgetOfExactType<_Pages>()!
        .pages;
    return index < pages.length ? pages[index] : const SizedBox();
  }
}

class _Pages extends InheritedWidget {
  const _Pages({required this.pages, required super.child});

  final List<Widget> pages;

  @override
  bool updateShouldNotify(_Pages oldWidget) =>
      !listEquals(oldWidget.pages, pages);
}

/// The kit's tab bar values this host needs, from `GlassTabBarPhysics`
/// (not exported): the bar's inset (4pt), a tab's height (54pt), and the
/// gap beside the search circle (8pt, `GlassTabBar`'s `_minimizedGap`).
abstract final class GlassTabBarPhysicsValues {
  static const double inset = 4;
  static const double tabHeight = 54;
  static const double minimizedGap = 8;
}
