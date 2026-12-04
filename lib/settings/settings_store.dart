import 'dart:convert';

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_settings.dart';

/// Saves [AppSettings] with `shared_preferences`, so the Settings section's
/// choices survive a restart: loaded once at start-up, saved once a change
/// is done.
///
/// A slider in Settings changes a setting on every frame it is dragged.
/// Writing each of those (a JSON encoding and a platform write of the whole
/// preferences file) would put disk work on every frame of the drag, so a
/// change made with a finger down is saved when the last finger lifts; any
/// other change at the end of the frame it is drawn in; and anything not
/// yet saved when the app is hidden. No timer: it follows the pointer
/// events, the frames and the app's lifecycle, which happen anyway.
class SettingsStore {
  SettingsStore(this._prefs, this.settings) {
    settings.addListener(_changed);
    GestureBinding.instance.pointerRouter.addGlobalRoute(_pointer);
    _lifecycle = AppLifecycleListener(onHide: _save, onDetach: _save);
  }

  static const String _key = 'mini_glass.settings.v1';

  final SharedPreferences _prefs;

  /// The settings, as last saved (defaults on the first run).
  final AppSettings settings;

  late final AppLifecycleListener _lifecycle;
  final Set<int> _down = <int>{};
  bool _dirty = false;
  bool _waiting = false;

  /// Loads the saved settings. If they can't be read, the app starts with
  /// the defaults rather than not at all.
  static Future<SettingsStore> load() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return SettingsStore(prefs, read(prefs));
  }

  /// The settings saved in [prefs], or the defaults.
  static AppSettings read(SharedPreferences prefs) {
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
    return settings;
  }

  void _changed() {
    _dirty = true;
    if (_down.isEmpty && !_waiting) {
      // At the end of the frame that draws the change.
      _waiting = true;
      SchedulerBinding.instance.addPostFrameCallback((_) {
        _waiting = false;
        if (_down.isEmpty) {
          _save();
        }
      });
      SchedulerBinding.instance.ensureVisualUpdate();
    }
  }

  void _pointer(PointerEvent e) {
    if (e is PointerDownEvent) {
      _down.add(e.pointer);
    } else if (e is PointerUpEvent || e is PointerCancelEvent) {
      _down.remove(e.pointer);
      if (_down.isEmpty) {
        _save();
      }
    }
  }

  void _save() {
    if (!_dirty) {
      return;
    }
    _dirty = false;
    _prefs.setString(_key, jsonEncode(settings.toMap()));
  }

  /// Saves what is left and stops listening.
  void dispose() {
    _save();
    settings.removeListener(_changed);
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_pointer);
    _lifecycle.dispose();
  }
}
