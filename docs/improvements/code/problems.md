# Part 2: problems found in `lib/` and `test/`

This list was written before any fix (skill 05, step 1). I re-read every file against the skill 04 checklist and the skill 13 smells. The numbers come from CI's measurement tests (run 47356136267, commit P2-0): `perf_test` and `pages_test`, run at the POCO X6 Pro's 2.75 ratio, in debug mode, with no phone. Each fix lands as its own commit (see `BUILD_CHECKLIST.md`, Part 2).

## Measured (skill 03: where the cost is)

| # | Problem | Evidence | Thread | Smell / technique (skill 13) | Fix |
|---|---|---|---|---|---|
| M1 | Five photos are bundled and decoded at start-up but never shown: `cinque_terre`, `jellyfish`, `matterhorn`, `skye`, `sunset`. Two of them are 1000×2170. | The image cache holds 13 images, 63.0 MB, after every tab is visited. Only 8 photos appear anywhere in `lib/`. | UI isolate (decoding), memory, and the GPU texture upload | Dead code; technique: Remove Dead Code | **P2-1** |
| M2 | Three photos shown only as 44pt row thumbnails (`aurora`, `milky_way`, `fjords` in Bars) are decoded at full size. `milky_way` is 1000×2170, or 8.3 MB, for a 121 px square. | The photo sizes in the JPEG headers, and the thumbnail size `t.target` | Memory, and the raster thread (a large texture is sampled down every frame it is drawn) | Skill 02, "sized image decode": `ResizeImage` | **P2-2** |
| M3 | While dragging, the Glass page takes 312 backdrop samples a second (Buttons 155, Controls 161). Each one asks the kit for the backdrop's mean brightness. The kit shares one 0.25× snapshot per drawn frame, but every snapshot paints the whole backdrop again and reads it back to the CPU. | `pages_test` (samples/s while dragging); kit `glass_backdrop.dart` `_snapshot` / `_take` | Raster, plus a GPU-to-CPU readback | None (kit internal) | **Kept, not fixable here.** It is the kit's adaptive light/dark glass. Only glass whose appearance is set (`GlassBrightness`), or clear glass, skips it, and both change the look (RULE 3). Reported. |
| M4 | At rest, and under a resting finger: 0 frames a second. Dragging: 60 frames a second, then frames for 317 ms after the finger stops. | `perf_test` | None | None | **Kept: correct.** The idle-frame gate, `Activity` linger and `Dormant` culling work as designed. |
| M5 | Per drag frame, 8 to 9 widgets rebuild on every page (Search 0.9). | `pages_test` (`debugOnRebuildDirtyWidget`) | UI | None | **Kept.** This is the gradient's clock scope and the kit's own bars. The rebuild scope is already small; nothing to gain that can be measured. |
| M6 | List items repainted per drag frame: 0 to 4, all holding glass, which must repaint where it scrolls to (`ScrollRepaintBoundary`). Plain items: 0 to 2. | `pages_test` | Raster | None | **Kept: correct.** The ScrollRepaintBoundary rules stay. |

## Code (skill 04 checklist, skill 13 smells, skill 06 imperatives)

| # | File | Problem | Smell / technique | Fix |
|---|---|---|---|---|
| C1 | `sections/settings_section.dart`, `sections/tab_bar_section.dart` | `_Toggle` (a `GroupRow` with a `GlassSwitch`) is the same class, copied into two files. | Duplicate Code; technique: Extract Class into `widgets/section_page.dart` | **P2-3** |
| C2 | `sections/bars_section.dart`, `sections/menus_section.dart` | Two `_Value` widgets: the same secondary-label text, but the menus one is `Flexible` and end-aligned, and wraps. | Duplicate Code (near) | **Kept.** Merging means choosing one layout. `Flexible` next to the row's `Expanded` label splits the width differently from the bars' intrinsic width, which would change the design (RULE 1). |
| C3 | `sections/settings_section.dart` `_SliderRow` vs `sections/controls_section.dart` `_SliderRow` | Same name, different widgets: a labelled settings slider vs the kit showcase's icon slider. | None (a name clash only, both private) | **Kept.** They are not duplicates. |
| C4 | `shell.dart` | `Shell.build` depends on all of `AppSettings`, so every settings change (including each frame of a Settings slider drag) rebuilds the shell and both tab hosts. | Large rebuild scope (skill 02) | **Flagged, not changed.** Narrowing it needs `InheritedModel` aspects across 17 readers: a structural change, and CI has no measurement of a slider drag. Skill 14 says to measure before optimizing, so it is recorded in `docs/PERFORMANCE.md` as a next step. |
| C5 | `app.dart:83`, `widgets/two_row_tab_scaffold.dart:229` | `MediaQuery.of(context)` instead of the `…Of` aspect getters. | Skill 04 (rebuild scope) | **Kept.** Both read several fields and pass a modified `MediaQueryData` down (`copyWith`), so they need the whole value. |
| C6 | `settings/app_settings.dart` (4352 tokens) | 37 settings, each a field, getter and setter, plus a `reset`, `toMap` and `apply` line. | Large Class | **Kept.** It is a plain settings model, under the 8000-token ratchet, and each setting is one line in each place. Splitting it would add structure without removing a problem (skill 05, "Kept, with reason"). |
| C8 | `sections/glass_section.dart`, `search_section.dart`, `tab_bar_section.dart` | Each imports `shell.dart` for `Tabs`, while `shell.dart` imports every section: an import cycle. This one was found during Phase 5. | Inappropriate dependency (skill 08 / 14, Layer Map) | **P2-5** |
| C7 | `test/pages_test.dart` | It has no assertions. | Skill 07, Rule 4 | **Kept on purpose.** It is the measurement harness that writes `pages.txt`. `perf_test` holds the asserted budgets (0 frames at rest, and so on). |

## Searched and found nothing

- No broad `catch` (the only one is `on FormatException` in `SettingsStore.read`).
- No `print` in `lib/`.
- No `Opacity`, `ShaderMask`, `saveLayer` or `BackdropFilter` around glass.
- No `shrinkWrap`.
- No timers or polling.
- No `setState(() {})` beyond the search-focus listener in `TwoRowTabScaffold`.
- Every controller is disposed (checked in `shell.dart`, `animated_gradient.dart`, `settings_store.dart` and each section's `dispose`).
- `GradientPainter` already repaints through a listenable, with no rebuild. Its shaders are built once and only the canvas transform changes per frame.

## Test audit (skill 07; Phase 4)

There are 15 test files: the 14 from before, plus `photos_test` from P2-1. One more, `settings_flow_test`, is added in P2-4. No test mocks a state object, and nothing uses a match-anything matcher. The only stand-in is the `shared_preferences` plugin's own in-memory store (`setMockInitialValues`), which sits at the platform boundary. So there is no Rule 1, 2 or 8 violation, the ones the skill says must be fixed.

- **Rule 5 violation** in every file written before Part 2, for example `culling_test.dart::only the shown tab is mounted; scroll comes back`.
  - **What.** The names are sentences, not `<scenario>_<outcome>`.
  - **Fix.** Flagged, not renamed. A rename changes no behaviour and would churn 17 names. The new tests follow the rule.
- **Rule 4 violation** in `widget_test.dart::Mini Glass builds`.
  - **What.** The smoke test finds the text "Glass" after one frame. `layout_test` and `design_test` build every section, and would catch every bug this test catches.
  - **Fix.** Kept: the user's rule is that no test is deleted. It costs one app pump.
- **Rule 4 (kept on purpose)** in `pages_test.dart`.
  - **What.** It has no assertions.
  - **Fix.** None. It is the measurement harness behind `pages.txt` and the `pages` CI notice (problems C7).
- **Gap.** No test used a Settings control the way a person does (a tap). The settings tests only call setters.
  - **Fix.** P2-4 adds `settings_flow_test.dart`, a real `WidgetTester` flow (skill 16): open Settings, `scrollUntilVisible` the Badges row, tap its `GlassSwitch`, then expect both the live setting and the switch to be off.

## Round 6: glass surfaces, one by one (Fix Prompt 7, Phase 2)

I re-read every file in `lib/` before any change, and nothing is deleted. The costs come from CI's `pages` and `startup` notices, at the POCO X6 Pro's size.

**Terms used in the table:**
- A *draw* is one paint of a kit glass render object. Each draw is the kit's frost and refraction filter passes (R5-2).
- A *sampler* is the kit's `FrameSampler`. It runs only after drawn frames: every 50 ms for each `Glass`, `GlassGroup` and tab bar row, and every 250 ms for `GlassBrightness` and the `GlassPage` bars. Only regular, ungrouped glass with an adapting appearance actually reads the backdrop, and the readers share one 0.25× snapshot per drawn frame (`glass_backdrop.dart`).
- At rest, every surface costs nothing: 0 frames, 0 draws, 0 samples (`perf_test`).

**The verdict options:**
- **KEEP** — the surface stays as it is.
- **OPTIMIZE-IN-PLACE** — cheaper, same look; the tab bar can only be KEEP or this.
- **REPLACE-WITH-PLAIN-PANEL** — only where the kit's showcase uses a plain panel there.
- **REMOVE** — only where the look change is negligible.

Grouped lists (`Group`) are already plain (`groupFill`). `Panel` is large glass, as the kit showcase's own `_Panel` is (`example/lib/showcase/home.dart`), and large glass reads no backdrop (`glass.dart` `_sample`: `isLarge`). So no glass surface sits where the showcase uses a plain panel.

| # | Surface | File:line | Cost (per drag frame on its page) | If removed or replaced | Verdict |
|---|---|---|---|---|---|
| S1 | **Bottom tab bar**, portrait: two kit `GlassTabBar` rows over one `GlassBackdrop` | `widgets/two_row_tab_scaffold.dart:276`, `:364` | 0 to 1.1 bar paints (the bar's adaptive appearance animating; it does not re-render its tab image, `tab_bar.dart` `_onFrame`); 2 samplers at 50 ms; 0 at rest | It stops being the tab bar | **OPTIMIZE-IN-PLACE**: R6-2 loads its shaders before the first frame, so it no longer pops in after the page. Same look, place, icons and behaviour. No other app-side saving keeps its look: `adaptive: false` or a fixed `brightness` would stop its sampling, but it would no longer turn light or dark over the content. |
| S1b | Bottom tab bar, landscape: the kit's `GlassTabScaffold` | `shell.dart:160` | As S1, one row | As S1 | **OPTIMIZE-IN-PLACE** (R6-2, as S1) |
| S2 | `GlassPage` navigation bar and scroll-edge effect, on every section | `widgets/section_page.dart:45` | Bar glass is in the counts below; 1 sampler at 250 ms | The large title and bar go: visible | **KEEP** |
| S3 | Glass page, Materials: regular, clear, tinted and dark interactive glass | `sections/glass_section.dart:243`, `:248`, `:254`, `:260` | Part of the page's 22.4 draws; 312 samples/s for the page | The section's subject | **KEEP** |
| S4 | Glass page: Sizes (1), Corners (2), Press (1), Show and hide (1) | `glass_section.dart:106`, `:134`, `:138`, `:162`, `:192` | As S3 | The section's subject | **KEEP** |
| S5 | Glass page, Groups: three `GlassGroup`s (6 glass) | `glass_section.dart:290`, `:327`, `:338` | Grouped glass does not sample itself | The section's subject | **KEEP** |
| S5b | `Panel`, large glass behind controls: Controls ×4, Glass ×1 (Tuned), Settings ×1 | `widgets/section_page.dart:265`; `controls_section.dart:103`, `:250`, `:489`, `:539`; `glass_section.dart:216`; `settings_section.dart:430` | 1 draw each while on screen; no sampling (large glass) | The kit showcase's `_Panel` is glass; a plain panel would change the look | **KEEP** |
| S6 | `TunedGlass` ("Tuned in Settings"), on Glass and Controls | `widgets/section_page.dart:252`; `glass_section.dart`; `controls_section.dart:410` | 1 glass each | Settings would have nothing to show | **KEEP** |
| S7 | Buttons: 15 `GlassButton`s, the featured photo's glass panel and its 2 buttons, and the taps pill | `sections/buttons_section.dart`; `widgets/art.dart:272`; `buttons_section.dart:210` | 26.1 draws, 155 samples/s (the page's) | The section's subject | **KEEP** |
| S8 | Controls: 4 pills, a glass card, 4 interactive device tiles, 7 sliders, 5 switches | `sections/controls_section.dart:472`–`485`, `:602`, `:688` | 7.9 draws, 161 samples/s. Switches and sliders draw their lens only while pressed (the kit's own `ControlLens`). | The section's subject | **KEEP** |
| S9 | Tab Bar page: 4 demo `GlassTabBar`s | `sections/tab_bar_section.dart:106`, `:119`, `:139`, `:174` | 5.0 bar paints per drag frame (with the bottom bar) | The section's subject | **KEEP** |
| S10 | Bars: 3 pushed `GlassPage` demos, and a glass chip with its label | `sections/bars_section.dart:174`, `:299`, `:377`, `:534` | 0.8 draws, 41 samples/s | The section's subject | **KEEP** |
| S11 | Menus: 4 `GlassButton`s and the `GlassContextMenu` on the photos | `sections/menus_section.dart` | 4.2 draws, 42 samples/s | The section's subject | **KEEP** |
| S12 | Date: 5 `GlassDatePicker`s | `sections/date_section.dart:69`–`108` | 0.3 draws | The section's subject | **KEEP** |
| S13 | Sheets: 13 `GlassButton`s and a switch (the alerts and sheets only while open) | `sections/sheets_section.dart` | 11.3 draws, 21 samples/s | The section's subject | **KEEP** |
| S14 | Settings: the Reset button, 2 sliders, the switch rows, and the alert while open | `sections/settings_section.dart` | 2.5 draws, 41 samples/s | The controls themselves | **KEEP** |

**Result.** No surface is REMOVE or REPLACE-WITH-PLAIN-PANEL. Every glass surface is a widget the section exists to show, or the floating layer (the bars) that the design keeps. Removing any of them is a visible change, so under RULE 3 none is removed. The only verdict acted on is S1 / S1b (R6-2).

## Round 6: the deep-research findings, checked against this repo (Fix Prompt 7, Phase 1)

Before evaluating each finding, I checked whether it was already done: `BUILD_CHECKLIST.md` (Round 5, Part 2), `git log`, and the code.

| Finding | Status | Evidence / reason |
|---|---|---|
| Freeze or slow the full-screen gradient | **DONE** (R5-1, Fix 6.1). Not redone. | `widgets/activity.dart`: the gradient runs only while something moves, and stops 300 ms after. `perf`: 0 frames/s at rest and under a resting finger; 317 ms linger. |
| One glass layer per screen; group siblings; share one backdrop copy | **Shared copy: DONE by the kit.** Grouping: **not applied.** | The kit snapshots each backdrop at most once per drawn frame, shared by every reader (`glass_backdrop.dart` `_snapshot`). `GlassGroup` blends its members into one shape, so grouping siblings the showcase draws apart (the Controls pills, for example) would change the look (RULE 3). |
| Lower glass density; opaque, standard or minimal glass where it is not the focus | **Not applied** | Every surface is the section's subject or the floating layer (surface list above). Making glass opaque or minimal changes the look. |
| Refraction only while pressed or dragged; 0 shaders at rest | **0 at rest: DONE.** Press-only: **not applied.** | At rest the app draws no frames, so no shader runs (`perf`: 0 frames/s). The kit's switches and sliders already draw their lens only while pressed (`ControlLens`). Removing refraction from glass at rest would change its rest look. |
| Smaller blur and shadows, dispersion 0, no animated blend-group geometry; no `Opacity` or `saveLayer` around glass | **No Opacity / saveLayer: DONE** (searched `lib/`: none). The rest: **not applied.** | Blur, shadow and dispersion are the kit's UIKit-measured optics. Changing them changes the look. |
| Upgrade to Flutter 3.50.1 / Dart 3.14 | **DONE** | The workflow pins `flutter-version: '3.50.1'`, and `pubspec.yaml` has `sdk: ^3.14.0`. liquidum 1.0.3 needs Flutter ≥ 3.47 and Dart ^3.12.2, so it is compatible. |
| Check the Impeller backend; remove a dead SkSL warm-up | **Nothing to do** | No backend is forced (no Impeller meta-data in `AndroidManifest.xml`, the same as the kit example's), so it is Impeller's default: Vulkan, falling back to OpenGL ES. There is no `--cache-sksl` and no `ShaderWarmUp` anywhere in the repo. |
| Riverpod code generation | **Not applicable** | The app does not use Riverpod or `StateNotifier`: its state is `AppSettings` (a `ChangeNotifier`) shared through an `InheritedNotifier`. It is not introduced this round, as the prompt asks. |
| Rebuild pruning; isolates for CPU work | **Not applied** | The diagnosis does not show the UI thread as the bottleneck: 674 builds for the first frame, 49 over the 16 launch frames, and about 9 per drag frame. Photo decoding was already off the UI isolate (it runs on engine threads); R6-1 moved it out of the launch. Pruning would not touch the raster-side glass cost. The settings-wide rebuild stays recorded in `PERFORMANCE.md`. |
