// Mini Glass — a showcase of the liquidum kit (Apple's Liquid Glass for
// Flutter, measured against UIKit), portrait or landscape, for Android.
import 'package:flutter/widgets.dart';
import 'package:liquidum/liquidum.dart';

import 'app.dart';
import 'settings/orientation.dart';
import 'settings/settings_store.dart';

export 'app.dart' show MiniGlassApp;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // As the kit's showcase does: load the glass shader ahead of time.
  await Glass.precache();
  // The Settings section's choices, as last saved.
  final SettingsStore store = await SettingsStore.load();
  // Portrait by default, turning with the phone (Settings → Orientation).
  await OrientationSync(store.settings).apply();
  runApp(MiniGlassApp(settings: store.settings));
}
