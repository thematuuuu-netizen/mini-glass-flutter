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
