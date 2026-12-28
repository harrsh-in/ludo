part of 'online_socket.dart';

class _IoSocket implements OnlineSocket {
  _IoSocket(String address, String token)
    : _channel = IOWebSocketChannel.connect(
        address,
        headers: apiHeaders(token),
        pingInterval: _pingEvery,
        connectTimeout: apiTimeLimit,
      ) {
    // A socket that cannot open ends [messages] too. Without this, its error would be thrown to nobody.
    _channel.ready.ignore();
  }

  final IOWebSocketChannel _channel;

  @override
  Stream<Object?> get messages => _channel.stream;

  @override
  int? get closeCode => _channel.closeCode;

  @override
  void send(String message) => _channel.sink.add(message);

  @override
  void close() => _channel.sink.close();
}
