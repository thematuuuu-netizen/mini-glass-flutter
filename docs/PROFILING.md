# Profiling — Round 8 (Fix Prompt 9)

**Status: RETARGETED 2026-12-05 at the in-app panel — waiting for the
user's phone numbers. No performance fix has been made (RULE 4: no fix
without a phone measurement from the in-app DevTools).**

The instrument this round is the **in-app panel**: a floating bubble over
the app that opens the DevTools-style overlay (embedded_devtools, bundled
from git — profile/debug builds only). It auto-starts recording on a cold
launch and writes every scenario as an **append-only labeled entry** —
cold launch / tab switch / slider drag / scroll / tap glass button /
tap segment — each with its rebuild counts, frame stats, and the battery
%, temperature °C and thermal state at that moment. **Copy** puts the
plain-text report on the clipboard; **Save** writes it to a file on the
phone. That file (or the screenshots) is what gets sent back.

**PC steps in this document are NOT executable by this user.** The
`flutter run --profile`, `dart devtools` and DevTools-Performance-view
flow below is kept as reference for whoever runs it on a PC; this user's
runbook is section 2 with the panel, and section 6's "send back" is the
panel's Copy/Save output.

**What CI can and cannot do.** `test/rebuild_count_test.dart` counts rebuilds
(work) at the POCO's size; `perf_test` / `pages_test` / `startup_test` count
frames, glass draws and samples. None of them measures milliseconds or
temperature — only the phone, through the in-app panel, does.

## 1. Profile build — one command per step

**NOT EXECUTABLE BY THIS USER (PC reference).** Everything in this section
runs on a developer PC with the phone on USB debugging. This user does not
run it: the round's build comes from CI (the debug APK artifact, sideloaded
on the phone), and the profiling itself is the in-app panel (sections 2–3).
The steps stay here for whoever does have the PC.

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
7. **Debug APK without `flutter run` — PC DevTools over USB
   (measurement-fix 2c).** The debug build keeps Flutter's VM service
   exposed; the phone's own panel is next to it, not instead of it:

   ```bash
   # the service URL prints in logcat when the debug app starts
   adb logcat -s flutter | grep -i "VM service"
   # e.g. Dart VM service listening on ws://127.0.0.1:PORT/XXXX/=
   adb forward tcp:PORT tcp:PORT
   dart devtools              # then paste ws://127.0.0.1:PORT/.../=
   ```

   UNVERIFIED in this workspace (no device): the exact logcat line on the
   phone's Android version. What is verified: no manifest or build change
   disables the service (Round 8/9 never touched `AndroidManifest.xml`'s
   debug setup), and `debug` is the only build with the service — profile
   and release do not have it.

Notes:

- Profile mode is ahead-of-time: no hot reload. The code for this run is
  fixed; if it changes, stop and re-run step 4.
- Do **not** judge anything from a debug build (JIT skews every number) or
  from a release APK (no DevTools hooks).
- Optional quick view: in the `flutter run` terminal press `P` — the
  performance overlay bars appear on the phone (UNVERIFIED key on
  Flutter 3.50.1). It shows per-frame UI/raster cost live, without DevTools.

## 2. Runbook — the five scenarios (the in-app panel)

Do exactly what each scenario says. For each one: **the panel is already
recording** — a scenario's label run starts on the first interaction (cold
launch records itself), the entry lands when the interaction rests, and the
panel's list shows it. Screenshot the panel after each scenario, then
**Copy** or **Save** the whole history at the end (section 6). Keep the
phone **unplugged** while profiling (charging changes the heat results),
screen brightness fixed.

Where a step below says DevTools Record/Stop: that is the **PC reference
path — not executable by this user**; the panel replaces it.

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

## 3. The in-app panel (the profiling instrument)

- **What:** a floating bubble over the app opens the DevTools-style panel
  (embedded_devtools, bundled from git — profile/debug only). It counts
  `build()` calls per widget type and keeps an **append-only history**:
  every run lands as its own labeled entry and is never overwritten; the
  counts restart at every run's start. Debug and profile only — a release
  build carries neither the counter nor the panel (the release path returns
  the tree unchanged). It never changes a widget's behaviour or the look.
- **Auto-recorded scenarios** (each an entry with its label):
  - **cold launch** — starts itself when the app opens (≈5 s to rest);
  - **tab switch** — every tab tap; the entry lands 600 ms later;
  - **slider drag** — the Brightness slider; lands 3 s after the last change;
  - **scroll** — any list movement; lands 3 s after the last movement;
  - **tap glass button** / **tap segment** — the discrete taps; land 600 ms
    later.
- **Every entry carries:** the label, frame stats (frames / worst UI ms /
  worst raster ms / jank > 16.7 ms), the top rebuilders with counts, the
  launch extras for a cold run (first frame ms, rest ms, top VM CPU
  methods, whether the VM timeline auto-recorded), and **battery %,
  temperature °C and thermal state** at that moment (standard Android
  APIs; `null` → an optional line, never a missing entry).
- **Copy / Save:** Copy puts the whole plain-text history on the
  clipboard; Save writes `mini-glass-report-*.txt` where the file picker
  shows it (Downloads on Android 10+). Nothing is ever uploaded (A9).
- **Where the console line also appears:** the `flutter run --profile`
  terminal, lines starting `[rebuilds]` (PC reference — not this user).
- **Instrumented widget types:** `Shell`, `TwoRowTabScaffold`, `Dormant`,
  `SectionPage`, `Block`, `Panel`, `Activity`,
  `_Environment`, and all 10 sections (`GlassSection` … `SettingsSection`)
  plus `SearchSection`.
- **Not counted:** liquidum kit widgets (`Glass`, `GlassPage`,
  `GlassTabBar`, `GlassSlider`, …) and framework widgets — the panel's
  launch CPU section covers the sampled VM side.
- The same counts are pinned by `test/rebuild_count_test.dart` and the
  history behaviour by `test/rebuild_history_test.dart` in CI (work only,
  no milliseconds).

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
- The animated gradient is already gone (Round 8, Phase 2 — the static
  photo background). No slowness claim is attached to that removal without
  after-numbers.
- Do not re-do Round 6 (launch precache, shader preload).
- No new state-management package; the fix is scoping the existing
  `ChangeNotifier` + `setState`.

## 6. The exact numbers to send back

From **this user's phone**, via the in-app panel — no PC needed:

1. **The saved report:** panel → **Save** (or **Copy**) after all five
   scenarios. It contains, per labeled run: frame stats (avg frame/UI/
   raster ms, jank over the display's own budget — 8.3 ms on the phone's
   120 Hz screen), the top rebuilders with counts, the engaged widgets
   with their average cost, a per-frame table, launch extras (window in
   ms with its settle rule, first frame, top VM CPU methods) and the
   battery % / temperature °C / thermal line. Every line states its
   definition (Round 9 — the undefined "rest" is gone).
2. **Screenshots:** the panel after each scenario (b), (c) and (d), plus
   how the app felt.
3. **(e) heat:** warm/hot + where, battery % drop (the panel's entries
   carry it per run), anything that felt different.
4. **DevTools parity (Round 9):** with someone's PC on the flow in
   section 1, record one cold launch in DevTools (profile mode) and send
   its `timeToFirstFrame` + frame averages next to the panel's cold
   launch entry — any difference is the point (ours starts at Dart
   `main()`, DevTools at engine start; jank budgets must both be 8.3 ms
   at 120 Hz).

PC-only extras (DevTools frame averages, Memory view, Track-widget
rebuilds screenshots) are **not executable by this user** — if someone
runs the PC flow (section 1), their numbers are a bonus, not a gate.

Also: the optional Settings-tap top-10 (audit row #1), if easy.
And, if an emulator is available: `patrol test --target
patrol_test/components_test.dart` (Round 9's component tests — they were
never run in the build sandbox, which has no emulator).

## 7. Phases — where each stands after Round 8

<!-- Round 9 added a section 8 below; this section's text is Round 8's. -->


- **Phase 2 — DONE** (commit `6cfb76f`): the animated gradient is gone;
  the background is the static photo the user picked (milky_way, order
  2026-12-04 22:01). Segmented control untouched.
- **Phase 3 — code done, phone check open:** `test/bars_actions_test.dart`
  reproduces the Bars → Albums → back flow and measures the Sort + Add
  capsule before and after the pop — it **passes**, so the half-clip is
  not reproducible in widget-land and no kit workaround was made. The
  user's phone glance is the verdict.
- **Phase 4 — NOT DONE, forbidden:** tab-switch heaviness work is ruled
  out by RULE 4 until the phone's panel numbers blame something.
- **Phase 5 — DONE:** Delete in Albums is real (menu and toolbar), the
  list is data, `test/albums_delete_test.dart` came first. Share and
  Favorite remain placeholders (listed in BUILD_CHECKLIST Round 8).
- **Phase 6 — this pass:** analyze clean, all tests green in CI, docs
  retargeted here, BUILD_CHECKLIST Round 8 appended.

Numbers to send back are listed in section 6 above.

## 8. Round 9 — the measurement-fix (what changed in the panel)

- **The cold-launch entry is a real window now.** It starts on `main()`'s
  first line and ends when the app settles — 1.0 s with no produced frame
  after the first, hard cap 30 s (DevTools defines no fixed startup
  window; "launch until idle" is the standard practice, and the entry
  states exactly which rule it used). Touching the app mid-launch no
  longer cuts the window: the launch keeps its own buffers, and the panel
  opens by itself when the window lands.
- **The live section** at the top of the panel shows the realtime
  numbers once a second while the panel is open: frame/UI/raster
  averages and the jank rate over the refresh budget (1000/Hz — 8.3 ms
  on this phone), for every frame the app has drawn; plus the engaged
  widget classes with their average cost (mean UI ms of exactly the
  frames they rebuilt in).
- **Definitions everywhere.** Frame = one engine frame; UI = build +
  layout + paint; raster = raster thread; jank = total over budget;
  first frame = `main()` → first rendered frame (DevTools' trace-startup
  starts at engine init — said so in the entry); rebuilds = build() calls
  per widget class (DevTools: Track widget rebuilds). Every frame is
  captured exactly once (sequence, monotonic stamps, engine frameNumber
  check, window×Hz capacity bound — a violation prints `LOG BUG`).
- **The master toggle.** Settings → Measurements → **Record
  measurements**, and the same switch as a row in the panel. OFF is
  zero measurement work — no frame callback, no scenario runs, no
  launch window, no auto-open — persisted and read at start-up before
  anything records; the DevTools bubble stays as the way back in.
  Copy, Save, the battery line and the glass are unchanged.
- **Dismissal (2c):** the panel closes with its ×; the DevTools sheet
  closes with its own control (or down-drag); the bubble is draggable
  anywhere — and stays, because it is the entry to settings when
  measurements are off. The debug build's VM service stays exposed for
  a PC's `dart devtools` over `adb forward` (section 1, step 7).
