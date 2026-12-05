import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:flutter/foundation.dart';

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
/// no VM service and is skipped outright; tests are skipped too (no
/// service there, and its timers would fail the run).
class VmRecorder {
  VmRecorder._();

  static WebSocket? _socket;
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
      _socket = socket;
      socket.listen(
        _onMessage,
        onDone: () => _socket = null,
        onError: (Object _) => _socket = null,
        cancelOnError: true,
      );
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
    } catch (error) {
      _socket = null;
      debugPrint('[history] VM auto-record unavailable: $error');
    }
  }

  static void _onMessage(dynamic data) {
    if (data is! String) {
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
    socket.add(
      jsonEncode(<String, Object?>{
        'jsonrpc': '2.0',
        'id': id,
        'method': method,
        'params': params,
      }),
    );
    try {
      return await completer.future.timeout(timeout);
    } on TimeoutException {
      _pending.remove(id);
      rethrow;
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
