// Mini Glass — a showcase of the liquidum kit (Apple's Liquid Glass for
// Flutter, measured against UIKit), landscape-locked, for Android.
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:liquidum/liquidum.dart';

import 'app.dart';
import 'settings/settings_store.dart';

export 'app.dart' show MiniGlassApp;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(<DeviceOrientation>[
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  // As the kit's showcase does: load the glass shader ahead of time.
  await Glass.precache();
  // The Settings section's choices, as last saved.
  final SettingsStore store = await SettingsStore.load();
  runApp(MiniGlassApp(settings: store.settings));
}
