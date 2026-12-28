part of 'server_message.dart';

// An action the server could not do.
final class ErrorMessage extends ServerMessage {
  const ErrorMessage(this.code);

  final String code;
}
