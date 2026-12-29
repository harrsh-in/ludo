import 'package:ludo/engine/ludo_match.dart';
import 'package:ludo/engine/roll_outcome.dart';
import 'package:ludo/engine/seat.dart';
import 'package:ludo/engine/seat_color.dart';

const red = SeatColor.red;
const green = SeatColor.green;
const yellow = SeatColor.yellow;
const blue = SeatColor.blue;
const _home = [56, 56, 56, 56];

// Every token not named is in its yard.
LudoMatch matchOf({
  Map<SeatColor, List<int>> tokens = const {},
  Map<SeatColor, int> ranks = const {},
  Set<SeatColor> bots = const {},
  Map<SeatColor, String> names = const {},
  SeatColor turn = red,
  int consecutiveSixes = 0,
  int? die,
}) => LudoMatch(
  seats: [
    for (final color in SeatColor.values)
      Seat(
        color: color,
        name: names[color] ?? color.label,
        isBot: bots.contains(color),
        tokens: tokens[color] ?? Seat.inYard,
        rank: ranks[color],
      ),
  ],
  activeSeatIndex: turn.index,
  consecutiveSixes: consecutiveSixes,
  die: die,
);

// Red has rolled the 1 it needs to finish third, which ends the match.
final lastMove = matchOf(
  die: 1,
  tokens: {
    red: [55, 56, 56, 56],
    green: _home,
    yellow: _home,
  },
  ranks: {green: 1, yellow: 2},
);

// A game that is over, Green first. Blue never got a token out.
LudoMatch finishedMatch({Set<SeatColor> bots = const {}}) {
  return matchOf(
    bots: bots,
    tokens: {red: _home, green: _home, yellow: _home},
    ranks: {green: 1, yellow: 2, red: 3, blue: 4},
  );
}

// Rolls [die] and moves [token], or passes the turn when nothing can move.
LudoMatch play(LudoMatch match, int die, [int token = 0]) {
  final rolled = match.roll(die);
  return rolled.outcome == RollOutcome.canMove
      ? rolled.move(token)
      : rolled.passTurn();
}

List<int> tokensOf(LudoMatch match, SeatColor color) =>
    match.seats[color.index].tokens;
