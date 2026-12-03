import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'app_settings.dart';

/// Saves [AppSettings] with `shared_preferences`, so the Settings section's
/// choices survive a restart: loaded once at start-up, saved on every
/// change.
class SettingsStore {
  SettingsStore._(this._prefs, this.settings) {
    settings.addListener(_save);
  }

  static const String _key = 'mini_glass.settings.v1';

  final SharedPreferences _prefs;

  /// The settings, as last saved (defaults on the first run).
  final AppSettings settings;

  /// Loads the saved settings. If they can't be read, the app starts with
  /// the defaults rather than not at all.
  static Future<SettingsStore> load() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final AppSettings settings = AppSettings();
    final String? saved = prefs.getString(_key);
    if (saved != null) {
      try {
        final Object? map = jsonDecode(saved);
        if (map is Map<String, Object?>) settings.apply(map);
      } on FormatException {
        // A corrupt entry: keep the defaults; the next change rewrites it.
      }
    }
    return SettingsStore._(prefs, settings);
  }

  void _save() {
    _prefs.setString(_key, jsonEncode(settings.toMap()));
  }
}
