// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';

import 'gradient/gradient.dart';
import 'settings/app_settings.dart';
import 'shell.dart';
import 'widgets/activity.dart';

/// The app: the settings over everything, one gradient clock for every
/// page, and the accessibility settings applied as the kit reads them
/// (from `MediaQuery`).
class MiniGlassApp extends StatefulWidget {
  const MiniGlassApp({super.key, this.settings});

  /// The settings (loaded at start-up); fresh defaults when null.
  final AppSettings? settings;

  @override
  State<MiniGlassApp> createState() => _MiniGlassAppState();
}

class _MiniGlassAppState extends State<MiniGlassApp> {
  late final AppSettings _settings = widget.settings ?? AppSettings();

  @override
  void dispose() {
    if (widget.settings == null) {
      _settings.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      settings: _settings,
      child: CupertinoApp(
        title: 'Mini Glass',
        debugShowCheckedModeBanner: false,
        builder: (BuildContext context, Widget? child) =>
            _Environment(child: child!),
        home: const Shell(),
      ),
    );
  }
}

/// Applies the appearance, direction and accessibility settings on top of
/// the system's, and runs the gradients' clock.
class _Environment extends StatelessWidget {
  const _Environment({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final AppSettings s = AppScope.of(context);
    final MediaQueryData media = MediaQuery.of(context);
    return MediaQuery(
      data: media.copyWith(
        platformBrightness: s.appearance ?? media.platformBrightness,
        disableAnimations: s.reduceMotion || media.disableAnimations,
        highContrast: s.increaseContrast || media.highContrast,
        boldText: s.boldText || media.boldText,
      ),
      child: Directionality(
        textDirection: s.rtl ? TextDirection.rtl : TextDirection.ltr,
        // The gradient moves only while something moves (a moving finger,
        // or a scroll): at rest, and under a resting finger, the app draws
        // no frames, as the kit's showcase. Speed 0 holds it still.
        child: Activity(
          builder: (BuildContext context, bool active, Widget child) =>
              GradientClock(
                speed: s.speed > 0 ? s.speed : 1,
                running: s.gradient && active && s.speed > 0,
                child: child,
              ),
          child: child,
        ),
      ),
    );
  }
}
