# Design details review (skill 21, `flutter-improve-design`)

Reviewed against the skill's catalog (`DETAILS.md`, kamranbekirovyz/skills) on the rebuilt showcase (Master Prompt Part 1). Each rule was hunted as its **Hunt** line says. Where a Section B skill that is listed earlier (10, 15, 18, 19, 20) or a liquidum rule disagrees with a catalog rule, the earlier skill or the kit wins (RULE 1), and the row says why.

Status: **fixed** (in the commit named), **planned** (a plan in `plans/`), **kept** (already met), **declined** (a rule above it forbids the change; the reason is given), **n/a** (the app has nothing the rule is about).

## Rules that apply

| Rule | Where | Status |
|---|---|---|
| [safe-area-replacement](https://flutterpro.design/details/md/safe-area-replacement) | `SectionPage` and `SearchSection` lists | **fixed** (P1-2, P1-6): the list's bottom padding is the page's own bottom inset from `MediaQuery` (the kit adds its bars to it) plus 24pt, so the last row ends above the tab bar and the system bar; no `SafeArea`. |
| [horizontal-list-padding](https://flutterpro.design/details/md/horizontal-list-padding) | Controls `_Songs`, Menus gallery | **fixed** (P1-2): `Block(bleed: true)` runs to the screen's edges and the list pads itself with `PageInsets`. |
| [precache-icons](https://flutterpro.design/details/md/precache-icons) | the 13 photos in `assets/photos` | **fixed** (P1-1): `precacheImage` for every `photoNames` entry in `MiniGlassApp`. The app has no image icons (CupertinoIcons are a font). |
| [haptic-feedback](https://flutterpro.design/details/md/haptic-feedback) | the app's own taps | **fixed** (P1-1): `Pressable` clicks (`selectionClick`) on every tap the app makes itself. The kit's own controls and tab bar press as the kit defines (RULE 2: no haptic added inside or around a kit widget). |
| [tabular-figures](https://flutterpro.design/details/md/tabular-figures) | slider values, counters, the forecast, Settings' slider rows | **fixed** (P1-2, P1-5, P1-6): `FontFeature.tabularFigures()`. |
| [dismiss-keyboard-on-scroll](https://flutterpro.design/details/md/dismiss-keyboard-on-scroll) | every page list (the Menus note, the search field) | **fixed** (P1-2, P1-6): `keyboardDismissBehavior: onDrag`. |
| [gesture-detector-hit-area](https://flutterpro.design/details/md/gesture-detector-hit-area) | every `GestureDetector` | **fixed** (P1-1): the only one left is inside `Pressable`, `HitTestBehavior.opaque`. The old ones (Search rows, Settings swatches, now-playing play) now go through `Pressable` with 44pt boxes (skill 10). |
| [strip-material-tap-effects](https://flutterpro.design/details/md/strip-material-tap-effects) | the `ThemeData` mounted for the tokens | **fixed** (P1-1): `NoSplash`, clear highlight, splash and hover. No Material widget is used. |
| [friendly-error-view](https://flutterpro.design/details/md/friendly-error-view) | `main.dart` | **fixed** (P1-1): `ErrorWidget.builder` shows one quiet line in release builds; debug builds and tests keep Flutter's error widget, so a failure stays loud. |
| [unfocus-before-modal](https://flutterpro.design/details/md/unfocus-before-modal) | Menus: the note field beside menus that the kit opens | **planned → fixed** (P1-7): `plans/unfocus-before-modal.md`. |
| [selection-color](https://flutterpro.design/details/md/selection-color) | the Menus note (`CupertinoTextField`), the kit's alert fields | **kept**: Cupertino text fields take their selection from `CupertinoTheme.primaryColor` (the system blue, as iOS); there is no `textSelectionTheme` for them. The app sets no other accent, so nothing is mismatched. |
| [format-date-times](https://flutterpro.design/details/md/format-date-times) | Date: the "Chosen" rows | **declined (kept as the kit)**: the dates are written exactly as the kit's `GlassDatePicker` writes them on its capsules (`_dateText` / `_timeText`, `lib/src/glass_date_picker.dart`), 24-hour when the phone is, so the summary and the pickers above it always agree. `intl` would add a dependency and could disagree with the kit's own text. |
| [scrollbars](https://flutterpro.design/details/md/scrollbars) | every page list | **declined**: a `CupertinoScrollbar` fades out on a timer after the scroll ends and keeps drawing frames, which breaks the kit's rule that sampling follows drawn frames (no timers) and the app's 0 frames at rest (perf baseline). |
| [bottom-nav-reselect](https://flutterpro.design/details/md/bottom-nav-reselect) | both tab bars | **declined (kit gap)**: tapping the current tab pops back to its first page (the kit's `GlassTabScaffold`, mirrored by the portrait host). Scrolling to the top too would need a hook the kit's landscape scaffold does not expose (its `onReselected` is internal); doing it in portrait only would make the two orientations differ, and the kit may not be modified. |
| [text-scale-factor](https://flutterpro.design/details/md/text-scale-factor) | the app root | **declined**: skill 19 (listed earlier in Section B) forbids clamping text app-wide. The layouts instead wrap and stack (`design_test` runs at 1.2×). |
| [shader-mask](https://flutterpro.design/details/md/shader-mask) | the sideways lists | **declined**: the kit forbids a `ShaderMask` around glass, and the Controls list holds glass. |
| [adaptive-date-picker](https://flutterpro.design/details/md/adaptive-date-picker) | Date | **declined**: the kit's `GlassDatePicker` is the widget this section shows (RULE 2). |
| [statusbar-tap-scroll](https://flutterpro.design/details/md/statusbar-tap-scroll) | — | **n/a**: no custom `ScrollController` on a page list. |

## Rules that do not apply

What's-new after an update, network images, swipe actions, notifications and timezones, "null" on screen (no nullable text is shown raw), Google Fonts, locale numbers (only counts and pt values), web boot, link previews, autofocus (no page has a single field), app version, page transitions on web, tapped tab into view (no scrolling tab strip), social links, status-bar fade (the kit's bars blur), image space (assets, precached), browser tab title, phone numbers and dial codes, keyboard actions (no forms), bottom-sheet and full-screen modal looks (the kit's sheets), amount limits, analytics.
