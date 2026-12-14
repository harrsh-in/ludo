import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/board/board_view.dart';
import 'package:ludo/board/geometry.dart';
import 'package:ludo/match/action_region.dart';
import 'package:ludo/rules/engine.dart';

/// Red to move with [die], green's tokens at [green].
GameState redToMove(List<int> red, int die, {List<int> green = const [-1, -1, -1, -1]}) => GameState(
  turn: 0,
  phase: Phase.move,
  die: die,
  sixes: 0,
  seats: [
    Seat(kind: SeatKind.human, status: SeatStatus.playing, missed: 0, tokens: red),
    Seat(kind: SeatKind.bot, status: SeatStatus.playing, missed: 0, tokens: green),
    for (var seat = 2; seat < Board.seats; seat++)
      Seat(kind: SeatKind.bot, status: SeatStatus.playing, missed: 0, tokens: const [-1, -1, -1, -1]),
  ],
  finishOrder: const [],
  quitOrder: const [],
  places: const [],
);

GameState moved(GameState state, int token) => switch (apply(state, MoveCommand(state.turn, token))) {
  Accepted(:final state) => state,
  Rejected(:final reason) => throw StateError(reason.code),
};

const double boardWidth = 360;
const double cell = boardWidth / boardCells;
final int turns = viewTurns(0);

/// Screen point of a spot in red's view.
Offset at(Spot spot) {
  final turned = turnSpot(spot, turns);
  return Offset(turned.x * cell, turned.y * cell);
}

Offset centreOf(WidgetTester tester, int seat, int token) => tester.getCenter(find.byKey(ValueKey('token-$seat-$token')));

Future<void> pumpBoard(WidgetTester tester, GameState state, {ValueChanged<int>? onChoose, bool reducedMotion = false}) =>
    tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(disableAnimations: reducedMotion),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: boardWidth,
              child: LudoBoard(state: state, choices: moveChoices(state, state.turn), onChoose: onChoose),
            ),
          ),
        ),
      ),
    );

void expectNear(Offset actual, Offset expected) {
  expect((actual - expected).distance, lessThan(0.5), reason: 'at $actual, expected $expected');
}

void main() {
  group('tapChoice', () {
    TapTarget target(int token, int position, double x, double y) => (token: token, position: position, box: (x: x, y: y, size: 1));

    test('picks the ringed piece within reach, beside it as well as on it', () {
      final ringed = [target(0, 5, 3.5, 6.5)];
      expect(tapChoice(ringed, (x: 3.5, y: 6.5)), 0);
      expect(tapChoice(ringed, (x: 4.4, y: 6.5)), 0);
      expect(tapChoice(ringed, (x: 4.6, y: 6.5)), isNull, reason: 'beyond reach');
    });

    test('two pieces on one place: neither', () {
      expect(tapChoice([target(1, 5, 3.3, 6.3), target(2, 5, 3.7, 6.7)], (x: 3.3, y: 6.3)), isNull);
    });

    test('neighbours: the clearly nearer one, or neither between them', () {
      final ringed = [target(0, 5, 3.5, 6.5), target(1, 6, 4.5, 6.5)];
      expect(tapChoice(ringed, (x: 3.6, y: 6.5)), 0);
      expect(tapChoice(ringed, (x: 4.0, y: 6.5)), isNull);
    });
  });

  group('hopPath', () {
    Spot spot(int position, [int token = 0]) => tokenSpot(0, token, position);

    test('one hop per square', () {
      expect(hopPath(0, 0, 5, 3), [spot(6), spot(7), spot(8)]);
    });

    test('out of the yard is one hop onto the start square', () {
      expect(hopPath(0, 2, Board.yard, 6), [spot(0, 2)]);
    });

    test('into the home column and home', () {
      final path = hopPath(0, 0, 50, 6);
      expect(path, hasLength(6));
      expect(path.first, spot(51));
      expect(path.last, spot(Board.home));
    });
  });

  group('U4: board taps', () {
    testWidgets('a tap beside a ringed piece moves it', (tester) async {
      final chosen = <int>[];
      final state = redToMove(const [5, -1, -1, -1], 3);
      await pumpBoard(tester, state, onChoose: chosen.add);
      await tester.tapAt(at(tokenSpot(0, 0, 5)) + const Offset(cell * 0.8, 0));
      expect(chosen, [0]);
    });

    testWidgets('a tap near a ringed piece in its yard moves it', (tester) async {
      final chosen = <int>[];
      await pumpBoard(tester, redToMove(const [20, 30, 40, -1], 6), onChoose: chosen.add);
      await tester.tapAt(at(tokenSpot(0, 3, Board.yard)) + const Offset(cell * 0.7, cell * 0.3));
      expect(chosen, [3]);
    });

    testWidgets('a tap on a square holding two ringed pieces moves neither; both stay ringed', (tester) async {
      final chosen = <int>[];
      final state = redToMove(const [5, 5, -1, -1], 3);
      await pumpBoard(tester, state, onChoose: chosen.add);
      await tester.tapAt(at(tokenSpot(0, 0, 5)));
      await tester.tap(find.byKey(const ValueKey('choice-0')));
      await tester.tap(find.byKey(const ValueKey('choice-1')));
      expect(chosen, isEmpty);
      expect(find.byKey(const ValueKey('choice-0')), findsOneWidget);
      expect(find.byKey(const ValueKey('choice-1')), findsOneWidget);
      expect(moveChoices(state, 0), {0, 1}, reason: 'the piece buttons still offer both');
    });

    testWidgets('a tap never moves a piece that is not ringed', (tester) async {
      final chosen = <int>[];
      // Red 1 cannot move: 54 + 3 passes home. Green 1 sits on its start square, far from red 2.
      await pumpBoard(tester, redToMove(const [54, 20, -1, -1], 3, green: const [0, -1, -1, -1]), onChoose: chosen.add);
      await tester.tapAt(at(tokenSpot(0, 0, 54)));
      await tester.tapAt(at(tokenSpot(1, 0, 0)));
      await tester.tapAt(at(tokenSpot(0, 2, Board.yard)));
      expect(chosen, isEmpty);
    });
  });

  group('U5: hop', () {
    testWidgets('the moved piece hops square by square, briefly', (tester) async {
      final before = redToMove(const [5, -1, -1, -1], 3);
      await pumpBoard(tester, before);
      await pumpBoard(tester, moved(before, 0));

      expectNear(centreOf(tester, 0, 0), at(tokenSpot(0, 0, 5)));
      await tester.pump(LudoBoard.hopStep * 1.5);
      expectNear(centreOf(tester, 0, 0), Offset.lerp(at(tokenSpot(0, 0, 6)), at(tokenSpot(0, 0, 7)), 0.5)!);
      await tester.pump(LudoBoard.hopStep * 1.5);
      expectNear(centreOf(tester, 0, 0), at(tokenSpot(0, 0, 8)));
      await tester.pumpAndSettle();
      expectNear(centreOf(tester, 0, 0), at(tokenSpot(0, 0, 8)));
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('with reduced motion the piece is on its new square at once', (tester) async {
      final before = redToMove(const [5, -1, -1, -1], 3);
      await pumpBoard(tester, before, reducedMotion: true);
      await pumpBoard(tester, moved(before, 0), reducedMotion: true);
      expectNear(centreOf(tester, 0, 0), at(tokenSpot(0, 0, 8)));
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('a captured piece waits on its square until the hop lands', (tester) async {
      // Green 1 on its own square 4 is red's square 17; red 1 comes from 14 with a 3.
      final before = redToMove(const [14, -1, -1, -1], 3, green: const [4, -1, -1, -1]);
      final after = moved(before, 0);
      expect(after.seats[1].tokens[0], Board.yard);
      await pumpBoard(tester, before);
      await pumpBoard(tester, after);
      await tester.pump(LudoBoard.hopStep * 2);
      expectNear(centreOf(tester, 1, 0), at(tokenSpot(1, 0, 4)));
      await tester.pumpAndSettle();
      expectNear(centreOf(tester, 1, 0), at(tokenSpot(1, 0, Board.yard)));
    });

    testWidgets('a newer state ends the hop at once', (tester) async {
      final before = redToMove(const [5, -1, -1, -1], 6);
      final after = moved(before, 0);
      expect(after.phase, Phase.roll, reason: 'a six rolls again');
      await pumpBoard(tester, before);
      await pumpBoard(tester, after);
      await tester.pump(LudoBoard.hopStep);
      final rolled = switch (apply(after, const RollCommand(0, 2))) {
        Accepted(:final state) => state,
        Rejected() => throw StateError('roll rejected'),
      };
      await pumpBoard(tester, rolled);
      expectNear(centreOf(tester, 0, 0), at(tokenSpot(0, 0, 11)));
      expect(find.byKey(const ValueKey('choice-0')), findsOneWidget, reason: 'the next move is offered at once');
    });
  });

  group('U9: turning ring', () {
    double ringTurn(WidgetTester tester, int token) {
      final paint = tester.widget<CustomPaint>(
        find.descendant(of: find.byKey(ValueKey('choice-$token')), matching: find.byType(CustomPaint)).first,
      );
      return (paint.painter! as ChoiceRingPainter).turn;
    }

    testWidgets('turns round each piece that can move, and stops once a piece moves', (tester) async {
      final before = redToMove(const [5, 20, -1, -1], 3);
      await pumpBoard(tester, before);
      await tester.pump(LudoBoard.ringTurn * 0.25);
      final first = ringTurn(tester, 0);
      expect(first, greaterThan(0));
      expect(ringTurn(tester, 1), first, reason: 'every ring turns together');
      await tester.pump(LudoBoard.ringTurn * 0.25);
      expect(ringTurn(tester, 0), isNot(first));
      await pumpBoard(tester, moved(before, 0));
      await tester.pumpAndSettle();
      expect(find.byType(ChoiceRingPainter), findsNothing);
      expect(tester.hasRunningAnimations, isFalse, reason: 'a board with nothing to choose is still');
    });

    testWidgets('with reduced motion the ring stays still', (tester) async {
      await pumpBoard(tester, redToMove(const [5, 20, -1, -1], 3), reducedMotion: true);
      await tester.pump(LudoBoard.ringTurn * 0.25);
      expect(ringTurn(tester, 0), 0);
      expect(tester.hasRunningAnimations, isFalse);
    });
  });
}
