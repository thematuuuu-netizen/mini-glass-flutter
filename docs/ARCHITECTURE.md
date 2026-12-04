# Architecture

This file follows skill 14 (Phase 2, "Layer Map & Dependency Rule") and skill 08.

## Structure

The app is a showcase of the liquidum kit: 10 tabbed sections over an animated gradient. It has no network or domain data. Its only data is the user's settings.

| Layer | Where | What |
|---|---|---|
| Entry | `main.dart`, `app.dart` | Loads the kit's shaders and the settings at the same time, sets the orientation and builds the app; precaches the photos once the launch rests |
| Shell | `shell.dart` | The tabs: the portrait two-row bar or the landscape kit scaffold, and the gradient layer |
| Views | `sections/*.dart` | One page per tab, built only from kit widgets and `widgets/` |
| Shared UI | `widgets/`, `design/tokens.dart` | Page scaffolding, rows, photos, tab scope, culling (`Dormant`), the activity gate, the repaint rules, and the tokens |
| View model | `settings/app_settings.dart` | `AppSettings` (a `ChangeNotifier`), shared through `AppScope` |
| Repository | `settings/settings_store.dart` | `SettingsStore`: loads and saves `AppSettings` through `shared_preferences` |
| Gradient | `gradient/` | The background: a clock, a palette and one painter |

## Layer Map & Dependency Rule

Dependencies point down: entry → shell → views → shared UI and view model. The repository is only reached from the entry point.

| Violation | Location | Fix | Status |
|---|---|---|---|
| Views imported the shell, which imports the views (a cycle) | `sections/glass_section.dart`, `search_section.dart`, `tab_bar_section.dart` → `shell.dart` | `Tabs` moved to `widgets/tab_scope.dart` | Fixed (P2-5) |

## Decision Log

- **Folder layout kept** (skill 08, Phase 5 of the master prompt). Skill 08's `data/ domain/ ui/features/` layout fits apps with repositories of domain data. Here, the one model (`AppSettings`), its one repository (`SettingsStore`) and the views are already separate. Moving 31 files into new folders would be a structure-only rewrite of working code, which the master prompt says not to do.
- **One settings notifier kept.** See `docs/PERFORMANCE.md`, Profile Findings: narrowing it needs a measurement first.

## Platform paths: liquidum on iPhone vs Android (Fix Prompt 7, Phase 3)

Read from the liquidum 1.0.3 repo: README (Platforms, Requirements and limits), AGENTS.md (Rendering and performance), `lib/`, `example/` and `doc/`. The kit's glass is one Dart and shader path on both platforms. The iOS-only code lives only in the example's comparison harnesses.

| Difference | iOS (the kit) | Android (the kit) | This app (Android, Impeller, arm64-v8a) |
|---|---|---|---|
| Renderer | Impeller on Metal | Impeller on Vulkan, or OpenGL ES ("supported, with the same glass and shaders") | Android's default Impeller. No backend is forced: no `EnableImpeller` / backend meta-data in `AndroidManifest.xml`, the same as the kit example's manifest |
| Refraction | `ImageFilter.shader` | The same | The same. Other renderers (Skia, web) get the plain frosted fallback (`isShaderFilterSupported`) |
| Apple's own glass (`UiKitView` `liquidum/native_glass`, `native_tab_bar`) | Only in the example's comparison harness (`native_glass.dart`, `native_tab_bar.dart`: `isAvailable` only on iOS) | Not available | **Not used.** iOS-only, a harness for comparing with UIKit |
| SF Symbols (`example/lib/sf_symbol.dart`, platform channel `liquidum/sf_symbols`, read from UITabBar) | Example only, iOS | Not available | **Not used.** The app's tab icons are `CupertinoIcons` (static, as the kit asks) |
| Reduce Transparency | Not reported by Flutter; the README suggests a platform channel reading `UIAccessibility.isReduceTransparencyEnabled` | No kit guidance | Passed in from the Settings switch (`reduceTransparency:`), the kit's `pass it in` rule |
| Shader loading | `await Glass.precache()` (showcase); `await GlassTabBar.precache()` (comparison harness) | The same (shared code) | Both, together, before `runApp` (R6-2) |
| Backdrop sampling, springs, sizes, accessibility | Shared code, measured against UIKit | The same | The kit's defaults, unchanged |
| SkSL warm-up (`--cache-sksl`, `ShaderWarmUp`) | None in the kit (Skia-only, dead under Impeller) | None | None in this repo (searched `lib/`, `android/`, `.github/`): nothing to remove |

The Android path is the kit's shared path with Impeller's Android backends. Nothing iOS-only is copied onto Android.
