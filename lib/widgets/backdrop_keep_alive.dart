import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:liquidum/liquidum.dart';

import 'tab_scope.dart';

/// Prevents `liquidum`'s `"Cannot get renderObject of inactive element"` paint
/// exception without patching the kit package.
///
/// Root cause (`liquidum/lib/src/glass_backdrop.dart:36, 138, 143, 148`):
/// `GlassBackdropState` adds itself to `GlassBackdrop._mounted` in `initState`
/// and removes itself only in `dispose` (`finalizeTree`), with no `deactivate`
/// hook, and `GlobalKey._unregister` also runs in `Element.unmount`
/// (`finalizeTree`) rather than `deactivate`. When `Dormant` unmounts a hidden
/// tab, `ListView.builder` with zero cache extent detaches a scrolled-off
/// `FeaturedPhoto`, or a `GlassPage` route pops, the backdrop's
/// `_BackdropBoundary` element enters `_inactiveElements` before `flushPaint()`.
/// Any `Glass` / `GlassGroup` painting in that same frame calls `glassShareFor`
/// -> `glassBackdropUnder` -> `_boundary.currentContext?.findRenderObject()`,
/// which throws on the inactive element.
///
/// [SafeGlassTabScaffold] (tier 0), [SafeGlassPage] (tier 1), and
/// [SafeGlassBackdrop] (tier 2) wrap their kit widget in a standard
/// [StatefulWidget] with a [GlobalKey]. On `deactivate`, the outermost retiring
/// tier hands its [GlobalKey] to [BackdropParkingScope], which retakes it via
/// Flutter's standard `GlobalKey` reparenting in a deep `0x0` layout boundary
/// (`depth >= 60`, after every `GlassPage` and `RenderSliverList`) before
/// `flushPaint()`, parked offstage with tickers disabled at `(-1e6, -1e6)`, and
/// disposes all parked keys in one quiet post-animation frame.
class BackdropParkingScope extends StatefulWidget {
  const BackdropParkingScope({super.key, required this.child});

  final Widget child;

  static _BackdropParkingRegistry? _maybeOf(BuildContext context) => context
      .findAncestorStateOfType<_BackdropParkingScopeState>()
      ?._registry;

  @override
  State<BackdropParkingScope> createState() => _BackdropParkingScopeState();
}

class _BackdropParkingScopeState extends State<BackdropParkingScope>
    with WidgetsBindingObserver {
  final _BackdropParkingRegistry _registry = _BackdropParkingRegistry();

  @override
  void initState() {
    super.initState();
    _registry.scopeActive = true;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void activate() {
    super.activate();
    _registry.scopeActive = true;
  }

  @override
  void deactivate() {
    _registry.scopeActive = false;
    super.deactivate();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _registry.dispose();
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    _registry.armBeforeFrame();
  }

  void _onPointer(PointerEvent _) => _registry.armBeforeFrame();

  void _onPointerMove(PointerMoveEvent _) {
    if (_registry.scrollableBackdropCount > 0) {
      _registry.armBeforeFrame();
    }
  }

  bool _onScroll(ScrollNotification _) {
    // Only arm on scroll when a scrollable `SafeGlassBackdrop` (`FeaturedPhoto`
    // or `_PlacePage` item 0) is currently mounted, avoiding any layout work on
    // tabs without scrollable backdrops.
    if (_registry.scrollableBackdropCount > 0) {
      _registry.armBeforeFrame();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: _onPointer,
          onPointerMove: _onPointerMove,
          onPointerUp: _onPointer,
          onPointerCancel: _onPointer,
          child: NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: widget.child,
          ),
        ),
        Positioned(
          left: 0,
          top: 0,
          width: 0,
          height: 0,
          child: RepaintBoundary(
            // Deep 0x0 render chain mounted once at launch so
            // `_RenderConstraintToggle` (`isRelayoutBoundary == true` under
            // tight `Size.zero` constraints) has render depth >= 120 — strictly
            // deeper than every `Navigator` -> `GlassPage` `LayoutBuilder` and
            // every `RenderSliverList` in portrait and landscape during
            // `PipelineOwner.flushLayout()`.
            child: _DeepRenderChain(
              depth: 115,
              child: _ConstraintToggleHost(
                registry: _registry,
                child: Offstage(
                  offstage: true,
                  child: TickerMode(
                    enabled: false,
                    child: _FarParkTransform(
                      child: _ParkingDrainHost(registry: _registry),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ParkingDrainHost extends StatefulWidget {
  const _ParkingDrainHost({required this.registry});

  final _BackdropParkingRegistry registry;

  @override
  State<_ParkingDrainHost> createState() => _ParkingDrainHostState();
}

class _ParkingDrainHostState extends State<_ParkingDrainHost> {
  bool _mountedSubtree = true;

  @override
  void initState() {
    super.initState();
    widget.registry._drainHost = this;
  }

  @override
  void didUpdateWidget(covariant _ParkingDrainHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.registry, widget.registry)) {
      if (identical(oldWidget.registry._drainHost, this)) {
        oldWidget.registry._drainHost = null;
      }
      widget.registry._drainHost = this;
    }
  }

  @override
  void activate() {
    super.activate();
    widget.registry._drainHost = this;
  }

  @override
  void deactivate() {
    if (identical(widget.registry._drainHost, this)) {
      widget.registry._drainHost = null;
    }
    super.deactivate();
  }

  @override
  void dispose() {
    if (identical(widget.registry._drainHost, this)) {
      widget.registry._drainHost = null;
    }
    super.dispose();
  }

  /// Unmounts and finalizes all parked `GlassBackdrop`s synchronously during
  /// `SchedulerPhase.postFrameCallbacks` so `GlassBackdropState.dispose()`
  /// (`GlassBackdrop._mounted.remove(this)`) completes with zero `flushPaint()`
  /// pass while inactive.
  void drainParkedSynchronously() {
    final BuildOwner? owner = WidgetsBinding.instance.buildOwner;
    final Element? root = WidgetsBinding.instance.rootElement;
    if (!mounted || owner == null || root == null) {
      return;
    }
    setState(() {
      _mountedSubtree = false;
    });
    owner.buildScope(root);
    owner.finalizeTree();
    if (!mounted) {
      return;
    }
    setState(() {
      _mountedSubtree = true;
    });
    owner.buildScope(root);
    owner.finalizeTree();
  }

  @override
  Widget build(BuildContext context) {
    if (!_mountedSubtree) {
      return const SizedBox.shrink();
    }
    // `StackFit.passthrough` forwards alternating tight `0x0` <-> `1x0`
    // constraints directly to all 3 tier `LayoutBuilder`s so nested slots peel
    // cleanly in a single `flushLayout()` pass before `flushPaint()`:
    // Tier 0 (`SafeGlassTabScaffold`) -> Tier 1 (`SafeGlassPage`) -> Tier 2
    // (`SafeGlassBackdrop`).
    return Stack(
      fit: StackFit.passthrough,
      children: <Widget>[
        for (int tier = 0; tier < 3; tier++)
          _TierParkBuilder(registry: widget.registry, tier: tier),
      ],
    );
  }
}

class _TierParkBuilder extends StatelessWidget {
  const _TierParkBuilder({required this.registry, required this.tier});

  final _BackdropParkingRegistry registry;
  final int tier;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints _) {
        final List<_RetiredSlot> slots = registry.takeTierForLayout(tier);
        if (slots.isEmpty) {
          return const SizedBox.shrink();
        }
        return UnconstrainedBox(
          child: SizedBox(
            width: 800,
            height: 800,
            child: Stack(
              children: <Widget>[
                for (final _RetiredSlot slot in slots) slot.widget,
              ],
            ),
          ),
        );
      },
    );
  }
}

class _DeepRenderChain extends StatelessWidget {
  const _DeepRenderChain({required this.depth, required this.child});

  final int depth;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    Widget current = child;
    for (var i = 0; i < depth; i++) {
      current = SizedBox.shrink(child: current);
    }
    return current;
  }
}

typedef _ParkedSlotBuilder = Widget Function(GlobalKey key);

class _RetiredSlot {
  _RetiredSlot({
    required this.key,
    required this.builder,
  }) : widget = KeyedSubtree(
         key: ValueKey<GlobalKey>(key),
         child: builder(key),
       );

  final GlobalKey key;
  final _ParkedSlotBuilder builder;
  final Widget widget;
}

class _BackdropParkingRegistry {
  bool scopeActive = false;
  bool _disposed = false;
  bool _postFrameScheduled = false;
  int scrollableBackdropCount = 0;
  int _activeLayoutTier = -1;

  final List<Map<GlobalKey, _RetiredSlot>> _tiers =
      <Map<GlobalKey, _RetiredSlot>>[
        <GlobalKey, _RetiredSlot>{},
        <GlobalKey, _RetiredSlot>{},
        <GlobalKey, _RetiredSlot>{},
      ];

  _RenderConstraintToggle? _renderToggle;
  _ParkingDrainHostState? _drainHost;

  bool get hasRetired =>
      _tiers[0].isNotEmpty || _tiers[1].isNotEmpty || _tiers[2].isNotEmpty;

  bool canAcceptRetirement({required int tier}) =>
      scopeActive &&
      !_disposed &&
      tier > _activeLayoutTier &&
      (_renderToggle?.isArmedForCurrentFrame ?? false);

  void registerScrollableBackdrop() {
    scrollableBackdropCount++;
  }

  void unregisterScrollableBackdrop() {
    if (scrollableBackdropCount > 0) {
      scrollableBackdropCount--;
    }
  }

  /// Marks the isolated 0x0 parking boundary dirty for the upcoming frame.
  ///
  /// Strictly no-ops during `SchedulerPhase.persistentCallbacks` (`drawFrame`)
  /// so no `RenderObject` outside an active `LayoutBuilder` or `SliverList` is
  /// ever mutated during `flushLayout()`.
  void armBeforeFrame() {
    if (_disposed || !scopeActive) {
      return;
    }
    if (SchedulerBinding.instance.schedulerPhase !=
        SchedulerPhase.persistentCallbacks) {
      _renderToggle?.armOutsidePersistentCallbacks();
    }
  }

  void retire({
    required int tier,
    required GlobalKey key,
    required _ParkedSlotBuilder builder,
  }) {
    if (!canAcceptRetirement(tier: tier)) {
      return;
    }
    _tiers[tier][key] = _RetiredSlot(
      key: key,
      builder: builder,
    );
    _schedulePostFrame();
  }

  void beginLayoutPass() {
    _activeLayoutTier = -1;
  }

  void endLayoutPass() {
    _activeLayoutTier = -1;
  }

  List<_RetiredSlot> takeTierForLayout(int tier) {
    _activeLayoutTier = tier;
    if (_disposed || _tiers[tier].isEmpty) {
      return const <_RetiredSlot>[];
    }
    return _tiers[tier].values.toList(growable: false);
  }

  void _schedulePostFrame() {
    if (_postFrameScheduled || _disposed) {
      return;
    }
    _postFrameScheduled = true;
    SchedulerBinding.instance.addPostFrameCallback(_onPostFrame);
  }

  void _onPostFrame(Duration _) {
    _postFrameScheduled = false;
    if (_disposed || !scopeActive || !hasRetired) {
      return;
    }
    if (SchedulerBinding.instance.hasScheduledFrame) {
      _schedulePostFrame();
      return;
    }
    // Animations and scroll updates have come to rest (`postFrameCallbacks`
    // phase, outside `persistentCallbacks`): unmount and finalize all parked
    // slots synchronously right now so `GlassBackdropState.dispose()` runs
    // without any `flushPaint()` pass while inactive.
    for (final Map<GlobalKey, _RetiredSlot> map in _tiers) {
      map.clear();
    }
    final _ParkingDrainHostState? host = _drainHost;
    if (host != null && host.mounted) {
      host.drainParkedSynchronously();
    }
  }

  void dispose() {
    _disposed = true;
    scopeActive = false;
    for (final Map<GlobalKey, _RetiredSlot> map in _tiers) {
      map.clear();
    }
    _renderToggle = null;
    _drainHost = null;
  }
}

class _ConstraintToggleHost extends SingleChildRenderObjectWidget {
  const _ConstraintToggleHost({required this.registry, super.child});

  final _BackdropParkingRegistry registry;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderConstraintToggle(registry);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderObject renderObject,
  ) {
    (renderObject as _RenderConstraintToggle).registry = registry;
  }
}

class _RenderConstraintToggle extends RenderBox
    with RenderObjectWithChildMixin<RenderBox> {
  _RenderConstraintToggle(this._registry);

  _BackdropParkingRegistry _registry;
  bool _flip = false;
  bool _armedForFrame = false;

  bool get isArmedForCurrentFrame => _armedForFrame;

  set registry(_BackdropParkingRegistry value) {
    if (identical(_registry, value)) {
      return;
    }
    if (identical(_registry._renderToggle, this)) {
      _registry._renderToggle = null;
    }
    _registry = value;
    if (attached) {
      _registry._renderToggle = this;
    }
  }

  void armOutsidePersistentCallbacks() {
    if (!attached) {
      return;
    }
    assert(
      SchedulerBinding.instance.schedulerPhase !=
          SchedulerPhase.persistentCallbacks,
    );
    _armedForFrame = true;
    markNeedsLayout();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _registry._renderToggle = this;
  }

  @override
  void detach() {
    if (identical(_registry._renderToggle, this)) {
      _registry._renderToggle = null;
    }
    _armedForFrame = false;
    super.detach();
  }

  @override
  void performLayout() {
    size = constraints.smallest;
    _registry.beginLayoutPass();
    try {
      final RenderBox? c = child;
      if (c != null) {
        _flip = !_flip;
        // Alternating tight zero-area constraints (`0x0` <-> `1x0`) forces
        // descendant `LayoutBuilder`s to rebuild via `invokeLayoutCallback`
        // whenever this boundary was marked dirty for the frame.
        c.layout(
          BoxConstraints.tight(Size(_flip ? 1 : 0, 0)),
          parentUsesSize: false,
        );
      }
    } finally {
      _registry.endLayoutPass();
      _armedForFrame = false;
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) {}

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) => false;
}

/// Translates parked offstage subtrees to `(-1000000, -1000000)` and scales
/// their paint transform to zero area so `GlassBackdropState._bounds`
/// (`Rect.fromLTRB(-1e6, -1e6, -1e6, -1e6)`) never satisfies `Rect.overlaps`
/// for any on-screen glass or parked `GlassPage._topArea` sampler.
class _FarParkTransform extends SingleChildRenderObjectWidget {
  const _FarParkTransform({super.child});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderFarParkTransform();
}

class _RenderFarParkTransform extends RenderProxyBox {
  @override
  void applyPaintTransform(RenderObject child, Matrix4 transform) {
    transform
      ..setIdentity()
      ..translateByDouble(-1000000, -1000000, 0, 1)
      ..scaleByDouble(0, 0, 1, 1);
  }
}

/// Standard [StatefulWidget] slot wrapper with zero extra [RenderObject]
/// (preserving `host.parent == RenderStack` required by `liquidum`'s
/// `glassShareFor`).
class _SafeSlotHost extends StatefulWidget {
  const _SafeSlotHost({
    required this.tier,
    required this.parkedBuilder,
    required this.liveBuilder,
  });

  final int tier;
  final _ParkedSlotBuilder parkedBuilder;
  final _ParkedSlotBuilder liveBuilder;

  @override
  State<_SafeSlotHost> createState() => _SafeSlotHostState();
}

class _SafeSlotHostState extends State<_SafeSlotHost> {
  GlobalKey _slotKey = GlobalKey();
  bool _handedOffKey = false;
  bool _registeredScrollable = false;

  _BackdropParkingRegistry? _registry;
  GlassTabController? _tabs;
  Animation<double>? _routeAnimation;
  Animation<double>? _routeSecondaryAnimation;

  void _onPreFrameSignal() {
    _registry?.armBeforeFrame();
  }

  void _unbindSignals() {
    _tabs?.removeListener(_onPreFrameSignal);
    _tabs = null;
    _routeAnimation?.removeListener(_onPreFrameSignal);
    _routeAnimation = null;
    _routeSecondaryAnimation?.removeListener(_onPreFrameSignal);
    _routeSecondaryAnimation = null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _registry = BackdropParkingScope._maybeOf(context);

    if (widget.tier == 2 && !_registeredScrollable) {
      if (context.findAncestorStateOfType<ScrollableState>() != null) {
        _registry?.registerScrollableBackdrop();
        _registeredScrollable = true;
      }
    }

    final GlassTabController? nextTabs = context
        .dependOnInheritedWidgetOfExactType<TabScope>()
        ?.controller;
    if (!identical(nextTabs, _tabs)) {
      _tabs?.removeListener(_onPreFrameSignal);
      _tabs = nextTabs;
      _tabs?.addListener(_onPreFrameSignal);
    }

    final ModalRoute<dynamic>? route = ModalRoute.of(context);
    final Animation<double>? nextAnim = route?.animation;
    if (!identical(nextAnim, _routeAnimation)) {
      _routeAnimation?.removeListener(_onPreFrameSignal);
      _routeAnimation = nextAnim;
      _routeAnimation?.addListener(_onPreFrameSignal);
    }
    final Animation<double>? nextSecondary = route?.secondaryAnimation;
    if (!identical(nextSecondary, _routeSecondaryAnimation)) {
      _routeSecondaryAnimation?.removeListener(_onPreFrameSignal);
      _routeSecondaryAnimation = nextSecondary;
      _routeSecondaryAnimation?.addListener(_onPreFrameSignal);
    }
  }

  @override
  void activate() {
    super.activate();
    _registry = BackdropParkingScope._maybeOf(context);
    if (_handedOffKey) {
      // The previous key is owned by `BackdropParkingScope` until its quiet
      // drain frame; mint a fresh key so this reactivated state never collides.
      _slotKey = GlobalKey();
      _handedOffKey = false;
    }
  }

  @override
  void deactivate() {
    final _BackdropParkingRegistry? registry = _registry;
    _unbindSignals();
    if (_registeredScrollable) {
      registry?.unregisterScrollableBackdrop();
      _registeredScrollable = false;
    }
    if (!_handedOffKey &&
        registry != null &&
        registry.canAcceptRetirement(tier: widget.tier)) {
      _handedOffKey = true;
      registry.retire(
        tier: widget.tier,
        key: _slotKey,
        builder: widget.parkedBuilder,
      );
    }
    super.deactivate();
  }

  @override
  void dispose() {
    _unbindSignals();
    if (_registeredScrollable) {
      _registry?.unregisterScrollableBackdrop();
      _registeredScrollable = false;
    }
    _registry = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.liveBuilder(_slotKey);
}

/// Drop-in wrapper around [GlassBackdrop] whose internal `_boundary` element
/// never remains in `_inactiveElements` during `flushPaint()`.
class SafeGlassBackdrop extends StatelessWidget {
  const SafeGlassBackdrop({super.key, required this.child});

  final Widget child;

  static Widget _buildParked(GlobalKey key) =>
      GlassBackdrop(key: key, child: const SizedBox(width: 8, height: 8));

  @override
  Widget build(BuildContext context) => _SafeSlotHost(
    tier: 2,
    parkedBuilder: _buildParked,
    liveBuilder: (GlobalKey key) => GlassBackdrop(key: key, child: child),
  );
}

/// Drop-in wrapper around [GlassPage] whose internal [GlassBackdrop]
/// (`liquidum/lib/src/bars/page.dart:941`) never remains in
/// `_inactiveElements` during `flushPaint()`.
class SafeGlassPage extends StatelessWidget {
  const SafeGlassPage({
    super.key,
    this.title,
    this.largeTitle = false,
    this.onBack,
    this.leading = const <GlassBarItem>[],
    this.actions = const <GlassBarItem>[],
    this.toolbar = const <GlassBarItem>[],
    this.searchController,
    this.searchPlaceholder = 'Search',
    this.onSearchChanged,
    this.onSearchSubmitted,
    this.backgroundColor,
    required this.child,
  });

  final String? title;
  final bool largeTitle;
  final VoidCallback? onBack;
  final List<GlassBarItem> leading;
  final List<GlassBarItem> actions;
  final List<GlassBarItem> toolbar;
  final TextEditingController? searchController;
  final String searchPlaceholder;
  final ValueChanged<String>? onSearchChanged;
  final ValueChanged<String>? onSearchSubmitted;
  final Color? backgroundColor;
  final Widget child;

  static Widget _buildParked(GlobalKey key) =>
      GlassPage(key: key, child: const SizedBox(width: 8, height: 8));

  @override
  Widget build(BuildContext context) => _SafeSlotHost(
    tier: 1,
    parkedBuilder: _buildParked,
    liveBuilder: (GlobalKey key) => GlassPage(
      key: key,
      title: title,
      largeTitle: largeTitle,
      onBack: onBack,
      leading: leading,
      actions: actions,
      toolbar: toolbar,
      searchController: searchController,
      searchPlaceholder: searchPlaceholder,
      onSearchChanged: onSearchChanged,
      onSearchSubmitted: onSearchSubmitted,
      backgroundColor: backgroundColor,
      child: child,
    ),
  );
}

/// Drop-in wrapper around [GlassTabScaffold] (landscape orientation) whose
/// internal [GlassBackdrop] (`liquidum/lib/src/tab_scaffold.dart:481`) never
/// remains in `_inactiveElements` during `flushPaint()` on rotation.
class SafeGlassTabScaffold extends StatelessWidget {
  const SafeGlassTabScaffold({
    super.key,
    required this.tabs,
    this.selectedColor,
    this.unselectedColor,
    this.badgeColor,
    this.brightness,
    this.adaptive = true,
    this.labelStyle,
    this.glassColor,
    this.indicatorColor,
    this.lensColor,
    this.glass,
    this.indicator,
    this.lens,
    this.backgroundColor,
    this.barMargin,
    this.barPadding,
    this.accessory,
    this.minimizeOnScroll = false,
    this.reduceTransparency = false,
    this.initialIndex = 0,
    this.onTabChanged,
    this.controller,
  });

  final List<GlassTab> tabs;
  final Color? selectedColor;
  final Color? unselectedColor;
  final Color? badgeColor;
  final Brightness? brightness;
  final bool adaptive;
  final TextStyle? labelStyle;
  final Color? glassColor;
  final Color? indicatorColor;
  final Color? lensColor;
  final GlassDecoration? glass;
  final GlassDecoration? indicator;
  final GlassDecoration? lens;
  final Color? backgroundColor;
  final EdgeInsetsGeometry? barMargin;
  final EdgeInsetsGeometry? barPadding;
  final Widget? accessory;
  final bool minimizeOnScroll;
  final bool reduceTransparency;
  final int initialIndex;
  final ValueChanged<int>? onTabChanged;
  final GlassTabController? controller;

  static Widget _buildParked(GlobalKey key) => GlassTabScaffold(
    key: key,
    tabs: const <GlassTab>[
      GlassTab(
        icon: IconData(0),
        label: '',
        page: SizedBox(width: 8, height: 8),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => _SafeSlotHost(
    tier: 0,
    parkedBuilder: _buildParked,
    liveBuilder: (GlobalKey key) => GlassTabScaffold(
      key: key,
      tabs: tabs,
      selectedColor: selectedColor,
      unselectedColor: unselectedColor,
      badgeColor: badgeColor,
      brightness: brightness,
      adaptive: adaptive,
      labelStyle: labelStyle,
      glassColor: glassColor,
      indicatorColor: indicatorColor,
      lensColor: lensColor,
      glass: glass,
      indicator: indicator,
      lens: lens,
      backgroundColor: backgroundColor,
      barMargin: barMargin,
      barPadding: barPadding,
      accessory: accessory,
      minimizeOnScroll: minimizeOnScroll,
      reduceTransparency: reduceTransparency,
      initialIndex: initialIndex,
      onTabChanged: onTabChanged,
      controller: controller,
    ),
  );
}
