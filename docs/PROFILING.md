# Profiling — Round 7 (Fix Prompt 8, Phase 1)

**Status: PREPARED 2026-12-04 — waiting for the user's phone numbers. No fix
has been made yet (RULE 4: no fix without a phone measurement).**

This is the Phase 1 handoff: how to build the profile run, the five-scenario
runbook, the in-app rebuild counter (the fallback for DevTools), the
state-management audit, and the exact numbers to send back. The next phases
start from those numbers, not from guesses.

**What CI can and cannot do.** `test/rebuild_count_test.dart` counts rebuilds
(work) at the POCO's size; `perf_test` / `pages_test` / `startup_test` count
frames, glass draws and samples. None of them measures milliseconds or
temperature — only the phone with DevTools in profile mode does.

## 1. Profile build — one command per step

UNVERIFIED in the build sandbox: there is no Android device attached here, so
steps 3–6 are the standard Flutter flow and must be checked on the user's PC.
Nothing below is assumed beyond Flutter + DevTools.

1. **Phone (POCO X6 Pro):** Settings → About phone → tap the MIUI/HyperOS
   version 7× → Developer options → **USB debugging** ON. Plug the USB cable
   into the PC.
2. **PC:** Flutter **3.50.1** (the CI version):

   ```bash
   flutter --version
   ```

   Must print `Flutter 3.50.1`. If not, install that version first.
3. **List devices:**

   ```bash
   flutter devices
   ```

   Expect the POCO X6 Pro in the list (a line like
   `POCO X6 Pro • <serial> • android-arm64 • Android ...`). UNVERIFIED: the
   exact line depends on the phone's Android version.
4. **Run the app in profile mode** (this is the build DevTools can attach to —
   not debug, not release):

   ```bash
   flutter run --profile -d <device-id-from-step-3>
   ```

   First run builds the profile APK and installs it; the app opens on the
   phone. **Keep this terminal open** — the rebuild counter prints here
   (section 4). UNVERIFIED: exact startup time on the user's PC.
5. **Open DevTools:** the terminal prints a DevTools link once the app is up
   (a line containing `DevTools` and a `http://127.0.0.1:...` URL). Open it
   in the PC browser. If no link appears, run `dart devtools` in a second
   terminal and pick the running app. UNVERIFIED: the exact wording of the
   link on Flutter 3.50.1.
6. **In DevTools → Performance view:** press **Record** before each scenario
   and **Stop** after it. Turn **Track widget rebuilds** ON (a toggle in the
   Performance view / inspector settings — UNVERIFIED: exact label
   position in DevTools 2.61). If rebuild tracking is greyed out or missing
   in profile mode, use the in-app overlay (section 4) — that is what it
   exists for.

Notes:

- Profile mode is ahead-of-time: no hot reload. The code for this run is
  fixed; if it changes, stop and re-run step 4.
- Do **not** judge anything from a debug build (JIT skews every number) or
  from a release APK (no DevTools hooks).
- Optional quick view: in the `flutter run` terminal press `P` — the
  performance overlay bars appear on the phone (UNVERIFIED key on
  Flutter 3.50.1). It shows per-frame UI/raster cost live, without DevTools.

## 2. Runbook — the five scenarios

Do exactly what each scenario says. For each one: DevTools Performance →
Record → do the scenario → Stop → take the screenshots listed. Then send
everything back (section 6). Keep the phone **unplugged** while profiling
(charging changes the heat results), screen brightness fixed.

### (a) Cold launch to rest

1. Close the app fully (swipe it away from recents).
2. DevTools: Performance → Record.
3. Tap the app icon; wait until the screen is completely still (about 5 s).
4. Stop recording.
5. Record: the launch timeline; the worst frame's UI ms and raster ms; how
   many frames were over 16.7 ms (jank); CPU profiler over the launch window
   (Top-down / Top methods); Memory view screenshot if the chart moved.
6. Widget rebuilds: with Track widget rebuilds ON before the tap — top 10
   after the app rests (screenshot).

### (b) Tab switch Bars → Controls → Bars, 3 times

1. In the app (portrait): tap **Bars** (bottom row), tap **Controls** (top
   row), tap **Bars** again — that is one round; do **3 rounds**.
2. After each round the in-app overlay shows the top rebuilders of the last
   switch (section 4) — screenshot it before tapping again (tap the panel to
   dismiss).
3. DevTools: Record across all 3 rounds, then stop.
4. Record: worst frame UI ms / raster ms; jank frame count; Track widget
   rebuilds top 10 (one screenshot per round if the panel changes); CPU top
   methods during the window.

### (c) Drag the Brightness slider for 3 seconds

1. Controls tab → Living room panel → drag the **Brightness** slider slowly
   left–right continuously for 3 seconds.
2. Stop; about 3 s later the overlay reports (section 4) — screenshot it.
3. DevTools: Record across the drag, stop after the overlay reports.
4. Record: per-frame UI ms and raster ms (worst and average); jank frames;
   Track widget rebuilds top 10 during the drag; CPU top methods on the UI
   thread.
5. This answers the audit's question: does one drag frame rebuild the whole
   Controls page or only the slider row? The rebuild counts say which.

### (d) Push Albums, scroll, pop back to Bars — the control experiment

1. Bars tab → tap **Albums** → wait for it to settle → scroll the list up and
   down for ~5 s → back.
2. DevTools: Record across push + scroll + pop.
3. Record: worst frame UI ms / raster ms for the push, the scroll and the
   pop separately if possible; jank frames; CPU top methods.
4. The point of (d): the user says Albums is smooth while tab switches are
   heavy. These numbers are the "smooth" baseline to compare (b) against.

### (e) Idle 5 minutes of normal use — heat check

1. Phone unplugged, screen brightness unchanged. Use the app normally for
   5 minutes: switch tabs, scroll pages, drag sliders, open Albums.
2. Record two 1-minute DevTools windows (one at the start, one at the end):
   jank frames and average UI/raster ms per window are enough — not every
   frame.
3. Note: how warm the phone feels at the end (warm / hot, and where), and
   the battery % drop if visible. This is compared against Round 6's build.

## 3. The in-app rebuild counter (fallback when DevTools is hard to read)

- **What:** counts `build()` calls per widget type. Debug and profile only —
  a release build carries neither the counts nor the panel (the release path
  returns the tree unchanged). It never changes a widget's behaviour or the
  look.
- **Auto scenarios:**
  - **tab switch** — starts on every tab tap (portrait two-row bar); the
    report lands 600 ms later;
  - **slider drag** — starts on the Brightness slider; counts accumulate
    while you drag; the report lands 3 s after the last change.
- **Where the report appears:**
  1. the `flutter run --profile` terminal, lines starting `[rebuilds]`;
  2. a small black panel over the app's top-left — **screenshot it, tap it
     to dismiss**. It never appears in a release APK.
- **Instrumented widget types:** `Shell`, `TwoRowTabScaffold`, `Dormant`,
  `SectionPage`, `Block`, `Panel`, `Activity`, `GradientClock`,
  `_Environment`, and all 10 sections (`GlassSection` … `SettingsSection`)
  plus `SearchSection`.
- **Not counted:** liquidum kit widgets (`Glass`, `GlassPage`,
  `GlassTabBar`, `GlassSlider`, …) and framework widgets — DevTools' Track
  widget rebuilds shows those. The counter is the app-level fallback, not a
  replacement for the DevTools screenshot.
- The same counts are pinned by `test/rebuild_count_test.dart` in CI (work
  only, no milliseconds).

## 4. State-management audit — on paper, before any fix

Every notifier and every `setState` that can rebuild more than one widget,
with what the profile must prove or disprove. Suspects verified in the code
as of `bf562c6` + the Phase 1 instrumentation; nothing here is assumed from
the prompt alone.

| # | Suspect | Where | What it can rebuild (scope) | What the profile must show |
|---|---|---|---|---|
| 1 | `AppSettings._set()` → `notifyListeners()` on **every** setter, delivered through `AppScope` (`InheritedNotifier`) | `lib/settings/app_settings.dart` (`_set`, `AppScope.of`) | **Any** setting change rebuilds **every** `AppScope.of` reader: `Shell` (whole tab host), `_Environment` (MediaQuery + Directionality + Activity + GradientClock), `SectionPage` (every section's page scaffold — it reads `pageBackground`), `ButtonsSection`, `ControlsSection`, `SearchSection`, `SettingsSection`, `TabBarSection`, `GlassSection` (its `_Tuned`), and 3 more call sites (17 total) | One Settings toggle/drag → top-10 rebuilders: if `Shell` + `SectionPage` + sections are on it, confirmed whole-app rebuild per setting (already flagged in `docs/PROFILING`'s predecessor, `docs/PERFORMANCE.md`, "not done — measure first"). **Not covered by scenarios (a)–(e)** — optional extra: record one Settings switch tap in DevTools and send its top-10. |
| 2 | `TwoRowTabScaffold._changed()` → `setState` on the whole scaffold | `lib/widgets/two_row_tab_scaffold.dart` (`_changed`) | Both `GlassTabBar` rows (non-const closures), the `Offstage`/`TickerMode`/`ExcludeFocus`/`HeroMode` wrappers of all 10 pages, the `Navigator` widgets, the dots' `LayoutBuilder`s — every tab tap | Scenario (b) top-10: `TwoRowTabScaffold` present (expected ≈1/tap), `Dormant` ≈11/tap, incoming section ≈1. UI ms per switch tells whether this is the heaviness. |
| 3 | `ControlsSection` `setState` — 15 sites; the Brightness drag calls it every frame | `lib/sections/controls_section.dart` (e.g. `_brightness`) | The whole section → a fresh `SectionPage` → the page's `Block`s/`Panel`s rebuild per drag frame; **const subtrees** (e.g. the `SONGS` shelf) are skipped by identity | Scenario (c): `ControlsSection` and `SectionPage` counts ≈ drag frames (≈60/s → ~180 in 3 s) confirms whole-page-per-frame; UI ms per frame says how expensive that is. `rebuild_count_test` pins this in CI. |
| 4 | `Activity` `setState` on movement start/stop; `GradientClock` runs while active and repaints the full-screen gradient every frame | `lib/widgets/activity.dart`, `lib/gradient/`, wired in `lib/app.dart` `_Environment` | `Activity`/`GradientClock`/`_Environment` wrapper rebuilds on start/stop (cheap); while `running`, a 60 fps full-screen repaint — every glass backdrop re-samples (the kit follows drawn frames) | Scenarios (b)/(c)/(d): if **raster ms >> UI ms** during interaction, the repaint/backdrop path is the cost; if **UI ms >> raster**, rebuilds are. The gradient is ordered removed anyway (Phase 2) — these numbers tell what remains after. |
| 5 | `Dormant` — one `ListenableBuilder` per page on the tab controller | `lib/widgets/dormant.dart` | All 11 `Dormant` builds run on every tab tap (hidden ones return `SizedBox.shrink()` — cheap); the incoming section builds **fresh** (by design: its state starts afresh) | Scenario (b) counts: `Dormant` ≈11 per switch is expected and fine if the incoming section's glass tree is the real cost — DevTools shows how deep the fresh build goes (kit `Glass` widgets included). |
| 6 | `Shell` reads `AppScope.of` | `lib/shell.dart` | Any settings change rebuilds `Shell` → recreates the whole host widget (same cost class as #2, without a tap) | Optional extra observation (see #1). During (a)–(e) `Shell` must stay at 0 rebuilds — `rebuild_count_test` asserts that for tab switches and the slider drag. |
| 7 | `_focusChanged()` → `setState` on the scaffold (search field focus) | `lib/widgets/two_row_tab_scaffold.dart` | Whole scaffold on keyboard open/close (search tab only) | Minor; note only if scenario (b) numbers include search-focus taps (they should not). |
| 8 | `_onScroll` minimize → `setState` | `lib/widgets/two_row_tab_scaffold.dart` | Whole scaffold per minimize toggle — **only** when Settings → minimize-on-scroll is on (default off) | Leave the setting off while profiling; noted so a surprise in the numbers has an explanation. |

## 5. What NOT to conclude

- A CI-green `flutter test` is not a performance win (RULE 4).
- Removing the gradient (Phase 2, already ordered) is not claimed to fix
  slowness without after-numbers — it is only the raster half of the cost.
- Do not re-do Round 6 (launch precache, shader preload).
- No new state-management package; the fix is scoping the existing
  `ChangeNotifier` + `setState`.

## 6. The exact numbers to send back

Per scenario **(a), (b), (c), (d)** — screenshots preferred:

1. **Frame times:** worst frame **UI ms** and **raster ms**; count of jank
   frames (**> 16.7 ms**); average UI and raster ms if DevTools shows them.
2. **Widget rebuilds:** the **top 10 rebuilding widget types with their
   counts** — DevTools "Track widget rebuilds" screenshot; for (b) and (c)
   also the **in-app overlay screenshot**.
3. **CPU profiler:** the **top methods on the UI thread** and, if shown
   separately, on the raster/GPU thread — screenshot of the table or chart.
4. **Memory view:** only if the chart moved during the scenario — one
   screenshot.
5. **(e) heat:** warm/hot + where, battery % drop, and the two 1-minute
   windows' jank counts if recorded.
6. Anything that felt different from the scenario as written.

Also: the optional Settings-tap top-10 (audit row #1), if easy.

## 7. What happens after the numbers arrive

Ordered, one at a time, CI green after each, before/after phone numbers for
every performance claim:

- **Phase 2** — remove the animated gradient; background exactly like the
  liquidum repo's showcase (user order, 2026-12-04 22:01). Segmented control
  untouched.
- **Phase 3** — Bars toolbar half-clipped after the Albums pop: reproduce in
  a widget test first, then the smallest kit workaround.
- **Phase 4** — tab-switch heaviness: fix only what Phase 1's numbers blame,
  in the prompt's order of suspicion (rebuild scope → interaction raster →
  glass density).
- **Phase 5** — real Delete in Albums, with a widget test.
- **Phase 6** — guard pass, tests, docs, checklist (R7-V is the phone check).

The commit that added this file also added `lib/debug/rebuild_counter.dart`,
the instrumentation lines that feed it, `test/rebuild_count_test.dart`, and
this audit. Numbers to send back are listed in section 6 above and in that
commit message.
