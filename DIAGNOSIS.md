# Mini-Glass DIAGNOSIS — 6-pass debugging run (re-run, correct branch)

**Working branch (fixed by the Arena session — cannot be changed):** `arena/3bae0179-mini-glass-flutter`
**Diagnosed code:** `arena/dcf1b8f2-mini-glass-flutter` @ **`980864564c00385265595121d6393952b9f2905e`** (verified character by character against `git ls-remote origin`; inspected read-only via a temporary local ref — this session is not allowed to check out or push to any other branch, so the target tree was read with `git archive`/`git show`, never checked out).
**Kit:** liquidum 1.0.3 (`pubspec.yaml:17` of the target commit; `liquid_glass_widgets`: **NOT PRESENT** — `git grep` over the target commit: none)
**Checked files (all PRESENT at the target commit):** `lib/widgets/section_page.dart`, `lib/widgets/two_row_tab_scaffold.dart`, `lib/widgets/backdrop_keep_alive.dart`, `lib/sections/` (10 sections), `lib/debug/` (`rebuild_counter.dart`, `history_panel.dart`, `vm_recorder.dart`, `device_probe.dart`)
**AnimationController in target `lib/`:** NONE (`git grep` over target commit: none — static photo backdrop since Round 8)
**BUILD_CHECKLIST.md at target commit:** Round 13 (§line 704) + Round 14 (§line 755) present
**Assets:** `assets/photos/` (8 Unsplash photos incl. `milky_way.jpg`)
**Previous DIAGNOSIS.md (6 commits `620332a`→`f87b7ca` on this branch):** VOID — it diagnosed the dead 2026-12-03 single-file code at `fcdcd37`, not the phone-tested app. It is replaced by this file; nothing was copied from it.
**Date:** 2026-12-07. **Mode:** DIAGNOSIS ONLY — no code was changed in any pass. `DIAGNOSIS.md` is the only file created/modified.

*Receipt committed + pushed before Pass 1, per the re-run prompt §0.4.*

---

## §1 — Scroll (Pass 1: "scroll is still laggy")

**Diagnosed code:** `arena/dcf1b8f2` @ `9808645` (read-only), kit liquidum 1.0.3 source from `mohamedalsamrai/liquidum` @ v1.0.3. All file:line below are from that code. Phone numbers quoted from the pass files are the **user's** measurements, not mine; my numbers are code/test facts only. UI vs raster separated.

### What the scroll path actually is (traced, file:line)

Scroll event → `ScrollPosition` notifies → `RenderScrollRepaintBoundary.markNeedsPaint` (`lib/widgets/scroll_repaint.dart:59,67` — every glass-bearing list item repaints on every scroll move, by design: kit shaders need screen-space pixels, `_RenderGlass.paint` calls `getTransformTo(null)` at `liquidum/lib/src/glass_render.dart:410`) → each visible glass surface pushes **3 `BackdropFilterLayer`s** (`glass_render.dart:628-644,683-687`) reading a **shared** backdrop capture → page `SafeGlassBackdrop._take()` re-snapshots the backdrop via `OffsetLayer.toImage(pixelRatio: …)` (`glass_backdrop.dart:316`) when `FrameSampler` asks (`frame_sampler.dart:49-71` — re-arms after every drawn frame, throttled by `interval`) → raster thread pays filters + snapshot.

### Suspects — verdicts (verified from code, not from Round 13/14 claims)

1. **Per-surface unshared `BackdropFilter`s** — **RULED OUT as the current state**: `SectionPage` places `SafeGlassBackdrop` as a sibling `Positioned.fill` *before* the `ListView.builder` in the same `Stack` (`lib/widgets/section_page.dart:186-236`), exactly the kit's sharing contract (`glass_backdrop.dart:79-132`; `glassShareFor` returns a share when the glass is NOT held by the backdrop and sits in a sibling subtree). Sharing is structurally proven by `test/backdrop_sharing_test.dart:99-167` (`frostKey`/`glassKey` `same(...)` assertions across pages). Cost now: **2 shared screen reads per page** instead of 2 private per surface. Each lens control (switch/slider/segmented) still pushes its own 1 `BackdropFilterLayer` (`lens/lens.dart:586,661`).
2. **`saveLayer`/`Opacity`/`ShaderMask` in app code** — **RULED OUT**: grep over `lib/` finds none.
3. **Missing `RepaintBoundary`** — **RULED OUT for plain content**: plain blocks/spacers get static `RepaintBoundary` (`scroll_repaint.dart:29-34`, used at `section_page.dart:213-225`); the photo is one deliberate boundary (`lib/shell.dart:264`). Glass items intentionally repaint on scroll (suspect #1's mechanism).
4. **`cacheExtent`/eager list** — **RULED OUT**: `ListView.builder` with `scrollCacheExtent: ScrollCacheExtent.pixels(0)` (`section_page.dart:193-199`); `SectionSlot.pair` flattens into independent lazy items in portrait (`:155-176`); search list is lazy (`lib/sections/search_section.dart:151`). Round 14's "lazy slivers / lazy SearchSection" claims: **CONFIRMED**.
5. **Mid-scroll photo decode / full-res sampling** — **RULED OUT**: background `milky_way` (1000×2170) is static, drawn once behind everything in a `RepaintBoundary` (`shell.dart:264`), capped to physical display size via `ResizeImage` (`lib/widgets/art.dart:44-64`) and precached at launch (`lib/app.dart:39-76`); thumbnails decoded at 176 px (`:71-72`); all photos precached after launch rest (`app.dart:100-119`). No `Image` is decoded during scroll.
6. **Round 14 parking/sharing active on every page** — `BackdropParkingScope` present (`lib/widgets/backdrop_keep_alive.dart:31+`, wired at `lib/app.dart:141-146`); `SafeGlassBackdrop/Page/TabScaffold` tiers at `:674,693,751`. **CONFIRMED present.**

### Remaining raster cost while scrolling (ranked)

- **LIKELY (structural, kit-level):** every visible glass surface repaints 3 backdrop-filter passes per scroll frame (screen-space shader requirement, `glass_render.dart:410` + `scroll_repaint.dart:59,67`). Page counts from grep: Glass tab 14 `Glass` + 3 `GlassButton` + 3 `GlassGroup`; Controls 7 `Glass` + 5 switches + 7 sliders; Buttons 15 `GlassButton`; Sheets 13 `GlassButton`. The reference `liquidum-test` example has **0 in-page glass** — that is why it scrolls smooth on the same phone; the fault is our glass density over moving content, not the kit's correctness.
- **LIKELY:** two portrait `GlassTabBar`s each push **4 active `BackdropFilterLayer`s per frame** (5 handles; `tab_bar.dart:1246-1263,2012-2088,2142-2150`; 20 textual `BackdropFilterLayer` lines in `tab_bar.dart`) → 8–11 layers across both bars + `NowPlaying` accessory, plus `GlassPage`'s bar `GlassGroup` + `ScrollEdgeEffect`. `TwoRowTabScaffold` mounts both bars in portrait (`two_row_tab_scaffold.dart:385,397`).
- **POSSIBLE:** per-frame `BackdropFilterLayer.filter=` re-assignment cost (seen in the fader-drag profile, `slider.dart:162` family) and the backdrop `_take()` GPU snapshot+readback per sample (`glass_backdrop.dart:215-236,316`).

**Numbers:** UI thread — scroll rebuilds were verified ~0 on CI run #103 (claim; the structural tests `test/perf_test.dart:183-191` assert 0 rest frames after visiting every tab, 0 hidden-tab sampling). Raster thread — the user's phone: scroll raster 26–54 ms (Round 10–11), 15–24 ms debug Round 13 (claims; not re-measured here). I claim no phone numbers.

**Proposal (not applied):** none that changes the look — the remaining lever is kit-level (fewer filter passes per surface or cheaper shared sampling), which per the rules must be reported as an upstream fix request, not patched.

**End of §1. Diagnose only — no code changed.**

---

## §2 — Glass colour / icons (Pass 2: "glass colour shifts, icons change")

### The tint path (traced in kit source, file:line)

Every `Glass` runs its own `FrameSampler(interval: 50ms, sample: _sample)` (`liquidum/lib/src/glass.dart:248-250`; same for `GlassGroup` at `:530-532`; the tab bar's `GlassBrightness` at 250 ms, `glass_backdrop.dart:368`). `_sample` (`glass.dart:363-393`) computes `backdrop.meanLuma(rect)` — which is a full backdrop `OffsetLayer.toImage` snapshot + `toByteData` readback (`glass_backdrop.dart:245-247, 316`) — and when the measured luma crosses the hysteresis thresholds it calls `_wake()` → tint animation repaints the glass (`:387-393`). `FrameSampler` re-arms itself after **every drawn frame** (`frame_sampler.dart:49-50`), so sampling happens exactly while frames are being drawn and stops when drawing stops.

### Suspects — verdicts

1. **Adaptive tint re-sampling moving content every scroll frame — PROVEN mechanism, bounded by motion:** while anything moves under the glass (scrolling list, tab-bar lens), each glass's 50 ms sampler re-measures luma and the tint can flip; at rest no frames are drawn → sampler sleeps → tint settles. In this app the backdrop is the **static** `milky_way` photo (`lib/widgets/art.dart:35`), so at rest the sampled content is constant — colour drift at rest is NOT expected from this path; drift **during** scroll is expected and matches "glass colour shifts while using the app".
2. **Per-frame re-capture driver** — the re-capture is frame-driven, not timer-driven: `frame_sampler.dart:49-50` (post-frame callback every frame, sample throttled per instance). In-flight snapshots are deduped on the backdrop (`glass_backdrop.dart:202`). **What keeps it alive is frames being drawn** — the same shared engine as §5; it does not run on a still screen by itself.
3. **Icon widgets rebuilding per frame — RULED OUT app-side (CONFIRMED fixed):** `Shell` pre-builds the 9 tab icons + 2 selected icons as `late final` identity-stable `Icon` lists with `ValueKey`s (`lib/shell.dart:75-92`, comment: "a tab switch must never rebuild these nine widgets"). Kit-side, `GlassTabBarState.didUpdateWidget → _wake()` still starts the bar ticker on every bar widget update (`tab_bar.dart:495,514`, `_wake` at `:374-378`) — that repaints the bar, not the icons.
4. **Photo re-decode on first tab show — RULED OUT:** all photos precached after launch rest (`lib/app.dart:100-119`), background precached at launch (`app.dart:39-76`), thumbnails at 176 px (`art.dart:71-72`).
5. **Unwarmed shader on some surfaces — LIKELY (first-show only):** `precacheShaders()` (`lib/app.dart:19-29`) warms `Glass.precache()`, `GlassTabBar.precache()` and 4 raw fragment assets, but **not** `LiquidLens.precache()` (`lens.dart:269`), which is unexported — so the lens shader used by switches/sliders/segmented control can still compile on first show. Matches "colour/icons change on first showing", not idle drift.
6. **"Sudden purple then gone" (Round 2) — RULED OUT in current code:** that was the animated gradient blob (0 `AnimationController`s in `lib/`, verified by grep; static photo since Round 8, `shell.dart:262-265`).

### White-background idea (evaluate only — NOT implemented)

A plain light backdrop would pin the luma measurement to one side of the thresholds, so the adaptive tint would stop flipping — but it would **not** stop re-sampling during scroll (content still moves under the glass), and it fights the standing rule that glass needs rich detailed content behind it. Trade-off recorded; not recommended as a fix for drift.

**Numbers:** UI — tint flips are animated (`_dark.animateTo`, `glass_backdrop.dart:386-391`, 300 ms) and only on luma threshold crossings. Raster — each sample is one snapshot+readback per backdrop (deduped), each flip repaints the glass's 3 filter passes. No phone numbers claimed by this pass.

**Proposal (not applied):** none for colour stability at rest (already settles); for first-show pops, warm `LiquidLens` via an exported precache (upstream fix request: export `LiquidLens.precache()` from `package:liquidum/liquidum.dart`).

**End of §2. Diagnose only — no code changed.**

---

## §3 — Tab switch (Pass 3: "Settings → Glass switch feels like loading")

### Suspects — verdicts (verified from code)

1. **First-show photo decode + intrinsic layout passes — PARTLY TRUE.**
   - Photos: **RULED OUT** — all photos precached after launch rest (`lib/app.dart:100-119`); background precached at launch (`app.dart:39-76`); nothing decodes on first tab show.
   - Intrinsic passes: kit `_RenderSegmentedBox.computeDryLayout` still calls `_labels.getMaxIntrinsicWidth` (`liquidum/lib/src/controls/segmented.dart:550,565,740-749`). The app's `SegmentLabel` (`lib/widgets/art.dart:249-266`) skips `FittedBox` only for short mixed-case labels (≤5 chars, not all-caps); the main `SONGS/PROJECT/SETTINGS/UPDATES` row is all-caps, so it **still uses `FittedBox`** → the intrinsic/dry-layout passes on the Glass-tab path are **NOT eliminated** (Round 14's "FittedBox skip" claim is PARTLY TRUE — controls_section labels only).
2. **All 10 tabs rebuilding on switch — RULED OUT (CONFIRMED fixed):** cached `_slotWidgets` with active/built check (`lib/widgets/two_row_tab_scaffold.dart:126,517-528`); `NavigatorPopHandler` only on the active tab (`:543-549`); `test/tab_switch_frame_test.dart:143` asserts `popHandlerBuilds == 2` (the 9→2 claim holds in the test). Landscape path: kit `GlassTabScaffold` keeps visited tabs mounted (`tab_scaffold.dart:499-505,592-606`).
3. **`Dormant` destroys the hidden tab — CONFIRMED, and it IS the first-show driver:** every page is wrapped in `Dormant` (`lib/shell.dart:99-157`), which returns `SizedBox.shrink()` for hidden tabs (`lib/widgets/dormant.dart:36-45`). Settings→Glass therefore **unmounts the whole Settings section and rebuilds the Glass section from scratch** — page build + ~20 glass surfaces mounting + first backdrop snapshot + (per §2 suspect 5) possibly the un-warmed lens shader. This matches the measured pattern: the spike is the FIRST showing of a tab, some switches clean.
4. **Route transition work** — the per-tab `Navigator` is created once and cached (`_navigatorPages[i] ??=`, `two_row_tab_scaffold.dart:551-559`); `BackdropParkingScope` parks retiring kit keys (`lib/widgets/backdrop_keep_alive.dart:31+`) — present, **CONFIRMED**.
5. **`SectionSlot.pair` eager pair build — RULED OUT:** portrait flattens pairs into independent lazy `ListView.builder` items (`lib/widgets/section_page.dart:155-176,193-199`); wide landscape pairs them (`:140-154`). **CONFIRMED** lazy on the portrait path.
6. **Paint-exception burst — CONFIRMED as first-show-only and app-side worked around:** root cause is kit-side — `GlassBackdropState` leaves `_mounted` only in `dispose`, not `deactivate` (`liquidum/lib/src/glass_backdrop.dart:138-153`), so `glassBackdropUnder` hits an inactive element during `flushPaint` when `Dormant` unmounts a tab; the burst stops when the frame completes. `BackdropParkingScope` (`backdrop_keep_alive.dart:8-30`) parks the retiring `GlobalKey`s before `flushPaint`. Not the driver of later slowness.

### Switch trace (Settings → Glass, portrait)

tap → `GlassTabController` notifies → `Dormant` builders rebuild (10×) but return cached/shrink → `_slot` returns cached widget for unchanged slots (`two_row_tab_scaffold.dart:517-528`) → Glass slot rebuilds `SectionPage` from scratch (`dormant.dart:41-43`) → `ListView.builder` mounts visible items only (`cacheExtent: 0`) → ~14 `Glass` + 3 `GlassButton` + 3 `GlassGroup` mount, each starting a 50 ms `FrameSampler` (`glass.dart:248`) → first `BackdropFilter` paints with screen-space coords → first backdrop `toImage` snapshot (`glass_backdrop.dart:316`).

**Numbers:** UI — the user's DevTools trace of frame 2974 (UI build 66.5 ms, raster 263.6 ms, 17 intrinsic passes) is the **user's** claim, consistent with the code path above; I verified the mechanism (Dormant rebuild + intrinsic passes still present for all-caps segmented labels + first-mount filter paints), not the numbers. Raster dominates (first paint of the tab's glass), UI second. No phone numbers claimed by this pass.

**Proposal (not applied):** keep-alive for visited tabs would trade the Dormant culling contract (enforced by `test/culling_test.dart:56`, `test/perf_test.dart:192` hidden-sampling==0) — so instead: skip `FittedBox` for all-caps labels too when they fit (extend `SegmentLabel`), and warm the lens shader (§2 proposal).

**End of §3. Diagnose only — no code changed.**

---

## §4 — Typing (Pass 4: "typing in email/text fields is laggy")

### Suspects — verdicts (verified from code)

1. **`viewInsets`/`MediaQuery` cascade — RULED OUT as a shell-wide rebuild (Round 14 claim CONFIRMED on every path):** `_Environment` never subscribes to `MediaQuery` — it pre-builds `body` and hands it to `_SettingsMediaQuery`, whose `copyWith` touches only `platformBrightness/disableAnimations/highContrast/boldText`, passing `viewInsets` through unchanged (`lib/app.dart:190-236`, comment at `:196-199`). `TwoRowTabScaffold` subscribes only to `MediaQuery.viewPaddingOf` (`lib/widgets/two_row_tab_scaffold.dart:254`, comment `:250-253`); the only `viewInsetsOf` read is scoped inside `_TabBarPositioned` for bar lift (`:605`). Toolbar-less pages zero `viewInsets` above `GlassPage` via `_ZeroViewInsetsMediaQuery` (`lib/widgets/section_page.dart:242-257`, comment `:236-241`). Test-guarded: `test/round14_perf_fixes_test.dart` (4th test) asserts typing in an alert rebuilds **none** of `SheetsSection`, `SectionPage`, `Shell`, `TwoRowTabScaffold`.
2. **`CupertinoTextField` inside glass without inner `RepaintBoundary` — CONFIRMED kit-side, still live:** `liquidum/lib/src/glass_alert.dart:743` mounts `CupertinoTextField` (`RenderEditable`, not a repaint boundary) directly inside the alert's `Glass`; grep finds no `RepaintBoundary` in `glass_alert.dart`. Every keystroke/caret move dirties the alert's 3 `BackdropFilterLayer` passes (`glass_render.dart:628-644,683-687`). This is the remaining per-keystroke raster cost in alerts. **Upstream fix needed:** wrap the field in a `RepaintBoundary` inside `_GlassAlert`.
3. **Keyboard `adjustResize` frames propagating into Shell — RULED OUT:** per #1, keyboard frames change only `viewInsets`; no app widget above the fields subscribes to it unscoped, so no Shell/scaffold/tab rebuild per keystroke.
4. **Semantics rebuilt per keystroke — POSSIBLE (framework-normal):** `EditableText` semantics updates are inherent; the slider `_snap`-in-Semantics issue (`controls/slider.dart:162,244-252`) was mitigated app-side in Round 14 (sub-pixel filter + leaf builders), not for text fields.
5. **Per-keystroke whole-section `setState` — RULED OUT:** the only text controllers are the search field (`Shell._search`, `lib/shell.dart:69`) and the Sheets alert fields (`lib/sections/sheets_section.dart:88-118`, with `_DeferredDisposeTextController` `:524-555`). `SearchSection` listens on the controller but rebuilds only its own lazy list and ignores pure selection/IME ticks (`lib/sections/search_section.dart:82-109`). Controls sliders/switches use leaf `ValueNotifier`s (Round 14 bug-hunt fixes 3–4, `BUILD_CHECKLIST.md` Phase 7).
6. `Clipboard.hasStrings` — correctly not chased (normal).

### Keystroke trace (Sheets alert field)

key → `EditableText` → controller → `SearchSection`-style leaf listener (none for alerts) → caret/text paint invalidates `RenderEditable` → no inner boundary → the alert `Glass`'s 3 filter passes repaint (raster) → `FrameSampler` (50 ms, `glass.dart:248`) re-samples backdrop luma → possible tint repaint. UI thread stays small; **raster pays the alert glass per keystroke** (kit-side, per #2).

**Numbers:** UI — median ~3.1 ms per frame is the user's Round-13 claim; code agrees UI is small (no shell rebuilds, test-guarded). Raster — user's claim 22.8 ms avg while typing in the alert. I claim no phone numbers; the structural facts (no shell rebuild; alert glass repaints per keystroke) are from code.

**Proposal (not applied):** upstream `RepaintBoundary` inside `_GlassAlert` around each `CupertinoTextField` (`glass_alert.dart:743`); nothing app-side left to isolate.

**End of §4. Diagnose only — no code changed.**

---

## §5 — Idle heat / the sampler loop (Pass 5)

### What ticks the loop, and what stops it — answered from code

- **The sampler does NOT create frames — it follows them.** `FrameSampler._frame` re-arms `addPostFrameCallback` after every *drawn* frame and runs `sample()` at most once per `interval` (`liquidum/lib/src/frame_sampler.dart:49-71`); its own doc states "while no frames are drawn, nothing runs" (`:7-9`); it pauses when the app is not resumed (`:80-97`) and re-samples once on resume via `ensureVisualUpdate()` (`:94-96`). Each `Glass`/`GlassGroup` owns one (50 ms interval, `glass.dart:248,530`), the tab bar's brightness sampler runs at 250 ms (`glass_backdrop.dart:368`). Each sample = one backdrop `OffsetLayer.toImage` + readback (`glass_backdrop.dart:215-236,316`), deduped while in flight (`:202`).
- **The kit's tickers self-stop:** `_GlassState._tick` stops its ticker when nothing is appearing/pressing (`glass.dart:309-311`); `GlassTabBarState._tick` stops when physics/appearance/minimize are all idle (`tab_bar.dart:324-328`). `_wake()` (`tab_bar.dart:374-378`) only starts an already-stopped ticker; its callers are `didUpdateWidget` (`:514`), accessibility changes (`:488`), and pointer handlers — **no perpetual wake loop exists at this commit** (Round 14's claim is consistent with the code).
- **App side has no perpetual frame source at this commit:** grep over `lib/` — 0 `AnimationController`, 0 `Ticker`, 0 `AnimatedBuilder`; the only frame hooks are one-shot post-frame callbacks (`app.dart:60,97,111` — the precache chain stops when `hasScheduledFrame` is false; `orientation.dart:56-59` and `settings_store.dart:67-73` call `ensureVisualUpdate()` once per settings change; `backdrop_keep_alive.dart:392` one-shot parking drain).
- **Rest behaviour is test-guarded:** `test/perf_test.dart:183-191` asserts **0 frames/s at rest**, 0 after interaction, ≤1 frame/s with a finger resting, linger <250 ms after release, 0 samples from hidden tabs. CI `flutter test` is therefore evidence the app sleeps at rest *in tests*.

### Verdicts on the pass's suspects

1. **The exact line that keeps the loop alive:** there is none at idle — `frame_sampler.dart:49-50` keeps the *sampler* alive only while frames are drawn; nothing in app code at `9808645` schedules frames at idle. **The endless-frames trigger the pass asks to name: it existed in Round ≤8 (the animated gradient, 1 repeating `AnimationController`) and is GONE** — 0 `AnimationController`s verified by grep; Round 2's idle heat (2026-12-04 release) was that gradient era. Label: **RULED OUT at this commit / PROVEN for the Round-2 heat.**
2. **Release build draws no measurement code — CONFIRMED:** `kReleaseMode` guards at `lib/main.dart:28,39,52`, `lib/app.dart:152` (returns the clean tree, dropping `EmbeddedDevToolsOverlay`/`RebuildHistoryPanel`), `lib/debug/rebuild_counter.dart:65,788`, `lib/debug/vm_recorder.dart:41`, `lib/debug/history_panel.dart:35`; workflow release step strips `assets/devtools*` and restores `pubspec.yaml` before `flutter build apk --release --target-platform android-arm64` (`.github/workflows/flutter-apk.yml:113-123`). No measurement code is reachable in release.
3. **Shared-root hypothesis — LIKELY (mechanism PROVEN, phone magnitude is the user's):** during any interaction (scroll/typing/tab switch/tint flip) one engine runs per frame — per-glass 50 ms samplers → shared backdrop snapshot → glass repaint of 3 filter passes per surface + tab-bar layers. If frames stop, all four symptoms lose their engine, which is exactly what the CI rest test asserts. Whether the user's phone still heats at idle on the Round-14 APK is the user's measurement to confirm — this pass claims no phone number.
4. **`tab_bar.dart:514` wake loop — RULED OUT** as a perpetual loop (see above; ticker self-stops).
5. **What the example does differently:** `liquidum-test`'s feed has **0 in-page glass**, so its samplers have nothing to sample and its bars are a single 4-tab bar — it rests trivially. Our app's density (15+ glass surfaces per page, two portrait bars) is the multiplier on the same frame-driven engine.

**Numbers:** UI/raster — the 5114-sample idle CPU profile quoted in the pass is the user's DevTools claim on the Round-13/14 debug-era build; from code at this commit the idle frame count is 0 (test-asserted), so any idle heat on a release APK must come from a path not present in this tree. No phone numbers claimed.

**Proposal (not applied):** none needed for idle at this commit beyond keeping the "no perpetual tickers" invariant (grep-guard it in CI); the interaction-time engine is addressed in §1/§2 proposals.

**End of §5. Diagnose only — no code changed.**

---

## §6 — Bloat + rebuild proposals (Pass 6, ideas only)

### 6.1 Bloat measured from the repo (line/byte counts, not guesses) — all at `9808645` vs `main`

- **Branch vs `main`: 89 files changed, +18,222 / −568** (measured `git diff main 9808645 --shortstat`; the pass file's +18,084 was measured against an older main).
- **`lib/` — 30 files, 383,532 bytes:** sections 10 files / 160,807 B; widgets 9 / 92,184 B; **`lib/debug/` 4 files / 75,374 B** (`rebuild_counter.dart` 46,709 B alone); settings 3 / 23,102 B; design 1 / 10,564 B.
- **`test/` — 30 files, 182,369 bytes** (~1/3 of the delta is tests).
- **`BUILD_CHECKLIST.md` — 184,656 bytes (~180 KB)**, growing per round; contains full Round 13/14 transcripts (verified present at lines 704/755+).
- **Stale/pre-fix assertions in tests:** checked `test/rebuild_count_test.dart` and `test/tab_switch_frame_test.dart` — they assert the **post-fix** counts (`Shell` rebuilds 0 on tab switch `:96`; `popHandlerBuilds == 2` in `tab_switch_frame_test.dart:143`; `Dormant ≤ 22` rebuilds `:114`). No test asserts the old 9→2 / ≥60→0 pre-fix behaviour — **no stale assertions found**.
- **Duplicated glass wiring:** the 10 sections each construct their own `Glass`/`TunedGlass`/`Panel`/`Block` scaffolding, but the shared parts (page shell, backdrop stack, lazy list, repaint policy, `SafeGlass*` wrappers, `SectionSlot`) are already factored into `lib/widgets/` — duplication is mostly per-section *content*, not copy-pasted plumbing. `RebuildCounter.record(...)` calls are scattered through section builds (measurement hooks inside app widgets).
- **Dead code candidates:** `lib/debug/*` (75 KB) is the big one — provably absent from release (§5), but it lives inside `lib/`; `material_ui`-style unused deps: none found in target `pubspec.yaml` (liquidum only + embedded_devtools).
- **Measurement separation:** verified in §5 — all debug code is `!kReleaseMode`-gated and stripped from the release APK path by the workflow. Structure is sound; only the *location* (inside `lib/`) is debatable.

### 6.2 Rebuild proposals — IDEAS ONLY, nothing implemented (must address §§1–5 findings)

- **Structure:** one shared showcase scaffold already exists (`SectionPage` + `SafeGlassBackdrop` sibling stack + `TwoRowTabScaffold` cached slots). Target file list for a cleanup: keep `lib/widgets/{section_page,scroll_repaint,backdrop_keep_alive,two_row_tab_scaffold,dormant,tab_scope,art,pressable,now_playing}.dart`, `lib/shell.dart`, `lib/design/tokens.dart`, `lib/settings/*`; move `lib/debug/*` out of the app package (e.g. a `tool/` QA harness or a separate dev-only package) so the release path cannot even import it.
- **State:** keep everything leaf-scoped (`ValueNotifier`s — the Round-14 pattern in buttons/tab_bar/controls sections is the model); the remaining section-wide `setState`s are in `date_section.dart` (date picks) — fine, they're user-initiated, not per-frame.
- **Images:** already correct per §1 (precache at rest, sized decode, static background in one `RepaintBoundary`) — keep as-is in any rebuild.
- **Glass rendering:** render-once/snapshot is legitimate ONLY for the static photo and plain blocks (already done); live sampling must stay for scrolling glass — the honest limit from §1: real glass over moving content cannot be zero-render. Upstream asks collected from §§1–5: export `LiquidLens.precache()` (§2), add `RepaintBoundary` inside `_GlassAlert` around `CupertinoTextField` (`glass_alert.dart:743`, §4), move `GlassBackdropState` removal from `dispose` to `deactivate` (`glass_backdrop.dart:138-153`, §3), reduce per-surface filter passes (§1).
- **Measurement separation:** keep the `!kReleaseMode` guards + workflow asset strip (verified working, §5); additionally relocate debug code out of `lib/`.
- **Code reduction targets:** `BUILD_CHECKLIST.md` 180 KB → archive old rounds to `docs/archive/` and keep a current-state summary; `lib/debug/` 75 KB → move out of the package. Honest new size if done: ~+12k/−0.5k vs main instead of +18.2k, with zero behaviour change.
- **Step order if approved:** (1) relocate `lib/debug` → verify `flutter analyze` 0 errors + all 30 tests green + release workflow still strips nothing-needed; (2) archive stale checklist rounds → docs only; (3) file the 4 upstream liquidum issues; (4) per-step acceptance = CI green, final acceptance = user's POCO X6 Pro phone test (only the user can prove a phone win).

**End of §6. Diagnose only — no code changed. End of all 6 passes.**
