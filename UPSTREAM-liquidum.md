# UPSTREAM — liquidum 1.0.3 fix requests from Mini Glass

**App:** `thematuuuu-netizen/mini-glass-flutter` @ `9808645` (+ Round 15 Phase 1-3) on `arena/4458daec-mini-glass-flutter` (exact import of `arena/dcf1b8f2` @ `9808645`). **Kit:** `liquidum` `1.0.3` (`mohamedalsamrai/liquidum`, Vulkan/Impeller, Android arm64 POCO X6 Pro). **CI:** `flutter analyze` 0 errors, `flutter test` green; phone verification is the only acceptance (see each request's Verify). **Rule:** No kit patch/fork/vendor, no `src/` imports from `lib/` — these are upstream requests only; the user decides whether to file them.

---

## Request 1 — Export `LiquidLens.precache()` (first-show lens shader jank)

**Symptom (phone):** First time a lens control appears (a `GlassSwitch`, `GlassSlider`, or `GlassSegmentedControl` on the Controls tab, or any `GlassSegmentedControl` in Glass/Sheets), the frame stutters / drops. Subsequent shows of the same control are smooth. The stutter is the lens shader compiling on first paint.

**Mechanism (kit file:line):**
- `lib/src/lens/lens.dart:265` — `static final ShaderProgram _program = ShaderProgram('lens.frag');`
- `lib/src/lens/lens.dart:269` — `static Future<void> precache() => _program.load();` populates `LiquidLens._program.program`. At `lens.dart:561-563`, if `program == null` the lens does `LiquidLens._program.load().then((_) => markNeedsPaint())`, forcing an async compile + extra repaint on the first frame.
- `lib/liquidum.dart` — public exports include `Glass.precache()` (`glass.dart:182`) and `GlassTabBar.precache()` (`tab_bar/tab_bar.dart:...`) but **not** `LiquidLens`. The class header at `lens.dart:203` says "Internal: nothing here is exported."
- App side `lib/app.dart:19-29` already calls `Glass.precache()`, `GlassTabBar.precache()`, and raw `FragmentProgram.fromAsset('packages/liquidum/shaders/lens.frag')`. Raw asset warmup does not populate `LiquidLens._program`, so the first-show jank remains.

**Why no app-side fix:** Importing `package:liquidum/src/lens/lens.dart` from `lib/` would reach an unexported API and is forbidden by RULE 2 ("no importing kit `src/` internals to reach unexported APIs"). Rendering fake/offstage `GlassSwitch`/`GlassSlider` to force compilation is also forbidden by the prompt ("do NOT render fake/offstage controls") and would add hidden `BackdropFilterLayer`s. The only correct fix is to export the API.

**Requested change:**
In `lib/liquidum.dart`, add an export for the lens precache. Minimal, non-breaking addition:
```dart
export 'src/lens/lens.dart' show LiquidLens; // or at least show LiquidLens precache
```
Alternatively, export a top-level helper:
```dart
Future<void> precacheLiquidLens() => LiquidLens.precache();
```
The name `LiquidLens.precache()` must remain the same so existing diagnostics referencing `lens.dart:269` stay valid.

**Verify on phone after kit update:**
- Update `pubspec.yaml` to `liquidum` version that includes the export.
- In `lib/app.dart:19-29`, add `LiquidLens.precache()` to `precacheShaders()` next to `Glass.precache()`/`GlassTabBar.precache()`.
- Build release APK (`flutter build apk --release --target-platform android-arm64`), install on POCO X6 Pro, cold-launch, immediately open Controls tab and drag a slider / tap a switch / switch the segmented control. With `adb shell dumpsys gfxinfo` or DevTools Performance overlay: the first frame's `Raster` time should no longer spike with `CompileShader` / lens shader compilation; the first interaction should match subsequent ones. No visual change.

---

## Request 2 — `RepaintBoundary` inside `_GlassAlert` around `CupertinoTextField` (typing repaint)

**Symptom (phone):** While typing in the Sheets alert's text field (e.g., "Rename Playlist" alert), every keystroke causes the alert's glass to repaint and raster jank is observed. User-reported profile while typing: avg raster 22.8 ms, 226/230 frames over 8.3 ms budget on prior builds. At rest the app is 0 frames/s; the cost is per-keystroke only when the alert is open.

**Mechanism (kit file:line):**
- `lib/src/glass_alert.dart:743` (and `874`) — `_GlassAlert.build` places `CupertinoTextField` (`RenderEditable`, `isRepaintBoundary == false`) directly inside `Glass(interactive: true)` which renders via `_GlassPasses` with 3 `BackdropFilterLayer`s (`glass_render.dart:628-644,683-687`).
- Without an inner `RepaintBoundary`, `RenderEditable`'s caret/text dirty marks the ancestor `Glass` render object, invalidating its 3 filter layers per keystroke. The alert's `FrameSampler` (50 ms) then re-samples backdrop luma, potentially flipping tint.
- App-side viewInsets isolation is already correct and test-guarded (`lib/widgets/section_page.dart:246-264` `_ZeroViewInsetsMediaQuery`, `test/round14_perf_fixes_test.dart` Phase 3 asserts 0 Shell/scaffold rebuilds on typing/viewInsets). No further app isolation exists because the `CupertinoTextField` is created by the kit, not by app code.

**Why no app-side fix:** The text field is instantiated inside `showGlassAlert`'s `_GlassAlert` widget (kit-owned). The app passes only `GlassAlertTextField` data, not the widget tree; it cannot insert a `RepaintBoundary` between the kit's `Glass` and its `CupertinoTextField` without forking the kit. Wrapping the `showGlassAlert` call site in a `RepaintBoundary` does not change the alert's internal paint boundary.

**Requested change:**
Inside `_GlassAlert` (`glass_alert.dart:743` region), wrap each `CupertinoTextField` child in a `RepaintBoundary`:
```dart
RepaintBoundary(child: CupertinoTextField(...))
```
This is the same pattern kit already uses for static content in `scroll_repaint.dart` (`RepaintBoundary` around plain blocks). It confines `RenderEditable`'s repaint to its own layer; the alert's 3 filter passes then repaint only when the alert itself changes, not on each caret blink or character insertion.

**Verify on phone after kit update:**
- Rebuild release APK with updated liquidum.
- Open Sheets → "Rename Playlist" alert, type a word, watch USB DevTools Performance timeline (or `adb shell dumpsys gfxinfo`). Before: each keystroke shows 3 `BackdropFilterLayer` repaints per `GlassAlert` (`_GlassPasses.paint`). After: the alert's glass layers should no longer repaint on keystrokes; only the text field's `RepaintBoundary` should repaint. Shell/tab-bar rebuilds should remain 0 (already test-guarded). No visual change to the alert.

---

## Request 3 — Fewer/cheaper backdrop-filter passes per glass surface (scroll raster)

**Symptom (phone):** Scrolling any dense page (Glass, Controls, Buttons, Sheets) shows elevated raster time (user reports 15–54 ms across rounds, 26–54 ms typical) and the reference `liquidum-test` example (0 in-page glass) scrolls smooth on the same POCO X6 Pro. The cost scales with glass density, not with Dart build time (UI thread already ~10 ms, test-guarded at 0 rebuilds on scroll via `perf_test.dart` and `rebuild_count_test.dart`).

**Mechanism (kit file:line):**
- `lib/src/glass_render.dart:410,628-644,683-687` — `_RenderGlass.paint` calls `getTransformTo(null)` (screen-space) and each visible `Glass`/`GlassButton`/`GlassGroup` pushes **3 `BackdropFilterLayer`s** per frame while scrolling (`_frostHeavy` + `_frostLight` sharing private `_frostCapture`, plus `_glassLayer` shader). This is a screen-space shader requirement, not an app bug.
- `lib/src/glass_backdrop.dart:316` + `frame_sampler.dart:49-71` — page backdrop `_take()` does `OffsetLayer.toImage(pixelRatio)` GPU snapshot + readback when `FrameSampler` (per-`Glass`, 50 ms interval, `glass.dart:248`, `glass_backdrop.dart:368` at 250 ms for tab bar) asks after each drawn frame (`re-arms post-frame`, only while frames are drawn).
- `lib/src/tab_bar/tab_bar.dart:1246-1263,2012-2088,2142-2150` — each `_RenderGlassTabBar` owns 5 `LayerHandle<BackdropFilterLayer>` and pushes **4 active `BackdropFilterLayer`s** per normal frame (plus accessory `Glass`). `TwoRowTabScaffold` mounts **two** portrait tab bars (`lib/widgets/two_row_tab_scaffold.dart:385,397`) → 8–11 layers across both bars + `NowPlaying` + `GlassPage` bar `GlassGroup` + `ScrollEdgeEffect`.
- App density (honest): `lib/sections/glass_section.dart` 14–15 `Glass` surfaces → 45 filter layers + 1 lens; `lib/sections/controls_section.dart` 7–11 `Glass` + 5–7 switches/sliders/segmented; `lib/sections/buttons_section.dart` 15 `GlassButton`; `lib/sections/sheets_section.dart` 13 `GlassButton`. Total visible filter layers per scroll frame easily exceeds 50 (shared reads reduce captures from 2-per-surface to 2-shared-per-page, verified `backdrop_sharing_test.dart:99-167`, but each surface still pushes its own 3 layers).
- Comparison is honest: `liquidum-test`/`example/lib/feed.dart` has **0 in-page glass** and 1 tab bar, so its scroll raster is trivial. Our app deliberately has 15+ glass surfaces per page + 2 portrait bars; the kit's current per-surface layer cost is the structural multiplier.

**Why no app-side fix:** Sharing is already optimal (`SectionPage` sibling `SafeGlassBackdrop` stack at `lib/widgets/section_page.dart:186-236` — 2 shared captures per page instead of 2 per surface). Lazy lists are optimal (`ListView.builder` with `scrollCacheExtent: 0`, `SectionSlot.pair` flattened, `SearchSection` lazy). Photos are sized/precached (`ResizeImage` cap at `art.dart:44-64`, precached at rest `app.dart:39-76,100-119`). Tab icons are identity-stable (`shell.dart:75-92`). Any further reduction would require removing glass, whitening background, or replacing the tab bar — all forbidden ("reduce COST, never the thing itself"). Only the kit can make a `Glass` surface cheaper (e.g., fewer passes, shared sampling, or a unified filter pass for non-overlapping frosts).

**Requested change (kit-side, design-preserving):**
- Option A: Reduce per-surface `BackdropFilterLayer` count from 3 to 1 shared + 1 glass, or merge non-overlapping frosts into a single filter pass via the existing `GlassShare` (today `share.frosts` already collects slots; the compositor still creates one `BackdropFilterLayer` per frost slot at `glass_render.dart:628-644`). A single backdrop filter over the page's non-overlapping `frostKey` rects would cut layers from 3×N to 1+M (M = glass passes).
- Option B: Cheaper shared sampling — cache the backdrop snapshot for the duration of a scroll frame and reuse it across all surfaces instead of re-sampling per surface per frame via `getTransformTo(null)` + `_take()`.
- The app makes no demand on visuals: the glass look, palette, density (15+ surfaces/page), and two portrait bars stay exactly as they are.

**Verify on phone after kit update:**
- Rebuild release APK with updated liquidum (no app change).
- Scroll Glass and Controls pages on POCO X6 Pro with DevTools Performance → Frame Analysis → Raster thread. Before: avg raster 20–30 ms, 3×N + 8 tab-bar layers per scroll frame. After: raster avg should drop toward 8.3 ms budget (120 Hz) at same glass density, with identical visuals (no whitening, no glass removal). Use `perf_test.dart:183-191` rest invariant (0 frames/s) as regression guard.

---

## Request 4 — `GlassBackdropState` clears `_mounted` in `deactivate` (inactive-element paint exception)

**Symptom (phone, now fixed app-side but remains a kit invariant):** On tab switch, scroll detach (`ScrollCacheExtent.pixels(0)`), or route pop, the app previously hit `FlutterError: Cannot get renderObject of inactive element` / `glassBackdropUnder` hitting `_ElementLifecycle.inactive` during `PipelineOwner.flushPaint()` (`glass_backdrop.dart:138-153` range). Round 14 added `BackdropParkingScope` 3-tier parking to work around it; 0 exceptions are now asserted in `round14_perf_fixes_test.dart` Phase 2 and `design_test`. The kit invariant is still wrong.

**Mechanism (kit file:line):**
- `lib/src/glass_backdrop.dart:138-153` — `GlassBackdropState` removes itself from the static `GlassBackdrop._mounted` list in `dispose()` only, not in `deactivate()`. During `flushPaint()` (which runs between `deactivate` and `dispose` of a detaching subtree), `glassBackdropUnder(rect)` (`glass_backdrop.dart:33-41`) iterates `_mounted` and can return a `GlassBackdropState` whose element is already `inactive` (`_ElementLifecycle.inactive`). Its `_holds(glass)` check then touches `state.context.findRenderObject()` on an inactive element, triggering the exception and aborting the first glass paint (measured ~10× burst, 175 ms UI in prior profiles).
- The reference example avoids this only because it has 0 in-page `Glass` and therefore 0 `GlassShare` lookups during detach.

**Why no app-side fix (beyond workaround):** The app's `BackdropParkingScope` (`lib/widgets/backdrop_keep_alive.dart:31+`, wired at `lib/app.dart:141-146` and `section_page.dart:674,693,751`) parks detached backdrops in a side stack so `glassBackdropUnder` finds a live backdrop instead of an inactive one. This is a workaround that adds 3-tier `StatefulWidget` parking complexity (~3 files) and must drain synchronously post-frame. The correct location is the kit's `GlassBackdropState` itself.

**Requested change:**
In `lib/src/glass_backdrop.dart`, override `deactivate()` and remove from `_mounted` there, re-adding in `activate()` if the state is reinserted (standard `State` lifecycle for `_mounted`-like globals). Minimal patch:
```dart
@override
void deactivate() {
  GlassBackdrop._mounted.remove(this);
  super.deactivate();
}
@override
void activate() {
  super.activate();
  GlassBackdrop._mounted.add(this);
}
@override
void dispose() {
  GlassBackdrop._mounted.remove(this); // idempotent
  super.dispose();
}
```
Or the simpler minimal fix: clear `_mounted` in `deactivate` instead of only `dispose` (`deactivate` is where the element becomes inactive; `dispose` is too late for `flushPaint` lookups).

**Verify on phone after kit update:**
- Remove `BackdropParkingScope` tiers from `lib/widgets/section_page.dart`, `lib/app.dart`, and `lib/widgets/backdrop_keep_alive.dart` (or just disable them behind a flag) and re-run `test/round14_perf_fixes_test.dart` paint-phase probe + `test/tab_switch_frame_test.dart` (popHandlerBuilds==2) + manual tab switch / scroll detach on POCO X6 Pro. Before kit fix: ~10 `FlutterError` exceptions per switch, first paint aborted. After: 0 exceptions even without parking, identical to the post-Round-14 app behavior but with the workaround removed. No visual change.

---

**Note on prior Round 5 disclosure:** These 4 requests supersede any earlier draft mentions of the same kit lines in `BUILD_CHECKLIST.md` Round 13/14 notes. Each request above includes symptom, exact kit file:line, why no app-side fix exists, exact requested change, and phone verification steps. The user will decide whether to file them upstream — do not open GitHub issues from this file.
