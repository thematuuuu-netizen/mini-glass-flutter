# Mini Glass — Build Checklist (چرک‌نویس)

**How to use this file (read this first):**
- This file is the single source of truth for what is done and what is next.
- Work **one part at a time, in order**. Finish a part, verify it, mark it `[x]`, then move to the next part.
- **Never skip a part. Never redo a checked part.**
- **If credits run out, the next session resumes from the first unchecked part.** Read this file first, find the first `[ ]`, and continue from there.
- Each part must be verified (see its "Verify" line) before it is checked off.
- The reference for every part is the **liquidum** kit (`mohamedalsamrai/liquidum`) and its README/showcase — build exactly as the repo instructs. The skill file `liquidum-glass` (in Muse's custom skills) holds the fine details; the repo's README is the authority.
- **Do NOT delete this file in the rebuild.** Keep it in the repo and update it in the same commits as the code.

**Target:** Android, arm64-v8a only (POCO X6 Pro). Landscape-locked. Flutter 3.50.1 / JDK 17 (CI workflow `.github/workflows/flutter-apk.yml`). `flutter analyze` must stay at 0 errors. Do NOT break the CI workflow. Do NOT move/delete the `.b64` binary files or `tools/decode-binaries.sh`. Do NOT put any new binary file under `android/app/src/main/res/`.

**Standing rules (from the mini-glass build — do not repeat these mistakes):**
- Do NOT force the selected segment's text to white. The kit adapts the label color; forcing white makes it invisible on a light pill.
- Do NOT put glass over a smooth, near-uniform gradient only. Glass needs rich, detailed, colourful content behind it to bend, or it reads as flat/white.
- `indicatorColor` (selection at rest) and `lensColor` (lens while moving) are separate. Configure both so the indicator is glassy at rest, not a solid white pill.

---

## Part 0 — Setup (foundation)

- [ ] **0.1** Fresh project structure: new Flutter project in the repo, or a complete rewrite of `lib/`. Do NOT carry over the old `main.dart` or the old scaffolding. The old app is a reference only (look/feel: a segmented control over an animated gradient).
- [ ] **0.2** Add liquidum from pub.dev (`flutter pub add liquidum`). Flutter 3.47+ required — CI uses 3.50.1, which satisfies it. Remove the old kit (`liquid_glass_widgets`) from `pubspec.yaml`.
- [ ] **0.3** Landscape lock (`SystemChrome.setPreferredOrientations`, landscape only).
- [ ] **0.4** Verify: `flutter pub get` clean, `flutter analyze` 0 errors, CI workflow builds the APK.
- [ ] **0.5** Keep the binary-asset handling untouched (`.b64` files + `tools/decode-binaries.sh`). No new binaries under `android/app/src/main/res/`.

## Part 1 — Gradient engine (Grabient-style, reusable)

- [ ] **1.1** Dedicated reusable gradient module (not a one-off background): layered radial-gradient blobs + a base linear gradient, slow smooth drift/morphing (sine/cosine paths, ~20–30 s periods), soft edges.
- [ ] **1.2** Rich, vivid palettes: warm orange/amber AND at least two other Grabient-style palettes (e.g. purple/blue, teal/green). Switchable in Settings (Part 10).
- [ ] **1.3** Smooth, 60 fps, no jank. One `AnimationController` driving the blobs; avoid rebuilding the whole tree every frame where possible.
- [ ] **1.4** Clean, reusable API (palette + speed + blobs) — clean enough to be its own small library/repo later.
- [ ] **1.5** Verify: gradient is vivid and colourful everywhere behind the glass (the glass has colourful content to refract). Screenshot on the phone.

## Part 2 — Glass material (Glass + GlassGroup)

- [ ] **2.1** `Glass` — regular, clear, tinted, dark; capsule and Apple's continuous corners; 30–400pt sizes. Refracts, frosts, lights its rim.
- [ ] **2.2** `GlassGroup` — glass that melts together where it comes close (spacing, UIKit's neck). Glass that appears grows out of its neighbors.
- [ ] **2.3** Rules: paint glass AFTER the content it floats over (later in a `Stack`); never wrap glass in `Opacity`, `ShaderMask` or another save layer; Impeller required for refraction.
- [ ] **2.4** Verify: glass refracts the detailed content behind it (photo/text), not just the gradient. Screenshot on the phone.

## Part 3 — Buttons (GlassButton)

- [ ] **3.1** `GlassButton` — label, icon, or both; UIKit's four sizes; prominent and clear variants; with a menu (see Part 7).
- [ ] **3.2** Vibrant labels (take the colors of the glass under them) — do not force a label color.
- [ ] **3.3** Verify: all four sizes render, prominent and clear both read as glass, press swells the glass and makes it glow. Screenshot on the phone.

## Part 4 — Controls (GlassSwitch, GlassSlider, GlassSegmentedControl)

- [ ] **4.1** `GlassSwitch` — thumb lifts into a liquid lens.
- [ ] **4.2** `GlassSlider` — thumb lifts into a liquid lens.
- [ ] **4.3** `GlassSegmentedControl` — SONGS / PROJECT / SETTINGS / UPDATES, recreated fresh with liquidum (not copied from the old app).
- [ ] **4.4** **CRITICAL — indicator at rest:** configure `indicatorColor` so the selection at rest is glassy (translucent, label + content visible through it), NOT a solid white pill. Configure `lensColor` for the lens while it moves. Do NOT "fix" it by recolouring the pill solid.
- [ ] **4.5** **CRITICAL — label at rest:** do NOT force the selected label to white. Leave the label color to the kit so it stays readable over the glass at rest.
- [ ] **4.6** Verify on the phone: indicator is glassy at rest AND the label is visible; while dragging, the lens lifts, magnifies and follows the finger. Screenshot + screen recording.

## Part 5 — Tab bar (GlassTabScaffold / GlassTabBar)

- [ ] **5.1** `GlassTabScaffold` with `GlassTab`s — the floating tab bar with its pages, its lens and a search tab. Each tab keeps its page and has its own navigator; tapping the selected tab again returns to its first page.
- [ ] **5.2** `GlassTab.search` — a search tab in its own circle; with `controller` (+ `placeholder`, `onChanged`, `onSubmitted`) it opens into a search field.
- [ ] **5.3** `accessory` (a glass capsule above the bar) and `minimizeOnScroll` (collapse as a page scrolls down).
- [ ] **5.4** Colors/badges: `selectedColor`, `unselectedColor`, `badgeColor`; `glassColor`, `indicatorColor`, `lensColor`; `glass`/`indicator`/`lens` as `GlassDecoration` (color or gradient, fill, shadows, inner shadows). `GlassFill.tint` (default, colors as iOS does) vs `GlassFill.paint` (lays color over blur exactly as given).
- [ ] **5.5** `barPadding` (UIKit: 4pt) and `barMargin` (UIKit: 21pt). `brightness` / `adaptive` (force light/dark; whether it adapts to the content). `backgroundColor` (painted behind the pages). `labelStyle` (merged into the labels' style).
- [ ] **5.6** Accessibility: Reduce Motion (selection slides without lifting into a lens), Reduce Transparency (pass `reduceTransparency`), Increase Contrast, screen-reader labels, RTL mirroring.
- [ ] **5.7** Verify on the phone: bar floats over pages, lens lifts and slides across tabs, search tab opens into a field, bar minimizes on scroll. Screenshot + screen recording.

## Part 6 — Navigation bars and toolbars (GlassPage / GlassBarItem)

- [ ] **6.1** `GlassPage` — navigation bar of glass at the top, toolbar (or search field) at the bottom. Large title (`largeTitle: true`). Content scrolls under them, softened by UIKit's scroll-edge effect.
- [ ] **6.2** `GlassBarItem` — icons side by side share one capsule; a label or a prominent item gets its own; `GlassBarItem.space()` for spacing.
- [ ] **6.3** Push/pop between two `GlassPage`s morphs the bars as UIKit does. Holding the back button lists the pages under it.
- [ ] **6.4** Verify on the phone: bars render, large title works, scroll-edge effect visible, push/pop morphs the bars. Screenshot on the phone.

## Part 7 — Menus (GlassMenuItem, GlassContextMenu, GlassEditMenu)

- [ ] **7.1** Pull-down menus: a `GlassButton` or `GlassBarItem` with a `menu` grows a platter of glass out of it, with UIKit's liquid morph. Rows: icons, checkmarks, dividers, destructive items, submenus. A finger can slide from the button onto a row and lift to choose it.
- [ ] **7.2** `GlassContextMenu` — long press lifts its child over the dimmed screen and opens its menu beside it.
- [ ] **7.3** `GlassEditMenu` — the edit menu over a text selection (row of actions on a capsule of glass by the selection; actions that don't fit give way to a chevron that opens the full menu). Use as `CupertinoTextField(contextMenuBuilder: GlassEditMenu.builder)`.
- [ ] **7.4** Verify on the phone: menu morphs out of its button, context menu lifts a photo, edit menu appears over a text selection. Screenshot + screen recording.

## Part 8 — Date picker (GlassDatePicker)

- [ ] **8.1** `GlassDatePicker` — shows the date, the time or both on gray capsules. A tap opens UIKit's calendar (with month and year wheels) or its time wheels on a platter of glass.
- [ ] **8.2** Modes: date, time, `GlassDatePickerMode.dateAndTime`.
- [ ] **8.3** Verify on the phone: compact capsules render, tap opens the calendar/time wheels on glass. Screenshot on the phone.

## Part 9 — Sheets, alerts, popovers

- [ ] **9.1** `showGlassSheet` — rises over the dimmed screen to its smallest detent (`medium`, `large`, or `GlassSheetDetent.height(...)`). Below the large detent it is a panel of glass held off the screen's edges. Drag between detents, drag down or tap outside to dismiss. Glass at its medium detent, opaque at its large one.
- [ ] **9.2** `showGlassAlert` — grows in over the dimmed screen, optional text fields (`GlassAlertTextField`). Actions sit side by side when there are two, stacked otherwise. The future completes with the action chosen.
- [ ] **9.3** `showGlassActionSheet` — without a `source`, shown like an alert (as on iOS 26.5). With a `source`, becomes a popover by it; a tap outside cancels it.
- [ ] **9.4** `showGlassPopover` — picks the side UIKit picks, sizes itself to its content, grows out of its arrow. Pass the context of the widget it points at as the source.
- [ ] **9.5** Verify on the phone: sheet rises and drags between detents, alert grows in, action sheet/popover appear by their source. Screenshot + screen recording.

## Part 10 — In-app Settings screen

- [ ] **10.1** Dedicated Settings screen/section inside the app (reachable from the tab bar) that adjusts the glass live and shows the result immediately on the showcase screens.
- [ ] **10.2** Expose, at minimum: glass thickness, blur, light intensity, chromatic aberration, IOR (index of refraction), light angle.
- [ ] **10.3** Style switch (light/dark and any other styles the kit ships) and background/gradient selection (Part 1 palettes).
- [ ] **10.4** Every control updates the showcase in real time. Persist the choices (`shared_preferences` or equivalent) so they survive a restart.
- [ ] **10.5** Verify on the phone: changing a setting updates the glass live; choices persist after restart. Screenshot on the phone.

## Part 11 — Verification and handover

- [ ] **11.1** `flutter analyze` 0 errors. `flutter test` (if tests exist) green.
- [ ] **11.2** CI workflow (`.github/workflows/flutter-apk.yml`) builds the APK (debug) cleanly.
- [ ] **11.3** Phone test on POCO X6 Pro: every widget renders, indicator glassy at rest with label visible, 60 fps, no jank, no stutter.
- [ ] **11.4** Report: which widgets are included, the exact liquidum version used, confirmation that `flutter analyze` is clean and CI builds the APK, and — for the segmented control specifically — that the indicator is glassy at rest (not a white pill), verified by a screenshot or screen recording from the built APK.
- [ ] **11.5** Update this file: every part above is `[x]`. If any part is still `[ ]`, the work is NOT done — say so plainly and name the unchecked part.

---

**Progress:** 0 / 11 parts done. (Count a part done only when ALL of its boxes are `[x]`.)
**Last updated:** 2026-12-03 — created from the liquidum repo (README + AGENTS.md) and the mini-glass lessons.
