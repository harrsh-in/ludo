import 'dart:math';

import 'package:ludo/core/board_places.dart';
import 'package:ludo/core/widgets/pin_painter.dart';
import 'package:ludo/engine/board.dart';
import 'package:ludo/engine/ludo_match.dart';
import 'package:ludo/engine/seat.dart';
import 'package:ludo/engine/seat_color.dart';
import 'package:ludo/features/game/turn.dart';
import 'package:ludo/features/game/turn_phase.dart';
import 'package:material_ui/material_ui.dart';

typedef TokenId = (SeatColor color, int token);

// The square of each token, in board squares. Tokens on one square shrink and share it (docs/LUDO_UI_SPEC.md, screen 3).
Map<TokenId, Rect> tokenSpots(LudoMatch match) {
  final groups = <Offset, List<TokenId>>{};
  for (final seat in match.seats) {
    for (final (token, steps) in seat.tokens.indexed) {
      (groups[tokenPlace(seat.color, token, steps)] ??= []).add((
        seat.color,
        token,
      ));
    }
  }
  return {
    for (final MapEntry(key: center, value: group) in groups.entries)
      for (final (index, id) in group.indexed)
        id: _spot(center, index, group.length),
  };
}

// The squares a moving token passes, ending where it comes to rest. Empty unless one is moving.
List<Rect> walkOf(Turn turn) {
  if (turn case Turn(
    phase: TurnPhase.moving,
    :final token?,
    :final match,
    :final latest,
  )) {
    final color = match.activeSeat.color;
    final from = match.activeSeat.tokens[token];
    final to = latest.seats[match.activeSeatIndex].tokens[token];
    return [
      // Leaving the yard is one hop.
      for (var steps = from == yardSteps ? to : from + 1; steps < to; steps++)
        _spot(tokenPlace(color, token, steps), 0, 1),
      ?tokenSpots(latest)[(color, token)],
    ];
  }
  return const [];
}

// The token a tap at [place] picks: a legal one whose pin is nearest to it, at most [reach] away. Squares can be tiny, so a tap may land a little beside a pin.
int? tappedToken(LudoMatch match, Offset place, double reach) {
  double away(Seat seat, int token) =>
      (tokenPlace(seat.color, token, seat.tokens[token]) +
              pinBox.center -
              place)
          .distance;
  final nearest = [
    for (final seat in match.seats)
      for (var token = 0; token < seat.tokens.length; token++)
        away(seat, token),
  ].reduce(min);
  if (nearest > reach) return null;
  return match.legalMoves.keys
      .where((token) => away(match.activeSeat, token) == nearest)
      .firstOrNull;
}

Rect _spot(Offset center, int index, int count) {
  final columns = sqrt(count).ceil();
  // Two sit across from each other, which lets both be bigger.
  final isPair = count == 2;
  final size = isPair ? 0.58 : 1 / columns;
  final offset = isPair
      ? Offset(index * (1 - size), index * (1 - size))
      : Offset((index % columns) * size, (index ~/ columns) * size);
  return (center - const Offset(0.5, 0.5) + offset) & Size.square(size);
}
