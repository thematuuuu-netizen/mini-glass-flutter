# Performance

This file follows skill 14's `PERFORMANCE.md` layout. The Part 2 pass was run on 2026-12-03.

**How it was measured.** There is no phone in the build sandbox, and Flutter's profile mode needs one (skill 03). So every number here comes from CI's widget tests, `test/perf_test.dart` and `test/pages_test.dart`. They run in debug mode at the POCO X6 Pro's size and ratio (1220×2712 at 2.75), and each run prints them as the `perf` and `pages` notices. They count work: frames asked for, glass draws, rebuilds, backdrop samples and decoded bytes. They do not measure milliseconds or temperature. Those can only be checked on the phone (see "On the phone" below).

## Baselines & Budgets

| Metric | Baseline (2026-12-03, run 47356136267) | Now (run 47360407115) | Budget | Gate |
|---|---|---|---|---|
| Frames asked for at rest | 0/s | 0/s | 0/s | `perf_test` asserts it |
| Frames under a resting finger | 0/s | 0/s | ≤ 1/s | `perf_test` asserts it |
| Frames while dragging | 60/s | 60/s | > 50/s | `perf_test` asserts it |
| Gradient linger after the finger stops | 317 ms | 317 ms | about 300 ms | reported |
| Glass sampling on hidden tabs | 0 | 0 | 0 | `perf_test` asserts it |
| Photos decoded after visiting every tab | 13 images, 63.0 MB | 9 images, 23.4 MB | only photos on screen, at their size | `photos_test` checks the list; the size is reported |
| Photos requested by the first frame / during the launch frames | 9 / 9 (run 47386243087 and earlier) | 0 / 0 (R6-1, run 47383978596) | 0 / 0 | `startup_test` asserts it |
| Photos decoded once the launch rests | (decoded during the launch) | 9 images, 23.4 MB | all 9, before a tab shows them | `startup_test` asserts it |
| Launch: frames after the first until rest | 16 (267 ms) | 16 (267 ms) | comes to rest | `startup_test` asserts it rests |
| Launch: first frame builds / glass built / glass draws | 674 / 21 / 23 | same | no growth | reported (`startup`) |
| Release APK artifact (zipped) | 11,086,984 B | 10,442,259 B (after P2-1) | no growth | reported |
| Widgets rebuilt per drag frame | 8.2 to 8.9 (Search 0.9) | same | no growth | reported (`pages`) |
| Glass draws per drag frame | Glass 22.4, Buttons 26.1, Sheets 11.3, others ≤ 8 | same | no growth | reported (`pages`) |
| Backdrop samples/s while dragging | Glass 312, Buttons 155, Controls 161, others ≤ 42 | same | the kit's (50 ms per glass) | reported (`pages`) |
| Compositor layers at rest | 32 to 119 per page | same | no growth | reported (`pages`) |

**The test renderer is not Impeller.** In CI, `ImageFilter.isShaderFilterSupported` is false. So the kit's refraction shaders, the tab bar's shader glass, and Vulkan's shader pipeline set-up on first use are not in these numbers. Those costs exist only on the phone.

## Load Reality

The app is a single-screen showcase. There is no network and no data, and one settings file is written to `shared_preferences` (`SettingsStore`: once per drag, and on hide). The heavy paths are drawing and memory:
- the gradient behind everything, while the user moves;
- the kit's glass shader passes over each page;
- the kit's backdrop sampling for adaptive light and dark glass;
- decoded photos.

## Profile Findings

| Hotspot | Evidence | Suspected cause | Fix | Status |
|---|---|---|---|---|
| Decoded photo memory | 63.0 MB in the image cache after visiting every tab | 5 bundled photos never shown, but precached; 3 thumbnails decoded at 1000 px | P2-1, P2-2 | Fixed: 23.4 MB |
| Backdrop sampling while dragging | 312 samples/s on the Glass page | The kit's adaptive glass: each glass reads the backdrop's brightness every 50 ms while frames are drawn. The kit shares one 0.25× snapshot per frame, but each snapshot repaints the backdrop and reads it back to the CPU. | None that keeps the look | Kept (RULE 3): only fixed-appearance or clear glass skips it, and both change the look. It stops at rest (0/s). |
| Whole-app rebuild on a settings change | `Shell` and both tab hosts depend on all of `AppSettings` (17 readers) | One `InheritedNotifier` for every setting | `InheritedModel` aspects | Not done. It is structural, and there is no CI measure of a Settings slider drag yet; measure it first (skill 14, rule 8). |
| Photo decoding during the launch | `startup`: 9 photos requested by the first frame, 23.4 MB decoded during the launch frames | Precached in the first build, although the first screen (Glass) shows no photo | R6-1: precache once the launch rests | Fixed: 0 during the launch |
| Tab bar popping in after the page | Kit `tab_bar.dart` `paint`: draws nothing until its shaders load; the app precached only the glass shader | The tab bar shaders were not precached | R6-2: `GlassTabBar.precache()` with `Glass.precache()`, as the kit's comparison harness does | Applied. Not measurable in CI (not Impeller) |
| Shader pipelines on first use (phone) | Kit: runtime-effect shaders (`glass.frag`, `field.frag`, `backdrop.frag`, the lens); Impeller builds their pipelines at first draw | Engine/kit | None in the app (the kit cannot be modified) | Reported. Check on the phone |
| Glass draws per frame on Glass and Buttons | 22 to 26 per drag frame | They are the showcase's glass pages: 17 to 20 glass on screen | None | Kept: that is the glass the design shows. Each draw is the kit's shader. |

## Optimization Ledger

| Change | Before | After | Verdict | Date |
|---|---|---|---|---|
| P2-1: stop bundling and precaching 5 unseen photos | 13 images, 63.0 MB decoded; APK 11,086,984 B | 8 images, 35.0 MB; APK 10,442,259 B | Kept | 2026-12-03 |
| P2-2: decode the Bars thumbnails at thumbnail size (`ResizeImage`, 176 px) | 8 images, 35.0 MB | 9 images, 23.4 MB | Kept | 2026-12-03 |
| R6-1: precache the photos once the launch rests | 9 photos requested by the first frame; 23.4 MB decoded during the launch | 0 and 0; 9 images / 23.4 MB once at rest | Kept | 2026-12-04 |
| R6-2: load the tab bar's shaders with the glass shader before the first frame, the settings in parallel | Not measurable in CI | Not measurable in CI | Kept as the kit's own loading pattern; no performance claim | 2026-12-04 |

## On the phone (what CI cannot measure)

In profile mode (`flutter run --profile`, with the performance overlay on), on the POCO X6 Pro:
1. Drag the Glass page for 30 seconds. Check that the raster bar stays under the frame budget, and note the temperature against Part 1's build.
2. Leave the app at rest on any tab. The overlay should show no new frames.
3. In DevTools' Memory tab, after visiting every tab, the image cache should be about 23 MB (it was about 63 MB).
4. Launch (Round 6). Close the app fully, then open it, and note how long until the Glass page shows. The glass tab bar should appear with the page, not after it. The first scroll of the Glass page should not stutter.
5. Heat (Round 6). After 5 minutes of normal use, compare how warm the phone is with the Part 2 build.
