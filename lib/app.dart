// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';

import 'gradient/gradient.dart';
import 'settings/app_settings.dart';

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
        home: const _Home(),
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
        child: GradientClock(speed: s.speed, child: child),
      ),
    );
  }
}

class _Home extends StatelessWidget {
  const _Home();

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: AnimatedGradient(palette: AppScope.of(context).palette),
          ),
          const Center(child: Text('Mini Glass')),
        ],
      ),
    );
  }
}
