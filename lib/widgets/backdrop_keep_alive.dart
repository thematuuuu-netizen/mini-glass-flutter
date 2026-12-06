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
/// hook. When `Dormant` unmounts a hidden tab, `ListView.builder` with zero
/// cache extent detaches a scrolled-off `FeaturedPhoto`, or a `GlassPage`
/// route pops, the backdrop's `_BackdropBoundary` element enters
/// `_inactiveElements` before `flushPaint()`. Any `Glass` / `GlassGroup`
/// painting in that same frame calls `glassShareFor` -> `glassBackdropUnder`
/// -> `_boundary.currentContext?.findRenderObject()`, which throws on the
/// inactive element.
///
/// [_DetachableSlotElement] detaches its keyed backdrop child (`_parent ==
/// null`) on `deactivate`, and [BackdropParkingScope] retakes retired keys in a
/// deep `0x0` layout boundary (`depth >= 60`, after `GlassPage` and
/// `RenderSliverList`) before `flushPaint()`, parked offstage with tickers
/// disabled at `(-1e6, -1e6)`, then disposes them on the first quiet idle
/// frame once animations and scroll come to rest.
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

  bool _onScroll(ScrollNotification _) {
    _registry.armBeforeFrame();
    return false;
  }

  @override
  Widget build(BuildContext context) {
    _registry.noteActivity();
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: _onPointer,
          onPointerMove: _onPointer,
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
            // tight `Size.zero` constraints) has render depth >= 60 — strictly
            // deeper than every `GlassPage` `LayoutBuilder` and every
            // `RenderSliverList` in `PipelineOwner.flushLayout()`.
            child: _DeepRenderChain(
              depth: 52,
              child: _ConstraintToggleHost(
                registry: _registry,
                child: Offstage(
                  offstage: true,
                  child: TickerMode(
                    enabled: false,
                    child: _FarParkTransform(
                      // `StackFit.passthrough` forwards the alternating tight
                      // `0x0` <-> `1x0` constraints directly to both
                      // `LayoutBuilder`s so both rebuild whenever armed:
                      // Pass 1 retakes retired `GlassPage` / scaffold subtrees
                      // and lays them out with `SizedBox.shrink()`, detaching
                      // any inner `SafeGlassBackdrop`; Pass 2 immediately
                      // retakes all retired `SafeGlassBackdrop`s in the same
                      // layout pass.
                      child: Stack(
                        fit: StackFit.passthrough,
                        children: <Widget>[
                          LayoutBuilder(
                            builder:
                                (BuildContext context, BoxConstraints _) {
                                  final List<_RetiredSlot> first = _registry
                                      .takeFirstPassForLayout();
                                  if (first.isEmpty) {
                                    return const SizedBox.shrink();
                                  }
                                  return UnconstrainedBox(
                                    child: SizedBox(
                                      width: 800,
                                      height: 800,
                                      child: Stack(
                                        children: <Widget>[
                                          for (final _RetiredSlot slot in first)
                                            KeyedSubtree(
                                              key: ValueKey<GlobalKey>(
                                                slot.key,
                                              ),
                                              child: slot.builder(slot.key),
                                            ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                          ),
                          LayoutBuilder(
                            builder:
                                (BuildContext context, BoxConstraints _) {
                                  final List<_RetiredSlot> second = _registry
                                      .takeSecondPassForLayout();
                                  if (second.isEmpty) {
                                    return const SizedBox.shrink();
                                  }
                                  return UnconstrainedBox(
                                    child: SizedBox(
                                      width: 800,
                                      height: 800,
                                      child: Stack(
                                        children: <Widget>[
                                          for (final _RetiredSlot slot
                                              in second)
                                            KeyedSubtree(
                                              key: ValueKey<GlobalKey>(
                                                slot.key,
                                              ),
                                              child: slot.builder(slot.key),
                                            ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                          ),
                        ],
                      ),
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
  const _RetiredSlot(this.key, this.builder);

  final GlobalKey key;
  final _ParkedSlotBuilder builder;
}

class _BackdropParkingRegistry {
  bool scopeActive = false;
  bool _disposed = false;
  bool _postFrameScheduled = false;
  bool _drainRequested = false;
  bool _activitySinceDrainRequest = false;

  final Map<GlobalKey, _RetiredSlot> _firstPass = <GlobalKey, _RetiredSlot>{};
  final Map<GlobalKey, _RetiredSlot> _secondPass = <GlobalKey, _RetiredSlot>{};
  _RenderConstraintToggle? _renderToggle;

  bool get hasRetired => _firstPass.isNotEmpty || _secondPass.isNotEmpty;

  bool get canAcceptRetirement =>
      scopeActive &&
      !_disposed &&
      (_renderToggle?.isArmedForCurrentFrame ?? false);

  void noteActivity() {
    _activitySinceDrainRequest = true;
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
    _activitySinceDrainRequest = true;
    _drainRequested = false;
    if (SchedulerBinding.instance.schedulerPhase !=
        SchedulerPhase.persistentCallbacks) {
      _renderToggle?.bumpOutsidePersistentCallbacks();
    }
  }

  void retire(
    GlobalKey key,
    _ParkedSlotBuilder builder, {
    required bool secondPass,
  }) {
    if (!canAcceptRetirement) {
      return;
    }
    _activitySinceDrainRequest = true;
    _drainRequested = false;
    if (secondPass) {
      _secondPass[key] = _RetiredSlot(key, builder);
    } else {
      _firstPass[key] = _RetiredSlot(key, builder);
    }
    _schedulePostFrame();
  }

  void unretire(GlobalKey key) {
    if (_disposed) {
      return;
    }
    _activitySinceDrainRequest = true;
    final bool removedFirst = _firstPass.remove(key) != null;
    final bool removedSecond = _secondPass.remove(key) != null;
    if ((removedFirst || removedSecond) &&
        SchedulerBinding.instance.schedulerPhase !=
            SchedulerPhase.persistentCallbacks) {
      _renderToggle?.bumpOutsidePersistentCallbacks();
    }
  }

  List<_RetiredSlot> takeFirstPassForLayout() {
    if (_disposed || !hasRetired) {
      _drainRequested = false;
      return const <_RetiredSlot>[];
    }
    if (_drainRequested) {
      if (!_activitySinceDrainRequest) {
        _drainRequested = false;
        _firstPass.clear();
        _secondPass.clear();
        return const <_RetiredSlot>[];
      }
      _drainRequested = false;
      _schedulePostFrame();
    }
    return _firstPass.values.toList(growable: false);
  }

  List<_RetiredSlot> takeSecondPassForLayout() {
    if (_disposed || _secondPass.isEmpty) {
      return const <_RetiredSlot>[];
    }
    return _secondPass.values.toList(growable: false);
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
    // phase, outside `persistentCallbacks`): request one quiet layout on the
    // isolated 0x0 parking boundary to dispose retired slots while zero Glass
    // surfaces are dirty.
    _drainRequested = true;
    _activitySinceDrainRequest = false;
    _renderToggle?.bumpOutsidePersistentCallbacks();
  }

  void dispose() {
    _disposed = true;
    scopeActive = false;
    _firstPass.clear();
    _secondPass.clear();
    _renderToggle = null;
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

  void bumpOutsidePersistentCallbacks() {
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
    final RenderBox? c = child;
    if (c != null) {
      _flip = !_flip;
      // Alternating tight zero-area constraints (`0x0` <-> `1x0`) forces
      // descendant `LayoutBuilder`s to rebuild via `invokeLayoutCallback`
      // whenever this boundary was armed for the frame.
      c.layout(
        BoxConstraints.tight(Size(_flip ? 1 : 0, 0)),
        parentUsesSize: false,
      );
    }
    _armedForFrame = false;
  }

  @override
  void paint(PaintingContext context, Offset offset) {}

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) => false;
}

/// Translates parked offstage subtrees to `(-1000000, -1000000)` so
/// `GlassBackdropState._bounds` never overlaps on-screen `[0..w, 0..h]` glass.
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
      ..translateByDouble(-1000000, -1000000, 0, 1);
  }
}

/// Custom [Element] host with zero extra [RenderObject] (preserving
/// `host.parent == RenderStack` required by `liquidum`'s `glassShareFor`).
///
/// When deactivated outside an already-retiring ancestor, it detaches its
/// keyed child directly (`deactivateChild`, setting `child._parent = null`) so
/// [BackdropParkingScope] can retake that [GlobalKey] in the same frame
/// without triggering Flutter's `Duplicate GlobalKeys` ancestor check.
class _DetachableSlot extends Widget {
  const _DetachableSlot({
    required this.secondPass,
    required this.parkedBuilder,
    required this.liveBuilder,
  });

  final bool secondPass;
  final _ParkedSlotBuilder parkedBuilder;
  final _ParkedSlotBuilder liveBuilder;

  @override
  Element createElement() => _DetachableSlotElement(this);
}

class _DetachableSlotElement extends Element {
  _DetachableSlotElement(_DetachableSlot super.widget);

  static int _retiringAncestors = 0;

  final GlobalKey _slotKey = GlobalKey();
  Element? _child;
  bool _needsChildUpdate = true;

  _BackdropParkingRegistry? _registry;
  GlassTabController? _tabs;
  Animation<double>? _routeAnimation;
  Animation<double>? _routeSecondaryAnimation;

  _DetachableSlot get _slotWidget => widget as _DetachableSlot;

  @override
  bool get debugDoingBuild => false;

  @override
  Element? get renderObjectAttachingChild => _child;

  @override
  void visitChildren(ElementVisitor visitor) {
    final Element? child = _child;
    if (child != null) {
      visitor(child);
    }
  }

  @override
  void forgetChild(Element child) {
    assert(child == _child);
    _child = null;
    super.forgetChild(child);
  }

  void _onPreFrameSignal() {
    _registry?.armBeforeFrame();
  }

  void _bindSignals() {
    _registry = BackdropParkingScope._maybeOf(this);

    final GlassTabController? nextTabs =
        dependOnInheritedWidgetOfExactType<TabScope>()?.controller;
    if (!identical(nextTabs, _tabs)) {
      _tabs?.removeListener(_onPreFrameSignal);
      _tabs = nextTabs;
      _tabs?.addListener(_onPreFrameSignal);
    }

    final ModalRoute<dynamic>? route = ModalRoute.of(this);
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

  void _unbindSignals() {
    _tabs?.removeListener(_onPreFrameSignal);
    _tabs = null;
    _routeAnimation?.removeListener(_onPreFrameSignal);
    _routeAnimation = null;
    _routeSecondaryAnimation?.removeListener(_onPreFrameSignal);
    _routeSecondaryAnimation = null;
  }

  @override
  void mount(Element? parent, Object? newSlot) {
    super.mount(parent, newSlot);
    _bindSignals();
    _needsChildUpdate = false;
    _child = updateChild(null, _slotWidget.liveBuilder(_slotKey), slot);
  }

  @override
  void update(_DetachableSlot newWidget) {
    super.update(newWidget);
    _needsChildUpdate = true;
    rebuild(force: true);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _bindSignals();
  }

  @override
  void performRebuild() {
    if (_needsChildUpdate || _child == null) {
      _needsChildUpdate = false;
      _child = updateChild(_child, _slotWidget.liveBuilder(_slotKey), slot);
    }
    super.performRebuild();
  }

  @override
  void activate() {
    super.activate();
    _bindSignals();
    _registry?.unretire(_slotKey);
    _needsChildUpdate = false;
    _child = updateChild(_child, _slotWidget.liveBuilder(_slotKey), slot);
  }

  @override
  void deactivate() {
    final _BackdropParkingRegistry? registry = _registry;
    _unbindSignals();
    final Element? child = _child;
    if (_retiringAncestors == 0 &&
        child != null &&
        registry != null &&
        registry.canAcceptRetirement) {
      _retiringAncestors++;
      try {
        _child = null;
        deactivateChild(child);
      } finally {
        _retiringAncestors--;
      }
      registry.retire(
        _slotKey,
        _slotWidget.parkedBuilder,
        secondPass: _slotWidget.secondPass,
      );
    }
    super.deactivate();
  }

  @override
  void unmount() {
    _unbindSignals();
    _registry = null;
    super.unmount();
  }
}

/// Drop-in wrapper around [GlassBackdrop] whose internal `_boundary` element
/// never remains in `_inactiveElements` during `flushPaint()`.
class SafeGlassBackdrop extends StatelessWidget {
  const SafeGlassBackdrop({super.key, required this.child});

  final Widget child;

  static Widget _buildParked(GlobalKey key) =>
      GlassBackdrop(key: key, child: const SizedBox.shrink());

  @override
  Widget build(BuildContext context) => _DetachableSlot(
    secondPass: true,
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
      GlassPage(key: key, child: const SizedBox.shrink());

  @override
  Widget build(BuildContext context) => _DetachableSlot(
    secondPass: false,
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
        page: SizedBox.shrink(),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => _DetachableSlot(
    secondPass: false,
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
