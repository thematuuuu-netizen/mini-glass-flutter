# Mini Glass — Build Checklist (چرک‌نویس)

**How to use this file (read this first):**
- This file is the single source of truth for what is done and what is next.
- Work **one part at a time, in order**. Finish a part, verify it, mark it `[x]`, then move to the next part.
- **Never skip a part. Never redo a checked part.**
- **If credits run out, the next session resumes from the first unchecked part.** Read this file first, find the first `[ ]`, and continue from there.
- Each part must be verified (see its "Verify" line) before it is checked off.
- The reference for every part is the **liquidum** kit (`mohamedalsamrai/liquidum`) and its README/showcase — build exactly as the repo instructs. The skill file `liquidum-glass` (in Muse's custom skills) holds the fine details; the repo's README is the authority.
- **Do NOT delete this file in the rebuild.** Keep it in the repo and update it in the same commits as the code.

**Target:** Android, arm64-v8a only (POCO X6 Pro). Portrait and landscape (portrait by default; was landscape-locked until fix F1). Flutter 3.50.1 / JDK 17 (CI workflow `.github/workflows/flutter-apk.yml`). `flutter analyze` must stay at 0 errors. Do NOT break the CI workflow. Do NOT move/delete the `.b64` binary files or `tools/decode-binaries.sh`. Do NOT put any new binary file under `android/app/src/main/res/`.

**Standing rules (from the mini-glass build — do not repeat these mistakes):**
- Do NOT force the selected segment's text to white. The kit adapts the label color; forcing white makes it invisible on a light pill.
- Do NOT put glass over a smooth, near-uniform gradient only. Glass needs rich, detailed, colourful content behind it to bend, or it reads as flat/white.
- `indicatorColor` (selection at rest) and `lensColor` (lens while moving) are separate. Configure both so the indicator is glassy at rest, not a solid white pill.

---

## Part 0 — Setup (foundation)

- [x] **0.1** Fresh project structure: new Flutter project in the repo, or a complete rewrite of `lib/`. Do NOT carry over the old `main.dart` or the old scaffolding. The old app is a reference only (look/feel: a segmented control over an animated gradient).
- [x] **0.2** Add liquidum from pub.dev (`flutter pub add liquidum`). Flutter 3.47+ required — CI uses 3.50.1, which satisfies it. Remove the old kit (`liquid_glass_widgets`) from `pubspec.yaml`.
- [x] **0.3** Landscape lock (`SystemChrome.setPreferredOrientations`, landscape only).
- [x] **0.4** Verify: `flutter pub get` clean, `flutter analyze` 0 errors, CI workflow builds the APK.
  - CI run 47146278961 green.
- [x] **0.5** Keep the binary-asset handling untouched (`.b64` files + `tools/decode-binaries.sh`). No new binaries under `android/app/src/main/res/`.

## Part 1 — Gradient engine (Grabient-style, reusable)

- [x] **1.1** Dedicated reusable gradient module (not a one-off background): layered radial-gradient blobs + a base linear gradient, slow smooth drift/morphing (sine/cosine paths, ~20–30 s periods), soft edges.
- [x] **1.2** Rich, vivid palettes: warm orange/amber AND at least two other Grabient-style palettes (e.g. purple/blue, teal/green). Switchable in Settings (Part 10).
- [x] **1.3** Smooth, 60 fps, no jank. One `AnimationController` driving the blobs; avoid rebuilding the whole tree every frame where possible.
  - One `AnimationController` in `GradientClock`; painters repaint from it, no tree rebuild. Real fps: see 1.5 / 11.3.
- [x] **1.4** Clean, reusable API (palette + speed + blobs) — clean enough to be its own small library/repo later.
- [ ] **1.5** Verify: gradient is vivid and colourful everywhere behind the glass (the glass has colourful content to refract). Screenshot on the phone.
  - Open: needs the APK on the POCO X6 Pro (screenshot / recording). The code side is done and CI-green.

## Part 2 — Glass material (Glass + GlassGroup)

- [x] **2.1** `Glass` — regular, clear, tinted, dark; capsule and Apple's continuous corners; 30–400pt sizes. Refracts, frosts, lights its rim.
- [x] **2.2** `GlassGroup` — glass that melts together where it comes close (spacing, UIKit's neck). Glass that appears grows out of its neighbors.
- [x] **2.3** Rules: paint glass AFTER the content it floats over (later in a `Stack`); never wrap glass in `Opacity`, `ShaderMask` or another save layer; Impeller required for refraction.
- [ ] **2.4** Verify: glass refracts the detailed content behind it (photo/text), not just the gradient. Screenshot on the phone.
  - Open: needs the APK on the POCO X6 Pro (screenshot / recording). The code side is done and CI-green.

## Part 3 — Buttons (GlassButton)

- [x] **3.1** `GlassButton` — label, icon, or both; UIKit's four sizes; prominent and clear variants; with a menu (see Part 7).
- [x] **3.2** Vibrant labels (take the colors of the glass under them) — do not force a label color.
- [ ] **3.3** Verify: all four sizes render, prominent and clear both read as glass, press swells the glass and makes it glow. Screenshot on the phone.
  - Open: needs the APK on the POCO X6 Pro (screenshot / recording). The code side is done and CI-green.

## Part 4 — Controls (GlassSwitch, GlassSlider, GlassSegmentedControl)

- [x] **4.1** `GlassSwitch` — thumb lifts into a liquid lens.
- [x] **4.2** `GlassSlider` — thumb lifts into a liquid lens.
- [x] **4.3** `GlassSegmentedControl` — SONGS / PROJECT / SETTINGS / UPDATES, recreated fresh with liquidum (not copied from the old app).
- [x] **4.4** **CRITICAL — indicator at rest:** configure `indicatorColor` so the selection at rest is glassy (translucent, label + content visible through it), NOT a solid white pill. Configure `lensColor` for the lens while it moves. Do NOT "fix" it by recolouring the pill solid.
  - **API note:** liquidum's `GlassSegmentedControl` has a single `tint` (UIKit's `selectedSegmentTintColor`); it has no `indicatorColor`/`lensColor` (those exist on the tab bar, and are exposed separately in Settings). The resting pill uses the translucent `Color(0x78C1C1CC)` (`AppSettings.glassSelection`), so it is glassy at rest; the kit draws the moving lens clear. The kit's white pill stays selectable in Settings → Controls. Unit test checks the default is translucent.
- [x] **4.5** **CRITICAL — label at rest:** do NOT force the selected label to white. Leave the label color to the kit so it stays readable over the glass at rest.
  - No label colour is set anywhere; the kit picks it.
- [ ] **4.6** Verify on the phone: indicator is glassy at rest AND the label is visible; while dragging, the lens lifts, magnifies and follows the finger. Screenshot + screen recording.
  - Open: needs the APK on the POCO X6 Pro (screenshot / recording). The code side is done and CI-green.

## Part 5 — Tab bar (GlassTabScaffold / GlassTabBar)

- [x] **5.1** `GlassTabScaffold` with `GlassTab`s — the floating tab bar with its pages, its lens and a search tab. Each tab keeps its page and has its own navigator; tapping the selected tab again returns to its first page.
- [x] **5.2** `GlassTab.search` — a search tab in its own circle; with `controller` (+ `placeholder`, `onChanged`, `onSubmitted`) it opens into a search field.
- [x] **5.3** `accessory` (a glass capsule above the bar) and `minimizeOnScroll` (collapse as a page scrolls down).
- [x] **5.4** Colors/badges: `selectedColor`, `unselectedColor`, `badgeColor`; `glassColor`, `indicatorColor`, `lensColor`; `glass`/`indicator`/`lens` as `GlassDecoration` (color or gradient, fill, shadows, inner shadows). `GlassFill.tint` (default, colors as iOS does) vs `GlassFill.paint` (lays color over blur exactly as given).
- [x] **5.5** `barPadding` (UIKit: 4pt) and `barMargin` (UIKit: 21pt). `brightness` / `adaptive` (force light/dark; whether it adapts to the content). `backgroundColor` (painted behind the pages). `labelStyle` (merged into the labels' style).
- [x] **5.6** Accessibility: Reduce Motion (selection slides without lifting into a lens), Reduce Transparency (pass `reduceTransparency`), Increase Contrast, screen-reader labels, RTL mirroring.
  - Settings toggles Reduce Motion, Reduce Transparency (passed as `reduceTransparency`), Increase Contrast, Bold Text and RTL.
- [ ] **5.7** Verify on the phone: bar floats over pages, lens lifts and slides across tabs, search tab opens into a field, bar minimizes on scroll. Screenshot + screen recording.
  - Open: needs the APK on the POCO X6 Pro (screenshot / recording). The code side is done and CI-green.

## Part 6 — Navigation bars and toolbars (GlassPage / GlassBarItem)

- [x] **6.1** `GlassPage` — navigation bar of glass at the top, toolbar (or search field) at the bottom. Large title (`largeTitle: true`). Content scrolls under them, softened by UIKit's scroll-edge effect.
- [x] **6.2** `GlassBarItem` — icons side by side share one capsule; a label or a prominent item gets its own; `GlassBarItem.space()` for spacing.
- [x] **6.3** Push/pop between two `GlassPage`s morphs the bars as UIKit does. Holding the back button lists the pages under it.
- [ ] **6.4** Verify on the phone: bars render, large title works, scroll-edge effect visible, push/pop morphs the bars. Screenshot on the phone.
  - Open: needs the APK on the POCO X6 Pro (screenshot / recording). The code side is done and CI-green.

## Part 7 — Menus (GlassMenuItem, GlassContextMenu, GlassEditMenu)

- [x] **7.1** Pull-down menus: a `GlassButton` or `GlassBarItem` with a `menu` grows a platter of glass out of it, with UIKit's liquid morph. Rows: icons, checkmarks, dividers, destructive items, submenus. A finger can slide from the button onto a row and lift to choose it.
- [x] **7.2** `GlassContextMenu` — long press lifts its child over the dimmed screen and opens its menu beside it.
- [x] **7.3** `GlassEditMenu` — the edit menu over a text selection (row of actions on a capsule of glass by the selection; actions that don't fit give way to a chevron that opens the full menu). Use as `CupertinoTextField(contextMenuBuilder: GlassEditMenu.builder)`.
- [ ] **7.4** Verify on the phone: menu morphs out of its button, context menu lifts a photo, edit menu appears over a text selection. Screenshot + screen recording.
  - Open: needs the APK on the POCO X6 Pro (screenshot / recording). The code side is done and CI-green.

## Part 8 — Date picker (GlassDatePicker)

- [x] **8.1** `GlassDatePicker` — shows the date, the time or both on gray capsules. A tap opens UIKit's calendar (with month and year wheels) or its time wheels on a platter of glass.
- [x] **8.2** Modes: date, time, `GlassDatePickerMode.dateAndTime`.
- [ ] **8.3** Verify on the phone: compact capsules render, tap opens the calendar/time wheels on glass. Screenshot on the phone.
  - Open: needs the APK on the POCO X6 Pro (screenshot / recording). The code side is done and CI-green.

## Part 9 — Sheets, alerts, popovers

- [x] **9.1** `showGlassSheet` — rises over the dimmed screen to its smallest detent (`medium`, `large`, or `GlassSheetDetent.height(...)`). Below the large detent it is a panel of glass held off the screen's edges. Drag between detents, drag down or tap outside to dismiss. Glass at its medium detent, opaque at its large one.
- [x] **9.2** `showGlassAlert` — grows in over the dimmed screen, optional text fields (`GlassAlertTextField`). Actions sit side by side when there are two, stacked otherwise. The future completes with the action chosen.
- [x] **9.3** `showGlassActionSheet` — without a `source`, shown like an alert (as on iOS 26.5). With a `source`, becomes a popover by it; a tap outside cancels it.
- [x] **9.4** `showGlassPopover` — picks the side UIKit picks, sizes itself to its content, grows out of its arrow. Pass the context of the widget it points at as the source.
- [ ] **9.5** Verify on the phone: sheet rises and drags between detents, alert grows in, action sheet/popover appear by their source. Screenshot + screen recording.
  - Open: needs the APK on the POCO X6 Pro (screenshot / recording). The code side is done and CI-green.

## Part 10 — In-app Settings screen

- [x] **10.1** Dedicated Settings screen/section inside the app (reachable from the tab bar) that adjusts the glass live and shows the result immediately on the showcase screens.
- [ ] **10.2** Expose, at minimum: glass thickness, blur, light intensity, chromatic aberration, IOR (index of refraction), light angle.
  - **KIT GAP — not done as written.** liquidum 1.0.3 has no API for thickness, blur, light intensity, chromatic aberration, IOR or light angle; its optics are measured from UIKit and fixed (README, `lib/liquidum.dart`). Inventing them is forbidden, so there are no such sliders. Closest kit-provided substitute, in Settings → Optics: the kit's own `GlassTabBarDebug` / `GlassTabBarOptics` switches (`package:liquidum/liquidum_debug.dart`, used by its `example/lib/comparison.dart`). They turn each stage of the tab bar's glass on or off (material/frost, lens warp, lens refraction, chromatic dispersion, lit rims, shadows, press). They are on/off switches, not amounts. That library is outside semver. The owner must decide whether this is accepted.
- [x] **10.3** Style switch (light/dark and any other styles the kit ships) and background/gradient selection (Part 1 palettes).
  - Kit styles: `GlassStyle.regular` / `clear`, light / dark / adaptive (glass, tab bar, whole app). Palettes: Ember, Aurora, Lagoon, Blossom.
- [x] **10.4** Every control updates the showcase in real time. Persist the choices (`shared_preferences` or equivalent) so they survive a restart.
  - `lib/settings/settings_store.dart` saves `AppSettings.toMap()` as JSON on every change; `test/settings_test.dart` checks the round-trip.
- [ ] **10.5** Verify on the phone: changing a setting updates the glass live; choices persist after restart. Screenshot on the phone.
  - Open: needs the APK on the POCO X6 Pro (screenshot / recording). The code side is done and CI-green.

## Part 11 — Verification and handover

- [x] **11.1** `flutter analyze` 0 errors. `flutter test` (if tests exist) green.
  - Last CI: `No issues found!`, tests pass.
- [x] **11.2** CI workflow (`.github/workflows/flutter-apk.yml`) builds the APK (debug) cleanly.
  - Last CI builds the arm64-v8a debug APK (artifact `mini-glass-debug-apk`).
- [ ] **11.3** Phone test on POCO X6 Pro: every widget renders, indicator glassy at rest with label visible, 60 fps, no jank, no stutter.
  - Open: needs the APK on the POCO X6 Pro (screenshot / recording). The code side is done and CI-green.
- [ ] **11.4** Report: which widgets are included, the exact liquidum version used, confirmation that `flutter analyze` is clean and CI builds the APK, and — for the segmented control specifically — that the indicator is glassy at rest (not a white pill), verified by a screenshot or screen recording from the built APK.
  - Open: the report is drafted (widgets, liquidum **1.0.3**, analyze clean, CI APK). The screenshot of the glassy resting segment from the built APK is still missing.
- [ ] **11.5** Update this file: every part above is `[x]`. If any part is still `[ ]`, the work is NOT done — say so plainly and name the unchecked part.

---

## Fix pass (after the phone test of the debug APK)

Fix only these; same rules (kit only, no restyling, no cuts).

- [x] **F1.1** Orientation: portrait AND landscape, follows the device. Settings → Orientation defaults to **Portrait**, and *Rotate with the device* is on by default. The landscape lock is removed (`lib/settings/orientation.dart`).
- [x] **F1.2** Portrait layout: `Columns` stacks below 640pt, and `Stage` grows to fit stacked content. The fixed-width Controls rows adapt; the compare labels, the long Tab Bar pill and the Settings preview slider may wrap or shrink; the glass groups wrap onto two lines. Every change applies only below 640pt, so landscape is unchanged.
- [x] **F1.3** Verify: `test/layout_test.dart` lays out every section and the search tab, scrolled to the end, at the POCO's portrait and landscape sizes, with no overflow. Text is measured in Roboto (from the Flutter SDK, as Android draws the app's text), not the test font, which is twice as wide; CI lists each overflow in a `layout` notice. Then analyze clean and CI green.
- [x] **F2** Info (i) alert dismiss matches the kit's showcase.
  - [x] **F2.1** Cause. The (i) already calls the kit's `showGlassAlert` exactly as the kit's showcase does (Glass tab, same arguments, kit defaults). The kit's alert *is* a fade on dismiss: "fades away once an action is chosen", at its size, on a critically damped spring (response 2π/22.9 s), its dim easing out (cubic) over 0.275s, in a 300ms route. `showGlassAlert` takes no source, so it has no popover motion (that is only for action sheets and popovers from a source). The kit has no reduced-motion branch for it, so the app's MediaQuery settings do not change it. What made it look cheap on the phone was the frame rate: the fade lasts about 0.2s, and under debug mode plus the constant sampling (F4) it showed as a few jumps. Not re-animated: the repo's own animation is already the one used.
  - [x] **F2.2** Verify: `test/alert_test.dart` dismisses the (i) alert in the whole app and compares the title's opacity, frame by frame, with the kit's spring (CI `alert` notice): identical (largest difference 0.0000).
- [x] **F3** Scrolling: glass stays with its content, with no sliding over text and no sinking into photos.
  - [x] **F3.1** Cause. The kit's glass shader is given the glass's place on screen (pixels) when the glass is painted (`glass_render.dart`: `toRoot`, `uShapes`). A `ListView` puts each item behind a repaint boundary and, while scrolling, only moves the items' layers, so the glass kept drawing itself where it was last painted while its content moved on: over text, apart from its content, off the photos. Measured (`test/scroll_test.dart`, CI `scroll` notice), 30 scroll frames: **0 of 583** glass on screen painted at their new place on the Glass page, **0 of 547** on the Search page.
  - [x] **F3.2** Fix: the lists with glass (every section's `SectionPage`, the Search page, the Bars place page) use `ScrollRepaintBoundary` per item (`lib/widgets/scroll_repaint.dart`): a repaint boundary that repaints its item as the list scrolls; at rest each item still repaints alone. Verified: after, **583 of 583** and **547 of 547**; the scroll test now asserts it.
  - Note: interactive glass (the Search chips, the Interactive demo) still does the kit's press under a finger that starts a scroll: it swells, stretches up to 10% and moves at most 3pt toward the drag, as the kit's own showcase glass does. That is the kit's behavior, unchanged.
- [x] **F4** Performance: diagnose and optimize to the showcase's smoothness without cutting anything. Measured by `test/perf_test.dart` (CI `perf` notice), at rest after visiting every tab.
  - [x] **F4.1** Diagnosis. The showcase draws no frames at rest; our gradients move, so frames are drawn all the time (60/s), and the kit's glass and `GlassBrightness` read the backdrop after drawn frames (every 50ms / 250ms each). Before: **1800 backdrop samples/s**; **81 glass reading a backdrop, 70 of them on hidden tabs** (the scaffold keeps visited tabs mounted, offstage, and the kit's sampler does not look at that); **0 of 11** visible Glass-page glass reading their own page (the kit picks the most recently mounted backdrop under the glass, hidden or not). No widget rebuilds per frame (the gradient only repaints, behind a `RepaintBoundary`).
  - [x] **F4.2** Hidden tabs dormant (`lib/widgets/dormant.dart`, around every tab page in `lib/shell.dart`): while a tab is hidden its page maps to one point off screen, so its glass reads nothing and the shown page reads its own backdrop. State, scroll and look are unchanged. Verified: after, **11 glass reading (0 on hidden tabs)**, **11 of 11** reading their own page.
  - [x] **F4.3** Gradient: shaders made once per palette (unit size, moved by the canvas each frame), not per frame. Same gradients.
  - [x] **F4.4** Release APK (`mini-glass-release-apk`) built by CI after the debug one, to judge speed on the phone as the kit's README asks (debug builds are much slower).
- Fix pass verified in CI run 47204129345 (analyze: no issues; all tests green; debug and release APKs built).
- [ ] **F5** On the phone, with the **release** APK (`mini-glass-release-apk`): rotate portrait → landscape → portrait; scroll the Glass section and the Search page (glass stays on its content); tap (i), then OK; compare the smoothness with the kit's showcase. Debug APK speed is not representative (the kit's README: debug builds are much slower).

## Kit gaps and notes (liquidum 1.0.3)

- **No optics parameters** (thickness, blur, light intensity, chromatic aberration, IOR, light angle): see 10.2.
- **Segmented control has one `tint`**, no `indicatorColor`/`lensColor`: see 4.4.
- **No tilt/gyro light** in the kit; not built.
- Missing CupertinoIcons in Flutter 3.50 (`dock_rectangle`, `menu`, `paintpalette_fill`); others used instead.
- Sections, one tab each (`lib/shell.dart`, `Tabs`): Glass 0, Buttons 1, Controls 2, Tab Bar 3, Bars 4, Menus 5, Date 6, Sheets 7, Settings 8, plus a search tab that lists every kit widget.

---

**Progress:** 1 / 12 parts done (Parts 0–11; the original "/ 11" miscounted). Only Part 0 has every box `[x]`. Every other part has its code done and CI-green. They wait only for the on-phone "Verify" items, and Part 10 also waits on the 10.2 kit gap.
**Last updated:** 2026-12-03 — fix pass F1–F4 done and CI-verified (run 47204129345); F5 waits on the phone.
