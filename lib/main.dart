// Mini Glass — a showcase of the liquidum kit (Apple's Liquid Glass for
// Flutter, measured against UIKit), portrait or landscape, for Android.
import 'dart:async';

import 'package:embedded_devtools/embedded_devtools.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'app.dart';
import 'debug/rebuild_counter.dart';
import 'design/tokens.dart';
import 'settings/orientation.dart';
import 'settings/settings_store.dart';

export 'app.dart' show MiniGlassApp;

Future<void> main() async {
  // Measurement-fix 1 (2026-12-05): the entry window's clock starts on
  // THIS line — the first line of main(), before the binding, before
  // anything — so the recorded window begins at the earliest
  // Dart-visible moment of the launch. No-op in release (kReleaseMode
  // is const, so the AOT compiler drops the call with everything else).
  RebuildCounter.armLaunchClock();
  WidgetsFlutterBinding.ensureInitialized();
  // A widget that fails to build shows a quiet line in a release build,
  // not a red or grey box (skill 21, friendly-error-view). Debug builds
  // and tests keep Flutter's own error widget, so a failure stays loud.
  if (kReleaseMode) {
    ErrorWidget.builder = (FlutterErrorDetails details) => const _ErrorView();
  }
  // kReleaseMode, NOT kDebugMode: kDebugMode is false in profile builds,
  // and profile is the build handed to the phone. The const guard lets the
  // AOT compiler drop all of it from release (A2).
  //
  // The DevTools server and its bubble are NOT measurement work: they
  // start regardless of the master toggle — with measurements OFF the
  // bubble stays as the static entry to settings (and the PC's
  // `dart devtools` keeps its connection), measurement-fix 3 + 2c.
  if (!kReleaseMode) {
    unawaited(EmbeddedDevTools.start());
  }
  // The kit's shaders and the background photo start loading now, in
  // parallel with the settings.
  final Future<void> shaders = precacheShaders();
  unawaited(precacheBackground());
  // The master toggle is read BEFORE any recording starts (measurement-
  // fix 3): `load` applies the stored map through `AppSettings._set`,
  // which hands it to `RebuildCounter` — a stored OFF means the launch
  // window and the frame callback never begin. The explicit call below
  // states the contract where it is enforced.
  final SettingsStore store = await SettingsStore.load();
  if (!kReleaseMode) {
    RebuildCounter.setMeasurementOn(store.settings.measurements);
    // The cold-launch window (auto; lands when the app settles) — a
    // no-op while the master switch is OFF.
    RebuildCounter.startLaunch();
  }
  await shaders;
  // Portrait by default, turning with the phone (Settings → Orientation).
  await OrientationSync(store.settings).apply();
  runApp(MiniGlassApp(settings: store.settings));
}

/// What a widget that failed to build shows in a release build.
class _ErrorView extends StatelessWidget {
  const _ErrorView();

  @override
  Widget build(BuildContext context) {
    const AppTokens t = AppTokens.standard;
    return Center(
      child: Padding(
        padding: EdgeInsets.all(t.space16),
        child: Text(
          'This part could not be shown.',
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr,
          style: TextStyle(
            fontSize: t.caption,
            fontWeight: t.regular,
            color: t.colors.gray,
          ),
        ),
      ),
    );
  }
}
