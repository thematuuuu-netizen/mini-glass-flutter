# Testing

This file follows skill 14's TESTING.md layout. The audit itself is in `docs/improvements/code/problems.md`, "Test audit".

## Test Strategy

Widget tests run the real app (`MiniGlassApp`) at the POCO X6 Pro's size and ratio, with the real kit and real fonts (`roboto.dart`). The only stand-in is the `shared_preferences` plugin's in-memory store.

## Safety Net Map

| Area | Pinned by |
|---|---|
| Layout of every page, 4 screen setups | `design_test`, `layout_test` |
| Idle frames, linger, sampling on hidden tabs | `perf_test` |
| Per-page cost (a measurement only) | `pages_test` |
| The launch: no photo decoded during it, all 9 at rest; it comes to rest | `startup_test` |
| Culling and the scroll position coming back | `culling_test` |
| Glass painted where it scrolls to | `scroll_test` |
| The gradient layer | `background_test` |
| Tab rows, portrait and landscape | `tab_rows_test` |
| Settings model and persistence | `settings_test`, `store_test` |
| A Settings switch, tapped | `settings_flow_test` |
| Bundled photos = precached photos | `photos_test` |
| The alert's motion, size switcher, smoke | `alert_test`, `sizes_test`, `widget_test` |

## CI Gates

`.github/workflows/flutter-apk.yml` runs these in order: `flutter analyze --no-fatal-infos`, then `flutter test` (all of the above), then the debug and release APK builds.
