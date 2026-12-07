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
