// U9: a faint outline on the square each ringed piece would land on.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/board/board_view.dart';
import 'package:ludo/board/geometry.dart';
import 'package:ludo/match/action_region.dart';
import 'package:ludo/rules/engine.dart';

/// [turn] to move with [die]; [tokens] for that seat, every other seat in its yard.
GameState toMove(List<int> tokens, int die, {int turn = 0}) => GameState(
  turn: turn,
  phase: Phase.move,
  die: die,
  sixes: 0,
  seats: [
    for (var seat = 0; seat < Board.seats; seat++)
      Seat(
        kind: seat == turn ? SeatKind.human : SeatKind.bot,
        status: SeatStatus.playing,
        missed: 0,
        tokens: seat == turn ? tokens : const [-1, -1, -1, -1],
      ),
  ],
  finishOrder: const [],
  quitOrder: const [],
  places: const [],
);

GameState moved(GameState state, int token) => switch (apply(state, MoveCommand(state.turn, token))) {
  Accepted(:final state) => state,
  Rejected(:final reason) => throw StateError(reason.code),
};

/// A compact phone: 320 dp wide, less the board card's edges.
const double boardWidth = 320 - 2 * BoardCard.edge;
const double cell = boardWidth / boardCells;

Offset at(Spot spot, int viewSeat) {
  final turned = turnSpot(spot, viewTurns(viewSeat));
  return Offset(turned.x * cell, turned.y * cell);
}

Finder landing(int token) => find.byKey(ValueKey('landing-$token'));

Future<void> pumpBoard(WidgetTester tester, GameState state, {int viewSeat = 0, Set<int>? choices, ValueChanged<int>? onChoose}) =>
    tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: boardWidth,
            child: LudoBoard(state: state, viewSeat: viewSeat, choices: choices ?? moveChoices(state, viewSeat), onChoose: onChoose),
          ),
        ),
      ),
    );

void expectNear(Offset actual, Offset expected) {
  expect((actual - expected).distance, lessThan(0.5), reason: 'at $actual, expected $expected');
}

/// Index among the board stack's children of the child keyed [key].
int paintIndex(WidgetTester tester, String key) {
  final stack = tester.widget<Stack>(find.descendant(of: find.byType(LudoBoard), matching: find.byType(Stack)).first);
  return stack.children.indexWhere((child) => child.key == ValueKey(key));
}

void main() {
  group('landingSpots', () {
    test('one spot per movable token, where it would land', () {
      final state = toMove(const [5, 20, 54, -1], 3);
      final spots = landingSpots(state, moveChoices(state, 0));
      expect([for (final spot in spots) spot.token], [0, 1], reason: '54 + 3 passes home; the yard needs a six');
      expect(spots[0].box, tokenSpot(0, 0, 8));
      expect(spots[1].box, tokenSpot(0, 1, 23));
    });

    test('outlines sharing a landing spot are shrunk into a grid, by token', () {
      final state = toMove(const [-1, -1, -1, -1], 6);
      final spots = landingSpots(state, moveChoices(state, 0));
      final start = tokenSpot(0, 0, 0);
      expect([for (final spot in spots) spot.token], [0, 1, 2, 3]);
      for (final spot in spots) {
        expect(spot.box.size, start.size / 2);
      }
      expect({for (final spot in spots) (spot.box.x, spot.box.y)}, hasLength(4));
      expect(spots[0].box.x, lessThan(spots[1].box.x));
      expect(spots[0].box.y, lessThan(spots[2].box.y));
    });

    test('home is a landing spot', () {
      final state = toMove(const [52, -1, -1, -1], 4);
      expect(landingSpots(state, {0}).single.box, tokenSpot(0, 0, Board.home));
    });
  });

  group('U9: destination outlines', () {
    testWidgets('each of four ringed pieces shows its outline on its landing square', (tester) async {
      final state = toMove(const [-1, 5, 20, 40], 6);
      expect(moveChoices(state, 0), {0, 1, 2, 3});
      await pumpBoard(tester, state);
      expectNear(tester.getCenter(landing(0)), at(tokenSpot(0, 0, 0), 0));
      expectNear(tester.getCenter(landing(1)), at(tokenSpot(0, 1, 11), 0));
      expectNear(tester.getCenter(landing(2)), at(tokenSpot(0, 2, 26), 0));
      expectNear(tester.getCenter(landing(3)), at(tokenSpot(0, 3, 46), 0));
      expect(
        find.descendant(of: landing(1), matching: find.text('2')),
        findsOneWidget,
        reason: 'the outline carries the piece number',
      );
      expect(find.descendant(of: landing(1), matching: find.byType(LandingOutline)), findsOneWidget);
    });

    testWidgets('outlines follow the turned board', (tester) async {
      final state = toMove(const [5, -1, -1, -1], 3, turn: 2);
      await pumpBoard(tester, state, viewSeat: 2);
      expectNear(tester.getCenter(landing(0)), at(tokenSpot(2, 0, 8), 2));
    });

    testWidgets('an outline never covers a ringed piece: ringed pieces paint above it', (tester) async {
      // Red 1 on 5 would land on 8, where ringed red 2 stands.
      final state = toMove(const [5, 8, -1, -1], 3);
      await pumpBoard(tester, state);
      expectNear(tester.getCenter(landing(0)), at(tokenSpot(0, 1, 8), 0));
      expect(paintIndex(tester, 'landing-0'), lessThan(paintIndex(tester, 'token-0-1')));
      expect(paintIndex(tester, 'landing-0'), lessThan(paintIndex(tester, 'token-0-0')));
    });

    testWidgets('an outline catches no tap and adds nothing for TalkBack', (tester) async {
      final semantics = tester.ensureSemantics();
      final chosen = <int>[];
      // Red 1 on 5 lands on 10, out of tap reach of itself.
      await pumpBoard(tester, toMove(const [5, -1, -1, -1], 5), onChoose: chosen.add);
      final outline = tester.getCenter(landing(0));
      expect((outline - at(tokenSpot(0, 0, 5), 0)).distance, greaterThan(cell * 4));
      await tester.tapAt(outline);
      expect(chosen, isEmpty);
      expect(find.descendant(of: landing(0), matching: find.byType(IgnorePointer)), findsOneWidget);
      final outlineNumber = find.descendant(of: landing(0), matching: find.text('1'));
      expect(outlineNumber, findsOneWidget);
      expect(tester.getSemantics(outlineNumber).label, isNot('1'), reason: 'the outline number is not read');
      semantics.dispose();
    });

    testWidgets('outlines vanish once a piece moves, during the hop and after it', (tester) async {
      final before = toMove(const [5, 20, -1, -1], 3);
      await pumpBoard(tester, before);
      expect(landing(0), findsOneWidget);
      expect(landing(1), findsOneWidget);
      final after = moved(before, 0);
      await pumpBoard(tester, after);
      expect(landing(0), findsNothing);
      expect(landing(1), findsNothing);
      await tester.pumpAndSettle();
      expect(find.byType(LandingOutline), findsNothing);
    });

    testWidgets('no outlines without ringed pieces', (tester) async {
      await pumpBoard(tester, toMove(const [5, 20, -1, -1], 3), choices: const {});
      expect(find.byType(LandingOutline), findsNothing);
    });
  });
}
