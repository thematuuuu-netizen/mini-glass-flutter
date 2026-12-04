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
| Release APK artifact (zipped) | 11,086,984 B | 10,442,259 B (after P2-1) | no growth | reported |
| Widgets rebuilt per drag frame | 8.2 to 8.9 (Search 0.9) | same | no growth | reported (`pages`) |
| Glass draws per drag frame | Glass 22.4, Buttons 26.1, Sheets 11.3, others ≤ 8 | same | no growth | reported (`pages`) |
| Backdrop samples/s while dragging | Glass 312, Buttons 155, Controls 161, others ≤ 42 | same | the kit's (50 ms per glass) | reported (`pages`) |
| Compositor layers at rest | 32 to 119 per page | same | no growth | reported (`pages`) |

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
| Glass draws per frame on Glass and Buttons | 22 to 26 per drag frame | They are the showcase's glass pages: 17 to 20 glass on screen | None | Kept: that is the glass the design shows. Each draw is the kit's shader. |

## Optimization Ledger

| Change | Before | After | Verdict | Date |
|---|---|---|---|---|
| P2-1: stop bundling and precaching 5 unseen photos | 13 images, 63.0 MB decoded; APK 11,086,984 B | 8 images, 35.0 MB; APK 10,442,259 B | Kept | 2026-12-03 |
| P2-2: decode the Bars thumbnails at thumbnail size (`ResizeImage`, 176 px) | 8 images, 35.0 MB | 9 images, 23.4 MB | Kept | 2026-12-03 |

## On the phone (what CI cannot measure)

In profile mode (`flutter run --profile`, with the performance overlay on), on the POCO X6 Pro:
1. Drag the Glass page for 30 seconds. Check that the raster bar stays under the frame budget, and note the temperature against Part 1's build.
2. Leave the app at rest on any tab. The overlay should show no new frames.
3. In DevTools' Memory tab, after visiting every tab, the image cache should be about 23 MB (it was about 63 MB).
