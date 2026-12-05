// Round 11, Phase 4: the VM recorder must not leak an old socket or leave
// an RPC waiter behind when its connection is replaced. These tests use a
// real local WebSocket and the production connect/listen/RPC path; they do
// not time a GPU or mock the behavior under test.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mini_glass/debug/vm_recorder.dart';

Future<HttpServer> _server(
  Future<void> Function(WebSocket socket) onSocket, {
  required void Function() onListen,
}) async {
  final HttpServer server = await HttpServer.bind(
    InternetAddress.loopbackIPv4,
    0,
  );
  server.listen((HttpRequest request) async {
    onListen();
    final WebSocket socket = await WebSocketTransformer.upgrade(request);
    try {
      await onSocket(socket);
    } finally {
      await socket.close();
    }
  });
  return server;
}

Future<WebSocket> _connect(HttpServer server) =>
    WebSocket.connect('ws://127.0.0.1:${server.port}/ws');

/// Answers the two launch-handshake RPCs, then holds later replies open.
/// The optional [onHeld] fires when the held request has arrived, so the
/// test never races a disconnect against the server receiving that call.
/// The read loop keeps consuming control frames while the reply is held:
/// otherwise the server could not answer the peer's close handshake.
Future<void> _handshakeThenHold(
  WebSocket socket, {
  void Function()? onHeld,
}) async {
  var requests = 0;
  await for (final dynamic data in socket) {
    final Map<String, Object?> request =
        (jsonDecode(data as String) as Map).cast<String, Object?>();
    requests++;
    if (requests <= 2) {
      socket.add(
        jsonEncode(<String, Object?>{
          'jsonrpc': '2.0',
          'id': request['id'],
          'result': <String, Object?>{},
        }),
      );
    } else {
      onHeld?.call();
    }
  }
}

void main() {
  test('replacing the VM socket cancels the old stream and fails its waiter',
      () async {
    final Completer<WebSocket> firstAccepted = Completer<WebSocket>();
    final Completer<WebSocket> secondAccepted = Completer<WebSocket>();
    final Completer<void> firstListening = Completer<void>();
    final Completer<void> secondListening = Completer<void>();
    final Completer<void> staleRequestSeen = Completer<void>();
    int connections = 0;
    final HttpServer server = await _server(
      (WebSocket socket) async {
        if (!firstAccepted.isCompleted) {
          firstAccepted.complete(socket);
          await _handshakeThenHold(
            socket,
            onHeld: () => staleRequestSeen.complete(),
          );
        } else {
          secondAccepted.complete(socket);
          await _handshakeThenHold(socket);
        }
      },
      onListen: () {
        connections++;
        if (connections == 1) {
          firstListening.complete();
        } else {
          secondListening.complete();
        }
      },
    );
    addTearDown(() async {
      await VmRecorder.disconnectForTest();
      await server.close(force: true);
    });

    final WebSocket first = await _connect(server);
    await firstListening.future;
    await VmRecorder.connectForTest(first);
    final WebSocket acceptedFirst = await firstAccepted.future;
    expect(VmRecorder.recording, isTrue);

    // One real RPC is held open by the first socket. Register its error
    // expectation before replacement completes it with an error.
    final Future<Object?> staleCall = VmRecorder.debugRpcForTest('getVM');
    final Future<void> staleFailure = expectLater(
      staleCall.timeout(const Duration(seconds: 1)),
      throwsA(
        isA<DevToolsRpcException>().having(
          (DevToolsRpcException error) => error.message,
          'message',
          contains('socket replaced'),
        ),
      ),
    );
    await staleRequestSeen.future;

    final Future<WebSocket> secondConnection = _connect(server);
    await secondListening.future;
    final WebSocket second = await secondConnection;
    await VmRecorder.connectForTest(second);
    await secondAccepted.future;

    await staleFailure;
    expect(VmRecorder.recording, isTrue);

    // The replacement socket received the same handshake and is live; the
    // old one closes without waiting for an application reply.
    await acceptedFirst.done.timeout(const Duration(seconds: 1));
    await VmRecorder.disconnectForTest();
    expect(VmRecorder.recording, isFalse);
  });

  test('disconnect fails an outstanding RPC instead of waiting for timeout',
      () async {
    final Completer<WebSocket> accepted = Completer<WebSocket>();
    final Completer<void> listening = Completer<void>();
    final Completer<void> requestSeen = Completer<void>();
    final HttpServer server = await _server(
      (WebSocket socket) async {
        accepted.complete(socket);
        await _handshakeThenHold(
          socket,
          onHeld: () => requestSeen.complete(),
        );
      },
      onListen: listening.complete,
    );
    addTearDown(() async {
      await VmRecorder.disconnectForTest();
      await server.close(force: true);
    });

    final WebSocket socket = await _connect(server);
    await listening.future;
    await VmRecorder.connectForTest(socket);
    final Future<Object?> waiting = VmRecorder.debugRpcForTest('getVM');
    await requestSeen.future;
    // Attach the error handler before disconnect completes the waiter.
    final Future<void> failure = expectLater(
      waiting.timeout(const Duration(seconds: 1)),
      throwsA(
        isA<DevToolsRpcException>().having(
          (DevToolsRpcException error) => error.message,
          'message',
          contains('disconnected'),
        ),
      ),
    );
    await VmRecorder.disconnectForTest();
    await failure;
    expect(VmRecorder.recording, isFalse);
    await (await accepted.future).done.timeout(const Duration(seconds: 1));
  });
}
