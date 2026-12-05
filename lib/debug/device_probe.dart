import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

/// The phone's own numbers for one history entry (Fix Prompt 9, A7):
/// battery %, battery temperature in °C and the Android thermal status —
/// read over one platform channel (`MainActivity.kt`, Android's standard
/// BatteryManager + PowerManager APIs, no special permission).
///
/// Nothing here invents a SoC/CPU temperature: a normal app cannot read
/// one without root, `/sys/class/thermal` needs root too, and DevTools
/// does not show temperatures either. The user writes how it FEELS
/// (warm / hot + where) alongside the log.
///
/// Debug/profile only by construction: the only caller is the counter's
/// run finish, which never runs in release.
class DeviceProbe {
  DeviceProbe._();

  static const MethodChannel channel = MethodChannel('mini_glass/device');

  /// One reading, or null when the platform says nothing (a widget test
  /// without a handler, an old device) — the entry is still written, just
  /// without the battery line.
  static Future<DeviceReading?> read() async {
    try {
      final Object? raw = Platform.environment.containsKey('FLUTTER_TEST')
          ? await _readInTest()
          : await channel
                .invokeMethod<Object?>('read')
                .timeout(const Duration(milliseconds: 800));
      if (raw is! Map) {
        return null;
      }
      final Object? percent = raw['percent'];
      final Object? tempC = raw['tempC'];
      final Object? thermal = raw['thermal'];
      return DeviceReading(
        batteryPercent: percent is num ? percent.toDouble() : null,
        batteryTempC: tempC is num ? tempC.toDouble() : null,
        thermalStatus: thermal is String ? thermal : null,
      );
    } on TimeoutException {
      return null;
    } on Exception catch (error) {
      // MissingPluginException in tests, PlatformException on device —
      // a missing reading never breaks a run.
      debugPrint('[history] device reading unavailable: $error');
      return null;
    }
  }

  /// The widget-test path: a registered mock answers in microtasks and
  /// wins the race; without one the platform message would never be
  /// answered at all, so two completions race — the next DRAWN FRAME (a
  /// frame callback, answered 'no reading') and a zero-duration Timer
  /// (fired by the next elapse of any size). Whichever first; a test
  /// drains both before it ends (a pending Timer fails a test).
  static Future<Object?> _readInTest() {
    final Completer<Object?> completer = Completer<Object?>();
    void answer() {
      if (!completer.isCompleted) {
        completer.complete(null);
      }
    }

    SchedulerBinding.instance.addPostFrameCallback((Duration _) => answer());
    // A frame must be scheduled for that callback to run; tests pump one
    // after every interaction, and this is the test-only path.
    SchedulerBinding.instance.ensureVisualUpdate();
    Timer(Duration.zero, answer);
    channel.invokeMethod<Object?>('read').then(
      (Object? value) {
        if (!completer.isCompleted) {
          completer.complete(value);
        }
      },
      onError: (Object _) {
        if (!completer.isCompleted) {
          completer.complete(null);
        }
      },
    );
    return completer.future;
  }

  /// Writes [text] to a file the user can reach and send (Downloads on
  /// Android 10+, the app's own downloads folder below that) and returns
  /// where it went, or null. The report leaves the phone only when the
  /// user copies or sends it — nothing is ever uploaded from here (A9).
  static Future<String?> saveReport(String text) async {
    try {
      final Object? path = await channel
          .invokeMethod<Object?>(
            'saveReport',
            <String, Object?>{'text': text},
          )
          .timeout(const Duration(seconds: 3));
      return path is String ? path : null;
    } on TimeoutException {
      return null;
    } on Exception catch (error) {
      debugPrint('[history] save failed: $error');
      return null;
    }
  }
}

/// One battery/thermal reading; every field can be null (no data), never
/// invented.
class DeviceReading {
  const DeviceReading({
    this.batteryPercent,
    this.batteryTempC,
    this.thermalStatus,
  });

  final double? batteryPercent;
  final double? batteryTempC;

  /// none / light / moderate / severe / critical / emergency / shutdown
  /// (Android's PowerManager thermal status), or null when unreadable.
  final String? thermalStatus;
}
