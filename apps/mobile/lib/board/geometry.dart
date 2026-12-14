// Board geometry for the traditional 15 × 15 cross-shaped Ludo board. Pure functions, no Flutter imports, so the mapping from engine positions to cells is unit-testable.
//
// Coordinates are in cell units: cell (c, r) spans x in [c, c + 1] and y in [r, r + 1], x to the right and y downwards. Homes sit red top-left, green top-right, yellow bottom-right and blue bottom-left, so seat order 0–3 runs clockwise as in packages/rules/README.md. Each seat's layout is red's turned a quarter clockwise per seat.

import 'dart:math' as math;

import '../rules/engine.dart';

/// Cells across and down the board.
const int boardCells = 15;

/// A cell on the board grid.
typedef Cell = ({int col, int row});

/// Where a token is drawn: a square box centred on ([x], [y]) with side [size], all in cell units.
typedef Spot = ({double x, double y, double size});

/// One token placed on the board.
typedef PlacedToken = ({int seat, int token, Spot box});

// Red's first 13 track squares, from its start square to the square before green's start. The full track is these turned a quarter per seat.
const List<Cell> _redQuarter = [
  (col: 1, row: 6),
  (col: 2, row: 6),
  (col: 3, row: 6),
  (col: 4, row: 6),
  (col: 5, row: 6),
  (col: 6, row: 5),
  (col: 6, row: 4),
  (col: 6, row: 3),
  (col: 6, row: 2),
  (col: 6, row: 1),
  (col: 6, row: 0),
  (col: 7, row: 0),
  (col: 8, row: 0),
];

// Red's home column, positions 51–55.
const List<Cell> _redHomeColumn = [(col: 1, row: 7), (col: 2, row: 7), (col: 3, row: 7), (col: 4, row: 7), (col: 5, row: 7)];

// Centres of red's four yard spots, one per token.
const List<({double x, double y})> _redYard = [(x: 2, y: 2), (x: 4, y: 2), (x: 2, y: 4), (x: 4, y: 4)];

// Centre of red's finishing triangle inside the central 3 × 3 square.
const ({double x, double y}) _redFinish = (x: 6.55, y: 7.5);

/// Quarter turns clockwise that bring [viewSeat]'s home to the bottom-left corner, where each phone draws its own seat.
int viewTurns(int viewSeat) => (3 - viewSeat) % 4;

/// [cell] turned [quarters] quarter turns clockwise about the board centre.
Cell turnCell(Cell cell, int quarters) {
  var value = cell;
  for (var i = 0; i < quarters % 4; i++) {
    value = (col: boardCells - 1 - value.row, row: value.col);
  }
  return value;
}

/// [point] turned [quarters] quarter turns clockwise about the board centre.
({double x, double y}) turnPoint(({double x, double y}) point, int quarters) {
  var value = point;
  for (var i = 0; i < quarters % 4; i++) {
    value = (x: boardCells - value.y, y: value.x);
  }
  return value;
}

/// [spot] turned [quarters] quarter turns clockwise about the board centre.
Spot turnSpot(Spot spot, int quarters) {
  final centre = turnPoint((x: spot.x, y: spot.y), quarters);
  return (x: centre.x, y: centre.y, size: spot.size);
}

/// Cells of the 52 shared track squares, indexed by board square.
final List<Cell> trackCells = List.unmodifiable([
  for (var quarter = 0; quarter < Board.seats; quarter++)
    for (final cell in _redQuarter) turnCell(cell, quarter),
]);

/// Cells of a seat's home column, indexed by position minus 51.
List<Cell> homeColumnCells(int seat) => [for (final cell in _redHomeColumn) turnCell(cell, seat)];

/// Top-left cell of a seat's 6 × 6 yard.
Cell yardOrigin(int seat) => switch (seat % 4) {
  0 => (col: 0, row: 0),
  1 => (col: 9, row: 0),
  2 => (col: 9, row: 9),
  _ => (col: 0, row: 9),
};

/// Corners of a seat's finishing triangle in the central square, outer edge first, then the board centre.
List<({double x, double y})> finishTriangle(int seat) => [
  for (final point in const [(x: 6.0, y: 6.0), (x: 6.0, y: 9.0), (x: 7.5, y: 7.5)]) turnPoint(point, seat),
];

Spot _cellSpot(Cell cell) => (x: cell.col + 0.5, y: cell.row + 0.5, size: 1);

/// Where a single token stands, before overlapping tokens are grouped.
Spot tokenSpot(int seat, int token, int position) {
  if (position == Board.yard) {
    final centre = turnPoint(_redYard[token], seat);
    return (x: centre.x, y: centre.y, size: 1.2);
  }
  if (position == Board.home) {
    final centre = turnPoint(_redFinish, seat);
    return (x: centre.x, y: centre.y, size: 0.9);
  }
  final square = boardSquare(seat, position);
  if (square != null) return _cellSpot(trackCells[square]);
  return _cellSpot(homeColumnCells(seat)[position - Board.lastTrackStep - 1]);
}

/// Every token of [state] with its drawn box. Tokens that share a spot are shrunk into a grid inside it, ordered by seat then token, so each stays visible.
List<PlacedToken> placeTokens(GameState state) {
  final groups = <Spot, List<({int seat, int token})>>{};
  for (var seat = 0; seat < state.seats.length; seat++) {
    final tokens = state.seats[seat].tokens;
    for (var token = 0; token < tokens.length; token++) {
      groups.putIfAbsent(tokenSpot(seat, token, tokens[token]), () => []).add((seat: seat, token: token));
    }
  }
  return _grouped(groups);
}

/// Each member of [groups] in its spot, shrunk into a grid inside the spot when it shares it, in the order listed.
List<PlacedToken> _grouped(Map<Spot, List<({int seat, int token})>> groups) {
  final placed = <PlacedToken>[];
  for (final MapEntry(key: spot, value: members) in groups.entries) {
    var across = 1;
    while (across * across < members.length) {
      across++;
    }
    final side = spot.size / across;
    final left = spot.x - spot.size / 2;
    final top = spot.y - spot.size / 2;
    for (var i = 0; i < members.length; i++) {
      final member = members[i];
      final box = members.length == 1 ? spot : (x: left + side * (i % across + 0.5), y: top + side * (i ~/ across + 0.5), size: side);
      placed.add((seat: member.seat, token: member.token, box: box));
    }
  }
  return placed;
}

/// Where each of [tokens] of the seat to move in [state] would land with the current die, in its seat's unturned layout, for the faint destination outlines. Outlines that share a landing spot are shrunk into a grid inside it, ordered by token, so each number stays readable. Tokens with no move are left out.
List<PlacedToken> landingSpots(GameState state, Iterable<int> tokens) {
  final seat = state.turn;
  final positions = state.seats[seat].tokens;
  final groups = <Spot, List<({int seat, int token})>>{};
  for (final token in [...tokens]..sort()) {
    final to = moveTarget(positions[token], state.die);
    if (to == null) continue;
    groups.putIfAbsent(tokenSpot(seat, token, to), () => []).add((seat: seat, token: token));
  }
  return _grouped(groups);
}

/// How far from a ringed piece's centre a tap still picks it, in cells: about 48 dp across on a 360 dp phone.
const double tapReach = 1.0;

/// How much nearer, in cells, the closest ringed piece must be than any other in reach for a tap to pick it.
const double tapClearMargin = 0.5;

/// A ringed piece a tap may pick: its token, its position in its seat's count and its drawn box.
typedef TapTarget = ({int token, int position, Spot box});

/// The token a tap at [tap] picks among [ringed] pieces of the seat to move, or null when it picks none.
///
/// A tap picks the nearest ringed piece within [tapReach] of its centre. It picks none when another ringed piece shares that piece's place, since two pieces on one square cannot be told apart by a tap, or when another ringed piece in reach is not clearly farther. The piece buttons stay the way to choose then.
int? tapChoice(List<TapTarget> ringed, ({double x, double y}) tap) {
  double distance(TapTarget target) {
    final dx = target.box.x - tap.x;
    final dy = target.box.y - tap.y;
    return dx * dx + dy * dy;
  }

  final inReach = [
    for (final target in ringed)
      if (distance(target) <= tapReach * tapReach) (target: target, distance: math.sqrt(distance(target))),
  ]..sort((a, b) => a.distance.compareTo(b.distance));
  if (inReach.isEmpty) return null;
  final nearest = inReach.first;
  for (final other in inReach.skip(1)) {
    if (other.target.position == nearest.target.position) return null;
    if (other.distance < nearest.distance + tapClearMargin) return null;
  }
  return nearest.target.token;
}

/// Where a moving piece lands on each hop, in its seat's unturned layout: out of the yard is one hop onto the start square; otherwise one hop per square from [from] by [die].
List<Spot> hopPath(int seat, int token, int from, int die) {
  final to = moveTarget(from, die);
  if (to == null) return const [];
  if (from == Board.yard) return [tokenSpot(seat, token, to)];
  return [for (var position = from + 1; position <= to; position++) tokenSpot(seat, token, position)];
}
