part of 'server_message.dart';

final class TurnMessage extends GameMessage {
  const TurnMessage({
    required this.version,
    required this.phase,
    required this.match,
    required this.after,
    required this.token,
    required this.die,
    required this.wait,
    required this.timeLeft,
    required this.isBotPlaying,
    required super.hostId,
    required super.people,
  });

  final int version;
  final TurnPhase phase;
  final LudoMatch match;
  final LudoMatch? after;
  final int? token;
  final int? die;
  // What is left of this step, or null while it waits for a tap.
  final Duration? wait;
  // What is left of the time for that tap.
  final Duration? timeLeft;
  final bool isBotPlaying;

  // This step with another time left for it, or for a tap.
  TurnMessage copyWith({Duration? wait, Duration? timeLeft}) => TurnMessage(
    version: version,
    phase: phase,
    match: match,
    after: after,
    token: token,
    die: die,
    wait: wait ?? this.wait,
    timeLeft: timeLeft ?? this.timeLeft,
    isBotPlaying: isBotPlaying,
    hostId: hostId,
    people: people,
  );
}
