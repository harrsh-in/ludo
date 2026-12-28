import 'package:ludo/core/online/api_client.dart';
import 'package:web_socket_channel/io.dart';

part 'io_socket.dart';

// Short, so a lost network is seen while the game is still waiting.
const _pingEvery = Duration(seconds: 10);

// What the app needs of a web socket.
abstract interface class OnlineSocket {
  // Ends when the socket closes, or cannot open.
  Stream<Object?> get messages;
  // Why it closed, once [messages] ended.
  int? get closeCode;
  void send(String message);
  void close();
}

// How a socket to the server is opened, signed in with [token]. Only tests replace it.
OnlineSocket Function(String address, String token) openSocket = _IoSocket.new;
