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
