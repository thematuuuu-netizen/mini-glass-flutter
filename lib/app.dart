import 'dart:async';
import 'dart:ui' as ui show FragmentProgram;

// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:embedded_devtools/embedded_devtools.dart';
import 'package:liquidum/liquidum.dart';

// ignore: deprecated_member_use
import 'package:flutter/material.dart' show Theme;

import 'debug/history_panel.dart';
import 'debug/rebuild_counter.dart';
import 'design/tokens.dart';
import 'settings/app_settings.dart';
import 'shell.dart';
import 'widgets/art.dart';
import 'widgets/backdrop_keep_alive.dart';

/// Loads the kit's shaders before the first frame: the glass's
/// (`Glass.precache()`), the tab bar's (`GlassTabBar.precache()`) and the
/// remaining kit fragment programs (`lens.frag`, `vibrant.frag`,
/// `scroll_edge.frag`, `popover_shadow.frag`) so none compiles on first show.
Future<void> precacheShaders() => Future.wait(<Future<Object?>>[
  Glass.precache(),
  GlassTabBar.precache(),
  ui.FragmentProgram.fromAsset('packages/liquidum/shaders/lens.frag'),
  ui.FragmentProgram.fromAsset('packages/liquidum/shaders/vibrant.frag'),
  ui.FragmentProgram.fromAsset('packages/liquidum/shaders/scroll_edge.frag'),
  ui.FragmentProgram.fromAsset(
    'packages/liquidum/shaders/popover_shadow.frag',
  ),
]);

/// Starts decoding the background photo (`milky_way`) at startup, capped to
/// the display's physical size when the source asset is oversized, using the
/// same [ImageCache] key that [Photo] resolves on the first frame.
Future<void> precacheBackground() {
  final views = WidgetsBinding.instance.platformDispatcher.views;
  if (views.isEmpty) {
    return Future<void>.value();
  }
  final view = views.first;
  final ImageProvider provider = backgroundAsset(view.physicalSize);
  final Completer<void> done = Completer<void>();
  final ImageStream stream = provider.resolve(
    ImageConfiguration(
      bundle: rootBundle,
      devicePixelRatio: view.devicePixelRatio,
    ),
  );
  late final ImageStreamListener listener;
  void finish() {
    if (!done.isCompleted) {
      done.complete();
    }
    SchedulerBinding.instance.addPostFrameCallback((_) {
      stream.removeListener(listener);
    });
  }

  listener = ImageStreamListener(
    (ImageInfo info, bool sync) {
      info.dispose();
      finish();
    },
    onError: (Object error, StackTrace? stack) {
      finish();
    },
  );
  stream.addListener(listener);
  return done.future;
}

/// The app: the settings over everything, the background photo behind
/// every page, and the accessibility settings applied as the kit reads
/// them (from `MediaQuery`).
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
  void initState() {
    super.initState();
    SchedulerBinding.instance.addPostFrameCallback(_precacheAtRest);
  }

  // Every photo decoded ahead of time, so none pops in as its section first
  // shows it (skill 21, precache-icons: all asset images). But not during
  // the launch: the first screen (Glass) shows no photo, and 23 MB of
  // decoding would compete with its first frames. So after each drawn
  // frame, until one leaves no frame to follow (the launch has come to
  // rest), then once. No timer: it follows the frames drawn anyway.
  void _precacheAtRest(Duration _) {
    if (!mounted) {
      return;
    }
    if (SchedulerBinding.instance.hasScheduledFrame) {
      SchedulerBinding.instance.addPostFrameCallback(_precacheAtRest);
      return;
    }
    for (final String name in photoNames) {
      precacheImage(photoAsset(name), context);
    }
    for (final String name in thumbnailNames) {
      precacheImage(thumbnailAsset(name), context);
    }
  }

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
      // The design tokens (`context.tokens`), above the app so its own
      // `CupertinoTheme` still decides every Cupertino and kit look.
      child: Theme(
        data: AppTokens.theme,
        child: CupertinoApp(
          title: 'Mini Glass',
          debugShowCheckedModeBanner: false,
          builder: (BuildContext context, Widget? child) {
            final Widget body = _Environment(
              child: BackdropParkingScope(
                child: RebuildCounter.wrap(child!),
              ),
            );
            // The DevTools bubble and the history panel are the QA surface
            // of Round 8 (Fix Prompt 9, A2): debug/profile only. The const
            // kReleaseMode guard returns the release tree exactly as it
            // was — no bubble, no panel — and lets the AOT compiler drop
            // them entirely.
            if (kReleaseMode) {
              return body;
            }
            return EmbeddedDevToolsOverlay(
              child: RebuildHistoryPanel(child: body),
            );
          },
          home: const Shell(),
        ),
      ),
    );
  }
}

/// Applies the appearance, direction and accessibility settings on top of
/// the system's.
class _Environment extends StatelessWidget {
  const _Environment({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    RebuildCounter.record(_Environment);
    final AppSettings s = AppScope.of(context);
    final Widget body = Directionality(
      textDirection: s.rtl ? TextDirection.rtl : TextDirection.ltr,
      // Round 8, Phase B: no gradient clock and no Activity wrapper —
      // the background is a static photo, so nothing animates at rest
      // and the kit's own frame-driven rules are the whole story. The
      // one thing kept from that wrapper is the scroll measurement
      // window (Fix Prompt 9, A11): any real scroll opens the counter's
      // `scroll` run, wherever the notification comes from.
      child: NotificationListener<ScrollNotification>(
        onNotification: (ScrollNotification n) {
          if (n is ScrollUpdateNotification && (n.scrollDelta ?? 0) != 0) {
            RebuildCounter.flow('scroll');
          }
          return false;
        },
        child: child,
      ),
    );
    // Keep `_Environment` unsubscribed from `MediaQuery` and pass `body`
    // pre-built into `_SettingsMediaQuery`, preserving constant widget-tree
    // depth when Settings toggles while ensuring keyboard `viewInsets` frames
    // never rebuild `_Environment`, `Shell`, `TwoRowTabScaffold`, or tabs.
    return _SettingsMediaQuery(
      appearance: s.appearance,
      reduceMotion: s.reduceMotion,
      increaseContrast: s.increaseContrast,
      boldText: s.boldText,
      child: body,
    );
  }
}

class _SettingsMediaQuery extends StatelessWidget {
  const _SettingsMediaQuery({
    required this.appearance,
    required this.reduceMotion,
    required this.increaseContrast,
    required this.boldText,
    required this.child,
  });

  final Brightness? appearance;
  final bool reduceMotion;
  final bool increaseContrast;
  final bool boldText;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final MediaQueryData media = MediaQuery.of(context);
    return MediaQuery(
      data: media.copyWith(
        platformBrightness: appearance ?? media.platformBrightness,
        disableAnimations: reduceMotion || media.disableAnimations,
        highContrast: increaseContrast || media.highContrast,
        boldText: boldText || media.boldText,
      ),
      child: child,
    );
  }
}
