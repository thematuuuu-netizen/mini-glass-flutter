import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:liquidum/liquidum.dart';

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
/// [BackdropParkingScope] retakes any deactivated [SafeGlassBackdrop],
/// [SafeGlassPage], or [SafeGlassTabScaffold] `GlobalKey` during the same
/// frame's `flushLayout()` pass (before `flushPaint()`) inside an offstage,
/// ticker-disabled, far-translated (`-1e6, -1e6`) slot so its `_boundary`
/// element stays active (zero throws, zero overlap with on-screen glass), and
/// disposes retired slots on the first quiet idle frame once animations rest.
class BackdropParkingScope extends StatefulWidget {
  const BackdropParkingScope({super.key, required this.child});

  final Widget child;

  static _BackdropParkingRegistry? _maybeOf(BuildContext context) => context
      .findAncestorStateOfType<_BackdropParkingScopeState>()
      ?._registry;

  @override
  State<BackdropParkingScope> createState() => _BackdropParkingScopeState();
}

class _BackdropParkingScopeState extends State<BackdropParkingScope> {
  final _BackdropParkingRegistry _registry = _BackdropParkingRegistry();

  @override
  void initState() {
    super.initState();
    _registry.scopeActive = true;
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
    _registry.dispose();
    super.dispose();
  }

  void _onPointer(PointerEvent _) => _registry.noteActivity();

  bool _onScroll(ScrollNotification _) {
    _registry.noteActivity();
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
            child: _ConstraintToggleHost(
              registry: _registry,
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints _) {
                  final List<_RetiredSlot> slots = _registry.takeSnapshotForLayout();
                  if (slots.isEmpty) {
                    return const SizedBox.shrink();
                  }
                  return Offstage(
                    offstage: true,
                    child: TickerMode(
                      enabled: false,
                      child: _FarParkTransform(
                        child: UnconstrainedBox(
                          child: SizedBox(
                            width: 800,
                            height: 800,
                            child: Stack(
                              children: <Widget>[
                                for (final _RetiredSlot slot in slots)
                                  KeyedSubtree(
                                    key: ValueKey<GlobalKey>(slot.key),
                                    child: slot.builder(slot.key),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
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

  final Map<GlobalKey, _RetiredSlot> _retired = <GlobalKey, _RetiredSlot>{};
  _RenderConstraintToggle? _renderToggle;

  void noteActivity() {
    _activitySinceDrainRequest = true;
  }

  void retire(GlobalKey key, _ParkedSlotBuilder builder) {
    if (!scopeActive || _disposed) {
      return;
    }
    _activitySinceDrainRequest = true;
    _drainRequested = false;
    _retired[key] = _RetiredSlot(key, builder);
    _renderToggle?.bump();
    _schedulePostFrame();
  }

  void unretire(GlobalKey key) {
    if (_disposed) {
      return;
    }
    _activitySinceDrainRequest = true;
    if (_retired.remove(key) != null) {
      _renderToggle?.bump();
    }
  }

  List<_RetiredSlot> takeSnapshotForLayout() {
    if (_disposed || _retired.isEmpty) {
      _drainRequested = false;
      return const <_RetiredSlot>[];
    }
    if (_drainRequested) {
      _drainRequested = false;
      if (!_activitySinceDrainRequest) {
        _retired.clear();
        return const <_RetiredSlot>[];
      }
      _schedulePostFrame();
    }
    return _retired.values.toList(growable: false);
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
    if (_disposed || !scopeActive || _retired.isEmpty) {
      return;
    }
    if (SchedulerBinding.instance.hasScheduledFrame) {
      _schedulePostFrame();
      return;
    }
    // Animations and scroll updates have come to rest: request one quiet
    // layout on the isolated 0x0 parking boundary to drop retired slots so
    // finalizeTree() disposes them while zero Glass surfaces are dirty.
    _drainRequested = true;
    _activitySinceDrainRequest = false;
    _renderToggle?.bump();
  }

  void dispose() {
    _disposed = true;
    scopeActive = false;
    _retired.clear();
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
  set registry(_BackdropParkingRegistry value) {
    if (identical(value, _registry)) {
      return;
    }
    if (attached && identical(_registry._renderToggle, this)) {
      _registry._renderToggle = null;
    }
    _registry = value;
    if (attached) {
      _registry._renderToggle = this;
    }
  }

  int _generation = 0;

  void bump() {
    if (!attached) {
      return;
    }
    _generation++;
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
    super.detach();
  }

  @override
  void performLayout() {
    size = constraints.smallest;
    child?.layout(
      BoxConstraints(
        minWidth: 0,
        maxWidth: _generation.isEven ? 0 : 1e-6,
        minHeight: 0,
        maxHeight: 0,
      ),
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) {}
}

/// Overrides [RenderOffstage.applyPaintTransform]'s zero matrix so a parked
/// `GlassBackdropState._bounds` resolves at `(-1e6, -1e6)` instead of `(0, 0)`,
/// guaranteeing `bounds.overlaps(rect) == false` for every on-screen glass.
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

/// Drop-in wrapper around [GlassBackdrop] whose internal `_boundary` element
/// never remains in `_inactiveElements` during `flushPaint()`.
class SafeGlassBackdrop extends StatefulWidget {
  const SafeGlassBackdrop({super.key, required this.child});

  final Widget child;

  static Widget _buildParked(GlobalKey key) =>
      GlassBackdrop(key: key, child: const SizedBox.shrink());

  @override
  State<SafeGlassBackdrop> createState() => _SafeGlassBackdropState();
}

class _SafeGlassBackdropState extends State<SafeGlassBackdrop> {
  final GlobalKey _backdropKey = GlobalKey();
  _BackdropParkingRegistry? _registry;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _registry = BackdropParkingScope._maybeOf(context);
    _registry?.noteActivity();
  }

  @override
  void activate() {
    super.activate();
    _registry = BackdropParkingScope._maybeOf(context);
    _registry?.unretire(_backdropKey);
  }

  @override
  void deactivate() {
    _registry?.retire(_backdropKey, SafeGlassBackdrop._buildParked);
    super.deactivate();
  }

  @override
  Widget build(BuildContext context) =>
      GlassBackdrop(key: _backdropKey, child: widget.child);
}

/// Drop-in wrapper around [GlassPage] whose internal [GlassBackdrop]
/// (`liquidum/lib/src/bars/page.dart:941`) never remains in
/// `_inactiveElements` during `flushPaint()`.
class SafeGlassPage extends StatefulWidget {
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
  State<SafeGlassPage> createState() => _SafeGlassPageState();
}

class _SafeGlassPageState extends State<SafeGlassPage> {
  final GlobalKey _pageKey = GlobalKey();
  _BackdropParkingRegistry? _registry;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _registry = BackdropParkingScope._maybeOf(context);
    _registry?.noteActivity();
  }

  @override
  void activate() {
    super.activate();
    _registry = BackdropParkingScope._maybeOf(context);
    _registry?.unretire(_pageKey);
  }

  @override
  void deactivate() {
    _registry?.retire(_pageKey, SafeGlassPage._buildParked);
    super.deactivate();
  }

  @override
  Widget build(BuildContext context) => GlassPage(
    key: _pageKey,
    title: widget.title,
    largeTitle: widget.largeTitle,
    onBack: widget.onBack,
    leading: widget.leading,
    actions: widget.actions,
    toolbar: widget.toolbar,
    searchController: widget.searchController,
    searchPlaceholder: widget.searchPlaceholder,
    onSearchChanged: widget.onSearchChanged,
    onSearchSubmitted: widget.onSearchSubmitted,
    backgroundColor: widget.backgroundColor,
    child: widget.child,
  );
}

/// Drop-in wrapper around [GlassTabScaffold] (landscape orientation) whose
/// internal [GlassBackdrop] (`liquidum/lib/src/tab_scaffold.dart:481`) never
/// remains in `_inactiveElements` during `flushPaint()` on rotation.
class SafeGlassTabScaffold extends StatefulWidget {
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
  State<SafeGlassTabScaffold> createState() => _SafeGlassTabScaffoldState();
}

class _SafeGlassTabScaffoldState extends State<SafeGlassTabScaffold> {
  final GlobalKey _scaffoldKey = GlobalKey();
  _BackdropParkingRegistry? _registry;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _registry = BackdropParkingScope._maybeOf(context);
    _registry?.noteActivity();
  }

  @override
  void activate() {
    super.activate();
    _registry = BackdropParkingScope._maybeOf(context);
    _registry?.unretire(_scaffoldKey);
  }

  @override
  void deactivate() {
    _registry?.retire(_scaffoldKey, SafeGlassTabScaffold._buildParked);
    super.deactivate();
  }

  @override
  Widget build(BuildContext context) => GlassTabScaffold(
    key: _scaffoldKey,
    tabs: widget.tabs,
    selectedColor: widget.selectedColor,
    unselectedColor: widget.unselectedColor,
    badgeColor: widget.badgeColor,
    brightness: widget.brightness,
    adaptive: widget.adaptive,
    labelStyle: widget.labelStyle,
    glassColor: widget.glassColor,
    indicatorColor: widget.indicatorColor,
    lensColor: widget.lensColor,
    glass: widget.glass,
    indicator: widget.indicator,
    lens: widget.lens,
    backgroundColor: widget.backgroundColor,
    barMargin: widget.barMargin,
    barPadding: widget.barPadding,
    accessory: widget.accessory,
    minimizeOnScroll: widget.minimizeOnScroll,
    reduceTransparency: widget.reduceTransparency,
    initialIndex: widget.initialIndex,
    onTabChanged: widget.onTabChanged,
    controller: widget.controller,
  );
}
