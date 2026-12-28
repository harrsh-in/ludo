import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/core/online/online_socket.dart';

// The real socket, against a server on this computer.
void main() {
  test('signs in, talks and learns why it was closed', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final headers = Completer<HttpHeaders>();
    server.listen((request) async {
      headers.complete(request.headers);
      final peer = await WebSocketTransformer.upgrade(request);
      peer.listen((text) async {
        peer.add('heard $text');
        await peer.close(4002);
      });
    });

    final socket = openSocket('ws://127.0.0.1:${server.port}', 'secret');
    final messages = socket.messages.toList();
    socket.send('hello');
    expect(await messages, ['heard hello']);
    expect(socket.closeCode, 4002);
    expect((await headers.future).value('authorization'), 'Bearer secret');
    expect((await headers.future).value('x-ludo-protocol'), '1');
    socket.close();
  });

  test('a server that is not there ends the stream', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final port = server.port;
    await server.close();

    final socket = openSocket('ws://127.0.0.1:$port', 'secret');
    final errors = <Object>[];
    final done = Completer<void>();
    socket.messages.listen(
      (_) {},
      onError: (Object error) => errors.add(error),
      onDone: done.complete,
    );
    // An error thrown to nobody would fail the test too.
    await done.future;
    expect(errors, hasLength(1));
    expect(socket.closeCode, isNull);
  });
}
