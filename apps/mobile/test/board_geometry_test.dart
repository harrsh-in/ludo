import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/board/geometry.dart';
import 'package:ludo/rules/engine.dart';

GameState stateWith(List<List<int>> tokens) => GameState(
  turn: 0,
  phase: Phase.roll,
  die: 0,
  sixes: 0,
  seats: [for (final list in tokens) Seat(kind: SeatKind.human, status: SeatStatus.playing, missed: 0, tokens: list)],
  finishOrder: const [],
  quitOrder: const [],
  places: const [],
);

bool inYard(Cell cell) => (cell.col < 6 || cell.col > 8) && (cell.row < 6 || cell.row > 8);
bool inCentre(Cell cell) => cell.col >= 6 && cell.col <= 8 && cell.row >= 6 && cell.row <= 8;
int reach(Cell a, Cell b) => [(a.col - b.col).abs(), (a.row - b.row).abs()].reduce((x, y) => x > y ? x : y);

void main() {
  test('track has 52 distinct cells on the cross, each a step from the next', () {
    expect(trackCells, hasLength(Board.trackLength));
    expect(trackCells.toSet(), hasLength(Board.trackLength));
    for (var square = 0; square < Board.trackLength; square++) {
      final cell = trackCells[square];
      expect(inYard(cell) || inCentre(cell), isFalse, reason: 'square $square at $cell');
      expect(reach(cell, trackCells[(square + 1) % Board.trackLength]), 1, reason: 'square $square');
    }
  });

  test('start squares sit beside their own yard, clockwise from red top-left', () {
    expect(trackCells[Board.startSquares[0]], (col: 1, row: 6));
    expect(trackCells[Board.startSquares[1]], (col: 8, row: 1));
    expect(trackCells[Board.startSquares[2]], (col: 13, row: 8));
    expect(trackCells[Board.startSquares[3]], (col: 6, row: 13));
    for (var seat = 0; seat < Board.seats; seat++) {
      final origin = yardOrigin(seat);
      final start = trackCells[Board.startSquares[seat]];
      final touchesYard = [
        for (var c = 0; c < 6; c++)
          for (var r = 0; r < 6; r++) (col: origin.col + c, row: origin.row + r),
      ].any((cell) => reach(cell, start) == 1);
      expect(touchesYard, isTrue, reason: 'seat $seat');
    }
  });

  test('home column leads from the last track step to the centre', () {
    final used = trackCells.toSet();
    for (var seat = 0; seat < Board.seats; seat++) {
      final column = homeColumnCells(seat);
      expect(column, hasLength(Board.homeColumnLength));
      expect(column.any(used.contains), isFalse);
      expect(reach(trackCells[boardSquare(seat, Board.lastTrackStep)!], column.first), 1);
      for (var i = 1; i < column.length; i++) {
        expect(reach(column[i - 1], column[i]), 1);
      }
      expect(inCentre(column.last), isFalse);
      expect(column.any((cell) => reach(cell, (col: 7, row: 7)) == 2), isTrue, reason: 'seat $seat column touches the centre');
    }
  });

  test('every position maps to one spot, yard spots inside their own yard', () {
    for (var seat = 0; seat < Board.seats; seat++) {
      final origin = yardOrigin(seat);
      final spots = <Spot>{};
      for (var token = 0; token < Board.tokensPerSeat; token++) {
        final spot = tokenSpot(seat, token, Board.yard);
        expect(spot.x - spot.size / 2, greaterThanOrEqualTo(origin.col + 1));
        expect(spot.x + spot.size / 2, lessThanOrEqualTo(origin.col + 5));
        expect(spot.y - spot.size / 2, greaterThanOrEqualTo(origin.row + 1));
        expect(spot.y + spot.size / 2, lessThanOrEqualTo(origin.row + 5));
        spots.add(spot);
      }
      expect(spots, hasLength(Board.tokensPerSeat));
      final path = {for (var position = 0; position <= Board.home; position++) tokenSpot(seat, 0, position)};
      expect(path, hasLength(Board.home + 1));
    }
  });

  test('tokens sharing a square are shrunk side by side inside it without overlap', () {
    // Red tokens 1 and 2 on square 5, green token 1 on green start square 13 with red token 3 (red position 13).
    final placed = placeTokens(
      stateWith([
        [5, 5, 13, -1],
        [0, -1, -1, -1],
        [-1, -1, -1, -1],
        [-1, -1, -1, -1],
      ]),
    );
    expect(placed, hasLength(16));
    Spot box(int seat, int token) => placed.firstWhere((p) => p.seat == seat && p.token == token).box;

    void expectSideBySide(List<Spot> boxes, Cell cell) {
      for (final b in boxes) {
        expect(b.size, lessThan(1));
        expect(b.x - b.size / 2, greaterThanOrEqualTo(cell.col - 1e-9));
        expect(b.x + b.size / 2, lessThanOrEqualTo(cell.col + 1 + 1e-9));
        expect(b.y - b.size / 2, greaterThanOrEqualTo(cell.row - 1e-9));
        expect(b.y + b.size / 2, lessThanOrEqualTo(cell.row + 1 + 1e-9));
      }
      for (var i = 0; i < boxes.length; i++) {
        for (var j = i + 1; j < boxes.length; j++) {
          final apart = (boxes[i].x - boxes[j].x).abs() >= boxes[i].size - 1e-9 || (boxes[i].y - boxes[j].y).abs() >= boxes[i].size - 1e-9;
          expect(apart, isTrue);
        }
      }
    }

    expectSideBySide([box(0, 0), box(0, 1)], trackCells[5]);
    expectSideBySide([box(0, 2), box(1, 0)], trackCells[13]);
    expect(box(0, 3).size, greaterThan(1));
  });

  test('all four tokens home stay visible side by side', () {
    final placed = placeTokens(
      stateWith([
        [56, 56, 56, 56],
        [-1, -1, -1, -1],
        [-1, -1, -1, -1],
        [-1, -1, -1, -1],
      ]),
    );
    final home = placed.where((p) => p.seat == 0).map((p) => p.box).toSet();
    expect(home, hasLength(4));
  });
}
