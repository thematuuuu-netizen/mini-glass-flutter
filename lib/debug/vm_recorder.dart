import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:flutter/foundation.dart'
    show debugPrint, kReleaseMode, visibleForTesting;

/// The launch's Timeline half (Fix Prompt 9, A4): at cold launch this
/// connects to the app's OWN VM service over a local websocket — the same
/// service the embedded_devtools bubble proxies — clears the timeline
/// buffer, and turns on the VM's recording, so the bubble's DevTools
/// Performance has the launch in it without a PC attached. At the end of
/// the launch window it pulls `getCpuSamples` for exactly that window and
/// hands the top methods to the history entry.
///
/// Every step is best effort and failure is reported, never assumed: a
/// service that does not answer logs one line and the entry is written
/// without the CPU line (`vmAutoRecord` says which happened). Release has
/// no VM service and is skipped outright; the real connection path is
/// skipped in widget tests. [connectForTest] exercises the same lifecycle
/// over a caller-supplied local WebSocket without a VM service.
class VmRecorder {
  VmRecorder._();

  static WebSocket? _socket;
  static StreamSubscription<dynamic>? _subscription;
  static int _nextId = 0;
  static final Map<int, Completer<Object?>> _pending = <int, Completer<Object?>>{};
  static DateTime? _launchStart;

  /// Whether auto-recording actually reached the VM service — the history
  /// entry prints this fact instead of claiming success.
  static bool get recording => _socket != null;

  /// Called once from `main()` before the first frame: a fresh timeline
  /// buffer for the launch, then recording on. [since] is the entry
  /// window's wall stamp (armed at `main()`'s first line) so the CPU
  /// window matches the history window exactly.
  static Future<void> beginLaunch({DateTime? since}) async {
    if (kReleaseMode || Platform.environment.containsKey('FLUTTER_TEST')) {
      return;
    }
    _launchStart = since ?? DateTime.now();
    try {
      final developer.ServiceProtocolInfo info =
          await developer.Service.getInfo()
              .timeout(const Duration(seconds: 2));
      final Uri? http = info.serverUri;
      if (http == null) {
        return;
      }
      // The websocket lives beside the http uri, at `<path>ws` — the same
      // rule embedded_devtools' VmServiceInfo uses for its proxy.
      final String path =
          http.path.endsWith('/') ? '${http.path}ws' : '${http.path}/ws';
      final Uri ws = Uri(
        scheme: 'ws',
        host: http.host,
        port: http.port,
        path: path,
      );
      final WebSocket socket = await WebSocket.connect(
        ws.toString(),
      ).timeout(const Duration(seconds: 3));
      await _attach(socket);
      await _startTimeline();
    } catch (error) {
      await _disconnect();
      debugPrint('[history] VM auto-record unavailable: $error');
    }
  }

  /// Connects an already-open socket and starts the launch timeline.
  ///
  /// This is the real connection lifecycle, not a mock of its replies: it
  /// installs the stream listener, fails any calls left on an older socket,
  /// then issues the same `clearVMTimeline` and `setVMTimelineFlags` RPCs.
  /// Tests use it with a local WebSocket; production uses [beginLaunch].
  @visibleForTesting
  static Future<void> connectForTest(
    WebSocket socket, {
    DateTime? since,
  }) async {
    _launchStart = since ?? DateTime.now();
    await _attach(socket);
    await _startTimeline();
  }

  static Future<void> _attach(WebSocket socket) async {
    final WebSocket? previous = _socket;
    _socket = socket;
    if (previous != null && !identical(previous, socket)) {
      _failPending(
        const DevToolsRpcException('VM service socket replaced'),
      );
      final StreamSubscription<dynamic>? old = _subscription;
      _subscription = null;
      if (old != null) {
        try {
          await old.cancel();
        } on Exception {
          // The old stream may already be gone; it is no longer owned.
        }
      }
      // Do not make a reconnect wait for the old peer's close handshake.
      // The old subscription is already cancelled; close is best effort.
      unawaited(_closeSocket(previous));
    }
    final StreamSubscription<dynamic> subscription = socket.listen(
      (dynamic data) => _onMessage(socket, data),
      onDone: () => _onClosed(socket),
      onError: (Object _) => _onClosed(socket),
      cancelOnError: true,
    );
    _subscription = subscription;
  }

  static Future<void> _startTimeline() async {
    await _rpc('clearVMTimeline', <String, Object?>{});
    try {
      // The streams DevTools' own Record button keeps, so the numbers
      // look the same whether recording started there or here.
      await _rpc('setVMTimelineFlags', <String, Object?>{
        'recordTimeline': true,
        'recordedStreams': <String>[
          'Dart',
          'Embedder',
          'GC',
          'Isolate',
          'VM',
          'Compiler',
          'API',
          'Debugger',
        ],
      });
    } on Exception {
      // Some VMs accept only the flag; retry without the stream list.
      await _rpc('setVMTimelineFlags', <String, Object?>{
        'recordTimeline': true,
      });
    }
    debugPrint('[history] VM timeline auto-recording from cold launch');
  }

  static void _onClosed(WebSocket socket) {
    if (!identical(_socket, socket)) {
      return;
    }
    _socket = null;
    _subscription = null;
    _failPending(const DevToolsRpcException('VM service socket closed'));
  }

  /// Closes the owned socket and completes every outstanding RPC. Safe to
  /// call more than once; a late reply from the old stream cannot resolve
  /// a newer call because its id is no longer in the pending map.
  @visibleForTesting
  static Future<void> disconnectForTest() async {
    await _disconnect();
  }

  /// Exposes one real RPC to the lifecycle tests. The production CPU path
  /// uses this same method, so a failed waiter proves the production
  /// pending-call cleanup rather than a test-only simulation.
  @visibleForTesting
  static Future<Object?> debugRpcForTest(
    String method, {
    Map<String, Object?> params = const <String, Object?>{},
  }) => _rpc(method, params);

  static Future<void> _disconnect() async {
    final WebSocket? socket = _socket;
    final StreamSubscription<dynamic>? subscription = _subscription;
    _socket = null;
    _subscription = null;
    _failPending(const DevToolsRpcException('VM service disconnected'));
    if (subscription != null) {
      try {
        await subscription.cancel();
      } on Exception {
        // A stream that already closed is already released.
      }
    }
    if (socket != null) {
      try {
        await socket.close();
      } on Exception {
        // Already gone: disconnection is still complete.
      }
    }
  }

  static Future<void> _closeSocket(WebSocket socket) async {
    try {
      await socket.close();
    } on Exception {
      // Already gone: disconnection is still complete.
    }
  }

  static void _failPending(DevToolsRpcException error) {
    if (_pending.isEmpty) {
      return;
    }
    final List<Completer<Object?>> waiting = _pending.values.toList();
    _pending.clear();
    for (final Completer<Object?> completer in waiting) {
      if (!completer.isCompleted) {
        completer.completeError(error);
      }
    }
  }

  static void _onMessage(WebSocket source, dynamic data) {
    if (!identical(_socket, source) || data is! String) {
      return;
    }
    try {
      final Object? decoded = jsonDecode(data);
      if (decoded is! Map) {
        return;
      }
      final Object? id = decoded['id'];
      if (id is! int) {
        return; // an event frame, not a reply
      }
      final Completer<Object?>? completer = _pending.remove(id);
      if (completer == null) {
        return;
      }
      final Object? error = decoded['error'];
      if (error != null) {
        final Object? message =
            error is Map ? error['message'] ?? error : error;
        completer.completeError(DevToolsRpcException('$message'));
      } else {
        completer.complete(decoded['result']);
      }
    } catch (error) {
      debugPrint('[history] VM reply unreadable: $error');
    }
  }

  static Future<Object?> _rpc(
    String method,
    Map<String, Object?> params, {
    Duration timeout = const Duration(seconds: 3),
  }) async {
    final WebSocket? socket = _socket;
    if (socket == null) {
      throw const DevToolsRpcException('VM service not connected');
    }
    final int id = ++_nextId;
    final Completer<Object?> completer = Completer<Object?>();
    _pending[id] = completer;
    try {
      socket.add(
        jsonEncode(<String, Object?>{
          'jsonrpc': '2.0',
          'id': id,
          'method': method,
          'params': params,
        }),
      );
      return await completer.future.timeout(timeout);
    } finally {
      // Also removes a completed call, and removes a timed-out call so a
      // late reply cannot leave an unobserved completer in the map.
      _pending.remove(id);
    }
  }

  /// The launch window's top CPU methods as the panel prints them — empty
  /// when the profiler is off or the service is gone (then the entry says
  /// the recording was unavailable instead of inventing methods).
  static Future<List<String>> launchCpuTop() async {
    final DateTime? start = _launchStart;
    if (_socket == null || start == null) {
      return const <String>[];
    }
    try {
      final Object? vm = await _rpc('getVM', <String, Object?>{});
      final List<Object?> isolates = vm is Map && vm['isolates'] is List
          ? List<Object?>.from(vm['isolates'] as List)
          : const <Object?>[];
      String? isolateId;
      for (final Object? iso in isolates) {
        if (iso is Map && iso['name'] == 'main') {
          isolateId = iso['id'] as String?;
          break;
        }
      }
      if (isolateId == null && isolates.isNotEmpty) {
        final Object? first = isolates.first;
        if (first is Map) {
          isolateId = first['id'] as String?;
        }
      }
      if (isolateId == null) {
        return const <String>[];
      }
      final int now = DateTime.now().microsecondsSinceEpoch;
      final int origin = start.microsecondsSinceEpoch;
      final Object? samples = await _rpc('getCpuSamples', <String, Object?>{
        'isolateId': isolateId,
        'timeOriginMicros': origin,
        'timeExtentMicros': (now - origin).clamp(1, 1 << 40),
      });
      return topMethodsFrom(samples);
    } on Exception catch (error) {
      debugPrint('[history] launch CPU samples unavailable: $error');
      return const <String>[];
    }
  }

  /// A `getCpuSamples` result → the panel's top lines,
  /// `Owner.method (n samples)`. Every function on a sampled stack counts,
  /// the way a top-down profile counts it. Pure, so the test can prove the
  /// aggregation without a phone.
  static List<String> topMethodsFrom(Object? result, {int take = 10}) {
    if (result is! Map) {
      return const <String>[];
    }
    final Object? functionsRaw = result['functions'];
    final Object? samplesRaw = result['samples'];
    if (functionsRaw is! List || samplesRaw is! List) {
      return const <String>[];
    }
    final Map<int, String> names = <int, String>{};
    for (final Object? f in functionsRaw) {
      if (f is! Map) {
        continue;
      }
      final Object? id = f['id'];
      if (id is! int) {
        continue;
      }
      final String name = f['name']?.toString() ?? 'unknown';
      final String? owner = f['ownerName']?.toString();
      names[id] = owner == null || owner.isEmpty ? name : '$owner.$name';
    }
    final Map<String, int> counts = <String, int>{};
    for (final Object? sample in samplesRaw) {
      if (sample is! Map) {
        continue;
      }
      final Object? stack = sample['stack'];
      if (stack is! List) {
        continue;
      }
      for (final Object? functionId in stack) {
        if (functionId is! int) {
          continue;
        }
        final String? name = names[functionId];
        if (name == null) {
          continue;
        }
        counts[name] = (counts[name] ?? 0) + 1;
      }
    }
    final List<MapEntry<String, int>> sorted = counts.entries.toList()
      ..sort(
        (MapEntry<String, int> a, MapEntry<String, int> b) =>
            b.value.compareTo(a.value),
      );
    return <String>[
      for (final MapEntry<String, int> e in sorted.take(take))
        '${e.key} (${e.value} ${e.value == 1 ? 'sample' : 'samples'})',
    ];
  }
}

/// One VM-service call that said no (or never said yes).
class DevToolsRpcException implements Exception {
  const DevToolsRpcException(this.message);

  final String message;

  @override
  String toString() => 'DevToolsRpcException: $message';
}
