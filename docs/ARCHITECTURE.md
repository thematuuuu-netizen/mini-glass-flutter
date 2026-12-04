# Architecture

This file follows skill 14 (Phase 2, "Layer Map & Dependency Rule") and skill 08.

## Structure

The app is a showcase of the liquidum kit: 10 tabbed sections over an animated gradient. It has no network or domain data. Its only data is the user's settings.

| Layer | Where | What |
|---|---|---|
| Entry | `main.dart`, `app.dart` | Loads the settings, sets the orientation, precaches the photos and builds the app |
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
