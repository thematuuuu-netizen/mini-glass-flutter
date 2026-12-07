# Mini-Glass DIAGNOSIS — 6-pass debugging run

**Branch under diagnosis:** `arena/3bae0179-mini-glass-flutter` @ `fcdcd37` (this checkout; the branch currently equals `main` — measured `git diff main HEAD`: +0/−0 lines).
**Date:** 2026-12-07. **Mode:** DIAGNOSIS ONLY — no code was changed in any pass. Every section was committed + pushed on its own, in order, per the run order file.

## Scope note — read first (honesty about what was diagnosed)

The six pass files were authored against branch `arena/dcf1b8f2-mini-glass-flutter` (HEAD `9808645…`, verified present on origin) — the 10-tab liquidum showcase with `lib/widgets/section_page.dart`, `two_row_tab_scaffold.dart`, `dormant.dart`, `lib/debug/*`, a `milky_way` photo, etc. **This checkout is `fcdcd37`, which predates that work.** Its entire app is one file:

- `lib/main.dart` — 197 lines. Kit in use: **`liquid_glass_widgets` 1.25.0** (`pubspec.yaml:40`, `pubspec.lock`), **not** liquidum 1.0.3.
- `test/widget_test.dart` — 15 lines, one smoke test.
- `BUILD_CHECKLIST.md` — 116 lines; the *plan* to rebuild with liquidum, 0/11 parts done.

So each section below first states what is **provable from the code in THIS checkout** (with file:line), then marks the pass-file premises that reference absent files as **NOT PRESENT IN THIS CHECKOUT** rather than pretending to verify them. Kit-internal claims (sampler loops, `BackdropFilter` counts inside `liquid_glass_widgets`) cannot be verified from this sandbox — no Flutter SDK, empty pub cache, and pub.dev is not reachable — so they are labelled **UNPROVEN HERE**.

**Measurement basis for all sections:** code reading only. No phone numbers are claimed anywhere in this file — the user's POCO X6 Pro measurements cited in the pass files belong to the `arena/dcf1b8f2` branch's release APK, not to this checkout. UI-thread vs raster-thread statements are separated per section.

---

## §1 — Scroll (Pass 1: "scroll is still laggy")

**Symptom as filed:** scrolls still laggy on the Round-14 release APK (run `47708316540`). That APK was built from `arena/dcf1b8f2`, not from this checkout.

**What exists in this checkout:** there is **no scrollable at all** — grep over `lib/` finds no `ListView`, `GridView`, `ScrollView`, `CustomScrollView`, `cacheExtent` (verified 2026-12-07). The single screen (`MiniGlassHome`, `lib/main.dart:32-97`) is a fixed `SizedBox` + `GlassSegmentedControl`; nothing scrolls. → **"Scroll lag" is not reproducible in this checkout: RULED OUT as an app-code cause here, because there is nothing to scroll.**

**Suspects from the pass, checked against this checkout:**

1. One `BackdropFilter` per glass surface per frame, no sharing — kit-internal (`liquid_glass_widgets` 1.25.0 source not available in this sandbox): **UNPROVEN HERE**. App code adds no `BackdropFilter` (grep: none in `lib/`).
2. Hidden `saveLayer` (`Opacity`/`ShaderMask`) around glass — grep over `lib/`: **none → RULED OUT for app code** in this checkout.
3. Missing `RepaintBoundary` around glass — none in app code, but the only per-frame repainting widget here is the background (see §5), so a boundary would not help scroll (there is no scroll): **RULED OUT as the scroll cause here**.
4. `cacheExtent`/lazy-list building off-screen items — no lists exist: **RULED OUT**.
5. Photos decoded mid-scroll / `milky_way` sampled at full resolution — **no image assets exist at all** in this checkout (no `assets:` in `pubspec.yaml`, no `Image.` in `lib/`): **RULED OUT here**.
6. Round-14 claims (lazy slivers, lazy `SearchSection`, `BackdropParkingScope`) — those files **do not exist in this checkout**: **NOT PRESENT / UNPROVEN HERE**.

**Frame trace (one frame, this checkout):** vsync → `_ctrl` tick (`lib/main.dart:47-50`, `..repeat()`) → `AnimatedBuilder` (`lib/main.dart:107`) rebuilds a full-screen `Stack` — base `LinearGradient` `Container` + 4 `Positioned` radial-gradient blobs (`lib/main.dart:115-160`) → full-screen repaint on the raster thread → the `GlassSegmentedControl` above re-samples that moving backdrop (kit-internal, **UNPROVEN HERE**).

**Numbers:** UI thread — one small `AnimatedBuilder` rebuild per frame (app code; measured by reading, not by profiling). Raster thread — full-screen gradient + 4 blurred blobs repainted every frame. No profile-mode recording exists for this checkout; nothing was measured on a device by this pass.

**Proposal (not applied):** in this checkout the only scroll-relevant lever is stopping the perpetual backdrop motion (§5); any future scrollable must be a lazy sliver list with sized/precached images.

**End of §1. Diagnose only — no code changed.**

---

## §2 — Glass colour / icons (Pass 2: "glass colour shifts, icons change")

**Symptom as filed:** glass colour shifts while using the app; Round 2 saw a "sudden purple" area and growing blur height on scroll — again measured on the `arena/dcf1b8f2` release APK, not this checkout.

**What exists in this checkout and what it proves:**

1. **The backdrop under the glass never stops moving — PROVEN from code.** `_ctrl = AnimationController(duration: 24s)..repeat()` (`lib/main.dart:47-50`) drives `AnimatedBuilder` (`lib/main.dart:107-160`), which repositions 4 radial-gradient blobs over a warm base gradient **every frame, forever, including idle**. Any adaptive tint in the kit samples that moving content, so the sampled colour differs every frame and the tint can never settle. This is exactly the pass's suspect #1/#2 mechanism ("tint never settles because the sampled content never stops moving"), and here it is proven at the app-code level: `lib/main.dart:47-50` + `:107-160`. This also violates the project rule in `3-دستورالعمل-اصلی.md` §8: *"The gradient moves only while the user is MOVING (dragging/scrolling), never on a still touch."*
2. **Icons changing — NOT APPLICABLE in this checkout.** The `GlassSegmentedControl` has text labels only (`SONGS / PROJECT / SETTINGS / UPDATES`, `lib/main.dart:73-76`); there are no icon widgets in `lib/` at all (grep: none). Any per-frame icon rebuild would be kit-internal: **UNPROVEN HERE** (kit source unavailable in sandbox).
3. **Photo re-decode changing what glass samples — RULED OUT here**: no image assets exist in this checkout.
4. **Shader warm-up / `precacheShaders` coverage — UNPROVEN HERE**: the workflow `.github/workflows/flutter-apk.yml` builds a plain debug APK with no shader warm-up step (verified: workflow contains only checkout → JDK → Flutter → decode-binaries → pub get → `flutter build apk --debug` → upload). Kit shader precache behaviour is kit-internal and unverifiable here.
5. **"Sudden purple then gone" (Round 2)**: in this checkout the only full-screen colour source is the orange/amber gradient + blobs (`lib/main.dart:120-126`, `:141-155`); there is no purple source and no photo. The reported purple belongs to the `milky_way` photo on the other branch: **NOT PRESENT HERE**.

**White-background idea (evaluate only, per the pass — NOT implemented):** a plain light backdrop would stabilise an adaptive tint, but it would **not** stop per-frame re-sampling while content moves under the glass, and it conflicts with the standing rule that glass needs rich, detailed, colourful content behind it (`BUILD_CHECKLIST.md` standing rules). Honest trade-off: stabiliser for tint, killer of the glass look. Recorded as an idea only.

**Numbers:** UI thread — one background rebuild/frame (app code). Raster thread — full-screen repaint + glass re-sample/frame (kit part unproven). No device numbers claimed by this pass.

**Proposal (not applied):** gate the background animation on user interaction (animate only while dragging/touching) so the sampled backdrop can settle at rest — details in §5.

**End of §2. Diagnose only — no code changed.**

---

## §3 — Tab switch (Pass 3: "Settings → Glass switch feels like loading")

**Symptom as filed:** first-show spike of a tab (Round 13 DEBUG: one 190–336 ms UI frame per switch; frame 2974: 263.6 ms raster with 17 intrinsic layout passes) — measured on the `arena/dcf1b8f2` app with 10 tab pages. **This checkout has no tabs and no navigator.**

**What exists in this checkout:** the only "switching" is the `GlassSegmentedControl` selection: `onSegmentSelected: (i) => setState(() => _selected = i)` (`lib/main.dart:79`). That rebuilds `_MiniGlassHomeState.build` (`lib/main.dart:60-97`) — a `GlassScaffold`, a `SafeArea`, and the segmented control. The background is a separate `AnimatedBuilder` driven by its own controller, so a segment tap does **not** rebuild the background per se (it keeps animating on its own ticker either way).

**Suspects from the pass, checked:**

1. First-show photo decode + 17 intrinsic layout passes — **NOT PRESENT HERE**: no photos/assets exist; the intrinsic-pass claim concerns the kit's `_RenderSegmentedBox` inside `liquid_glass_widgets`, source unavailable: **UNPROVEN HERE**, and no DevTools trace of this checkout exists.
2. All 10 tabs rebuilding on switch (`TwoRowTabScaffold._slotWidgets`, `NavigatorPopHandler`) — files **absent in this checkout**: NOT PRESENT. In this checkout a segment switch rebuilds exactly one small `build` method.
3. `Dormant` destroying vs keep-alive — file absent: NOT PRESENT HERE.
4. Route-transition work (parking, snapshot restore) — no routes: RULED OUT here.
5. `SectionSlot.pair` building both blocks eagerly — file absent: NOT PRESENT HERE.
6. Paint-exception burst after switch — not observable in this checkout (no tab switches; kit-internal anyway): UNPROVEN HERE.

**Switch trace (this checkout):** tap segment → `setState` (`lib/main.dart:79`) → one build of `lib/main.dart:60-97` → repaint of the control only; the full-screen background keeps its own per-frame repaint (see §5), so the *perceived* switch cost here is dominated by the ever-running background animation, not by the switch itself. UI thread: small (one build, ~tens of widgets). Raster thread: unchanged per switch, but perpetually busy from the background animation — app-code part proven, kit sampling part unproven.

**Numbers:** none measured on a device by this pass; UI/raster split above is from code reading only.

**Proposal (not applied):** none specific to switching in this checkout; when the liquidum 10-tab showcase is built (per `BUILD_CHECKLIST.md`), keep-alive cached slots + lazy first-show content apply — recorded as an idea for the rebuild (§6).

**End of §3. Diagnose only — no code changed.**

---

## §4 — Typing (Pass 4: "typing in email/text fields is laggy")

**Symptom as filed:** typing lags, 230 continuous rebuild frames in 6 s while typing in a Sheets-tab alert — measured on the `arena/dcf1b8f2` app. **This checkout contains no text input at all.**

**What exists in this checkout:** grep over `lib/` finds no `TextField`, `CupertinoTextField`, `TextEditingController`, or `onChanged` (verified 2026-12-07). The app has a single segmented control and an animated background; there is nothing to type into. → **Typing lag is NOT APPLICABLE to this checkout: RULED OUT here — no text field exists.**

**Suspects from the pass, checked:**

1. `viewInsets`/`MediaQuery` cascade rebuilding the shell per keystroke — no text field, no keyboard path: **NOT PRESENT HERE**. (For the record: the only `MediaQuery` reads are `MediaQuery.sizeOf` in `lib/main.dart:61` and `:111`, both cheap and not keyboard-dependent — `viewInsets` is never read in app code.)
2. Text field inside glass without inner `RepaintBoundary` — the referenced upstream `glass_alert.dart:747` is liquidum-kit code, absent here: **NOT PRESENT / UNPROVEN HERE**.
3. Keyboard `adjustResize` frames propagating into the shell — no resize behaviour in app code: **NOT PRESENT HERE**.
4. Semantics rebuilt per keystroke — no text input: **NOT PRESENT HERE**.
5. Per-keystroke `setState` on a whole section — the only `setState` in app code is the segment selection (`lib/main.dart:79`), which no keystroke can trigger: **RULED OUT here**.
6. `Clipboard.hasStrings` — correctly not chased (normal platform-channel log, per the pass).

**Keystroke trace:** not possible — no editable widget exists in this checkout.

**Numbers:** none; nothing measured. The Round-13 typing trace (raster 22.8 ms avg, 226/230 frames over budget) belongs to the other branch's app and is not reproducible here.

**Proposal (not applied):** when text fields are added in the liquidum rebuild, scope `viewInsets` to a leaf, keep controllers' listeners leaf-scoped, and put a `RepaintBoundary` inside any glass-hosted field — ideas only, recorded for §6.

**End of §4. Diagnose only — no code changed.**

---

## §5 — Idle heat / the loop that never sleeps (Pass 5)

**Symptom as filed:** phone hot and heavy even when idle; the user's requirement is ~1 frame at rest, 60 fps only while a finger touches. The 5114-sample idle CPU profile cited in the pass is from the `arena/dcf1b8f2` app (liquidum kit sampler). **This checkout has its own, app-code-provable, never-sleeping engine:**

1. **PROVEN — an infinite `AnimationController` with no sleep condition.** `lib/main.dart:47-50`:
   ```dart
   _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 24))..repeat();
   ```
   There is no `TickerMode`, no visibility/`didChangeAppLifecycleState` guard, no "stop when idle" logic. The ticker fires at display refresh rate **forever**, starting in `initState` and only ending in `dispose` (`lib/main.dart:53-56`).
2. **PROVEN — every tick repaints the full screen.** The `AnimatedBuilder` at `lib/main.dart:107-160` rebuilds a `Stack` of a full-screen `LinearGradient` `Container` plus 4 `Positioned` radial-gradient blobs, each with `Transform.translate` driven by sine/cosine of the controller value. So every vsync: one UI-side rebuild of ~6 widgets **and** a full-screen raster repaint, even with zero user input.
3. Consequence for the glass: the backdrop under `GlassSegmentedControl` moves every frame, so any kit-side backdrop sampling/repaint (the liquidum `FrameSampler` behaviour cited in the pass; here the equivalent inside `liquid_glass_widgets` 1.25.0) has moving content to re-sample **every frame** — kit part **UNPROVEN HERE** (source unavailable), app-side trigger **PROVEN**.
4. This directly violates the project rule (`3-دستورالعمل-اصلی.md` §8): *"active means moving, not touching"* — the gradient must move only while the user is dragging/scrolling, never on a still screen.

**Release-build measurement check (pass suspect #2), verified for this checkout:**

- `grep -rn "kReleaseMode|kDebugMode" lib/` → **none exist**; there is no `lib/debug/` directory, no measurement panel, no rebuild counter, no VM recorder, no `assets/devtools` in `pubspec.yaml`. **The release path of this checkout provably contains zero debug/measurement code** — there is none to strip. (Those files exist only on `arena/dcf1b8f2`: `lib/debug/{rebuild_counter,history_panel,vm_recorder,device_probe}.dart` — NOT PRESENT HERE.)
- The CI workflow builds a plain debug APK and performs no shader warm-up (`flutter-apk.yml`, verified).

**Shared-root hypothesis (pass suspect #3), for THIS checkout:** all per-frame symptoms present here (colour drift §2, perceived heaviness §1/§3) trace to the single engine in items 1–2: one infinite ticker repainting a full-screen animated backdrop. If that ticker sleeps at idle, this checkout draws ~no frames at rest. Label: **LIKELY (app-side trigger PROVEN; the phone-heat measurement itself is the user's, not this pass's — no device numbers claimed here).** On the `arena/dcf1b8f2` branch the same role is played by the kit sampler loop + whole-`_Environment` rebuilds — not verifiable from this checkout.

**Round-14 `_wake()` claim (pass suspect #4):** `tab_bar.dart:514` is liquidum-kit code, absent here — **UNPROVEN HERE**.

**Idle-frame trace (this checkout):** vsync → `_ctrl` ticks (`main.dart:50`) → `AnimatedBuilder` rebuild (`main.dart:107`) → full-screen gradient+blob repaint → (kit) glass re-samples the moved backdrop → next vsync re-arms. **The exact line that keeps it alive: `lib/main.dart:50` (`..repeat()`), re-armed by every vsync with no stop condition.**

**Numbers:** UI thread — one ~6-widget rebuild per frame (code reading). Raster thread — full-screen gradient + 4 radial blobs per frame (code reading). No profile recording or device measurement was made by this pass.

**Proposal (not applied):** drive the blobs only while the user is interacting (pointer/scroll activity gates the ticker, e.g. start on down, stop after a short idle timeout), or replace the perpetual animation with a static backdrop; both recorded as ideas for the rebuild (§6).

**End of §5. Diagnose only — no code changed.**

---

## §6 — Code bloat + rebuild proposals (Pass 6, ideas only)

### 6.1 Bloat measured from the repo (not memory)

**This branch (`arena/3bae0179…` @ latest) vs `main`:** code diff is **zero** — the only delta is this `DIAGNOSIS.md` (145 lines added by this run). Measured: `git diff main HEAD --stat`. Whole repo at base `fcdcd37`: `lib/main.dart` 197 lines (the entire app), `test/widget_test.dart` 15 lines (one smoke test), `BUILD_CHECKLIST.md` 116 lines / 12 KB, `README.md` 17, `pubspec.yaml` 91 — **436 lines total, one screen, one test.**

**The pass's "+18,084 / −568" figure belongs to the other branch:** measured read-only against origin, `arena/dcf1b8f2` (@`9808645`) vs `main` is **89 files changed, +18,222 / −568** (the pass's +18,084 was measured against a slightly older main). Of that, `lib/debug/` alone is 4 files / **75,374 bytes** (`rebuild_counter.dart` 46,709 B, `vm_recorder.dart` 12,986 B, `history_panel.dart` 11,326 B, `device_probe.dart` 4,353 B), plus 10 section files and ~35 test files. That bloat is **NOT PRESENT in this checkout**.

**Dead weight actually present in this checkout (measured):**

- `material_ui: ^1.1.0` (`pubspec.yaml:36`) — **never imported** anywhere in `lib/` or `test/` (grep-verified). Dead dependency.
- `cupertino_icons: ^1.0.8` — no icon widget is used in `lib/`; only the kit's own icons render. Unused font asset (default boilerplate).
- `BUILD_CHECKLIST.md` — not stale, but it describes a **plan** (liquidum rebuild, 0/11 parts done); nothing in it asserts current behaviour. Its standing rules are consistent with the current code.
- Test suite: one smoke test; **no test asserts old rebuild counts** in this checkout (`tab_switch_frame_test.dart`, `rebuild_count_test.dart` exist only on the other branch).
- No duplicated glass wiring: one screen, one scaffold. No unreachable branches found in `lib/main.dart` (read end to end).

### 6.2 Rebuild proposals — IDEAS ONLY, nothing implemented

Aligned with the findings of §§1–5 and with the existing `BUILD_CHECKLIST.md` plan:

- **Kit:** execute `BUILD_CHECKLIST.md` Part 0.2 — swap `liquid_glass_widgets` for `liquidum` and drop the dead `material_ui` dependency. Trade-off: a full reshowcase; the current single-screen app is only a look/feel reference.
- **Structure:** one shared glass scaffold (single backdrop + one tab bar wiring) with per-section content widgets — exactly the target `BUILD_CHECKLIST.md` already describes (10 sections). Avoid per-section copy-pasted glass wiring (the bloat pattern measured on `arena/dcf1b8f2`).
- **The §5 finding drives the background design:** the gradient/blob engine must be **motion-gated** — animate only while the user is dragging/touching, rest (~1 frame) otherwise. This is the single change that addresses §1, §2, §3 and §5 together in any rebuild.
- **State:** keep all interactive state leaf-scoped (`ValueNotifier` / leaf builders); the only state here is `_selected` and the animation controller — trivial now, but the rule must carry into the 10-tab rebuild (no whole-shell `setState` per keystroke/tab — the §3/§4 lesson).
- **Images (when photos are added):** `cacheWidth`/`cacheHeight` sized to the display slot + `precacheImage` at first frame; no decode on tab first-show or mid-scroll (§1/§3 lessons).
- **Glass rendering honest limit (from the passes):** real glass over scrolling content cannot be zero-render; render-once/snapshot applies only over static backdrops and goes stale once content scrolls under it. Keep live sampling where content actually moves.
- **Measurement separation:** all debug/profile code behind `!kReleaseMode` **and** stripped from the release APK path (the workflow already does `git checkout -- pubspec.yaml` + `rm -rf assets/devtools*` on the other branch's flow — keep that pattern); verify no debug file is reachable in release. In this checkout there is none — keep it that way.
- **Step order if approved:** (1) kit swap + analyze/test green → (2) motion-gated background → (3) shared scaffold + first 2 sections → (4) remaining sections → (5) settings + persistence → (6) release-path audit → each step verified by `flutter analyze` 0 errors + `flutter test` green, **final acceptance = the user's phone test on the POCO X6 Pro** (screenshots only; this agent cannot phone-test).
- **Honest new size:** this checkout is already minimal (436 lines); the honest target is not line-count reduction of *this* code but avoiding the `arena/dcf1b8f2` pattern (+18k lines, 75 KB of debug code) in the rebuild.

**End of §6. Diagnose only — no code changed. End of all 6 passes.**
