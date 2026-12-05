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
  if (!kReleaseMode) {
    // Round 8 (Fix Prompt 9, Phase A): the measurement instrument starts
    // with the app — the DevTools server behind the bubble, the VM
    // timeline recording, and the cold-launch history window (auto; the
    // entry lands when the app settles, no tap to start).
    unawaited(EmbeddedDevTools.start());
    RebuildCounter.startLaunch();
  }
  // The kit's shaders and the Settings section's choices, as last saved,
  // loaded at the same time: neither waits for the other.
  final Future<SettingsStore> loading = SettingsStore.load();
  await precacheShaders();
  final SettingsStore store = await loading;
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
