import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import 'app_settings.dart';

const List<DeviceOrientation> _portrait = <DeviceOrientation>[
  DeviceOrientation.portraitUp,
];
const List<DeviceOrientation> _landscape = <DeviceOrientation>[
  DeviceOrientation.landscapeLeft,
  DeviceOrientation.landscapeRight,
];

/// The orientations [settings] allow: only the chosen one, or (rotating
/// with the device) the chosen one and the other.
List<DeviceOrientation> allowedOrientations(AppSettings settings) {
  final List<DeviceOrientation> chosen =
      settings.orientation == AppOrientation.portrait ? _portrait : _landscape;
  if (!settings.rotateWithDevice) {
    return chosen;
  }
  return <DeviceOrientation>[
    ...chosen,
    ...(identical(chosen, _portrait) ? _landscape : _portrait),
  ];
}

/// Applies the orientation settings to the system, at start-up and
/// whenever they change.
///
/// The app turns to the chosen orientation first (it opens in it), then,
/// when it rotates with the device, it is let go to follow the phone on the
/// next frame (Android: `SCREEN_ORIENTATION_USER`, which honors the
/// system's auto-rotate switch).
class OrientationSync {
  OrientationSync(this.settings) {
    _key = _keyOf(settings);
    settings.addListener(_changed);
  }

  final AppSettings settings;
  late (AppOrientation, bool) _key;

  static (AppOrientation, bool) _keyOf(AppSettings s) =>
      (s.orientation, s.rotateWithDevice);

  /// Turns the app to the chosen orientation, then lets it follow the
  /// device if it should.
  Future<void> apply() async {
    final List<DeviceOrientation> chosen =
        settings.orientation == AppOrientation.portrait
        ? _portrait
        : _landscape;
    await SystemChrome.setPreferredOrientations(chosen);
    if (settings.rotateWithDevice) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        SystemChrome.setPreferredOrientations(allowedOrientations(settings));
      });
      SchedulerBinding.instance.ensureVisualUpdate();
    }
  }

  void _changed() {
    final (AppOrientation, bool) key = _keyOf(settings);
    if (key != _key) {
      _key = key;
      apply();
    }
  }

  void dispose() => settings.removeListener(_changed);
}
