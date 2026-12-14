import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/board/board_view.dart';
import 'package:ludo/board/homes.dart';
import 'package:ludo/match/action_region.dart';
import 'package:ludo/match/labels.dart';
import 'package:ludo/match/move_outcome.dart';
import 'package:ludo/rules/engine.dart';
import 'package:material_ui/material_ui.dart';

import 'l10n.dart';

GameState stateWith(List<int> red, {Phase phase = Phase.move, int die = 6, int turn = 0}) => GameState(
  turn: turn,
  phase: phase,
  die: die,
  sixes: 0,
  seats: [
    Seat(kind: SeatKind.human, status: SeatStatus.playing, missed: 0, tokens: red),
    for (var seat = 1; seat < Board.seats; seat++)
      Seat(kind: SeatKind.bot, status: SeatStatus.playing, missed: 0, tokens: const [-1, -1, -1, -1]),
  ],
  finishOrder: const [],
  quitOrder: const [],
  places: const [],
);

Future<void> pumpRegion(
  WidgetTester tester,
  GameState state, {
  VoidCallback? onRoll,
  ValueChanged<int>? onMove,
  double width = 360,
  double textScale = 1,
}) async {
  tester.view.physicalSize = Size(width, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    localized(
      MediaQuery(
        data: MediaQueryData(size: Size(width, 640), textScaler: TextScaler.linear(textScale)),
        child: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: ActionRegion(state: state, seat: 0, onRoll: onRoll, onMove: onMove),
          ),
        ),
      ),
    ),
  );
}

void expectTarget(WidgetTester tester, Finder finder) {
  final size = tester.getSize(finder);
  expect(size.width, greaterThanOrEqualTo(48));
  expect(size.height, greaterThanOrEqualTo(48));
}

void main() {
  test('choice labels name colour, number, from and to', () {
    expect(pieceChoiceLabel(en, 0, 0, Board.yard, 0), 'Red 1, yard to start');
    expect(pieceChoiceLabel(en, 1, 1, 8, 14), 'Green 2, square 8 to square 14');
    expect(pieceChoiceLabel(en, 2, 2, 50, 53), 'Yellow 3, square 50 to square 53');
    expect(pieceChoiceLabel(en, 3, 3, 52, Board.home), 'Blue 4, square 52 to home');
    expect(pieceChoiceLabel(en, 0, 0, 5, 8, MoveOutcome.safe), 'Red 1, square 5 to square 8, safe square');
    expect(pieceChoiceLabel(en, 0, 0, 5, 9, MoveOutcome.capture), 'Red 1, square 5 to square 9, captures a piece');
    expect(pieceChoiceLabel(en, 0, 0, 5, 9, MoveOutcome.sentBack), 'Red 1, square 5 to square 9, sent back to its yard');
  });

  group('move outcome', () {
    GameState withGreen(List<int> red, List<int> green, int die) {
      final state = stateWith(red, die: die);
      state.seats[1].tokens.setAll(0, green);
      return state;
    }

    test('out, safe, home and plain', () {
      final state = stateWith(const [-1, 2, 48, 52], die: 6);
      expect(moveOutcome(state, 0), MoveOutcome.out);
      expect(moveOutcome(state, 1), MoveOutcome.safe, reason: 'star square 8');
      expect(moveOutcome(state, 2), MoveOutcome.safe, reason: 'home column');
      expect(moveOutcome(stateWith(const [-1, 2, 48, 52], die: 4), 3), MoveOutcome.home);
      expect(moveOutcome(stateWith(const [-1, 3, 48, 52], die: 6), 1), MoveOutcome.plain);
    });

    // Green's position 1 is board square 14, red's position 14.
    test('capture of a single piece', () {
      expect(moveOutcome(withGreen(const [10, -1, -1, -1], const [1, -1, -1, -1], 4), 0), MoveOutcome.capture);
    });

    test('landing on a block sends the piece back', () {
      expect(moveOutcome(withGreen(const [10, -1, -1, -1], const [1, 1, -1, -1], 4), 0), MoveOutcome.sentBack);
    });
  });

  testWidgets('roll phase shows only Roll, at least 48 dp, and it rolls', (tester) async {
    var rolled = 0;
    await pumpRegion(tester, stateWith(const [-1, -1, -1, -1], phase: Phase.roll, die: 0), onRoll: () => rolled++);

    expect(find.text(en.actionRoll), findsOneWidget);
    expect(find.byType(TokenPiece), findsNothing);
    expectTarget(tester, find.byKey(const ValueKey('roll')));
    await tester.tap(find.byKey(const ValueKey('roll')));
    expect(rolled, 1);
  });

  testWidgets('U1: every legal piece gets its own labelled button, grouped pieces included', (tester) async {
    final moved = <int>[];
    // Six rolled: red 1 leaves the yard, red 2 and 3 share square 5, red 4 is home and cannot move.
    await pumpRegion(tester, stateWith(const [-1, 5, 5, 56]), onMove: moved.add);

    expect(find.text(en.actionRoll), findsNothing);
    expect(find.byType(TokenPiece), findsNWidgets(3));
    expect(find.bySemanticsLabel('Red 1, yard to start'), findsOneWidget);
    expect(find.bySemanticsLabel('Red 2, square 5 to square 11'), findsOneWidget);
    expect(find.bySemanticsLabel('Red 3, square 5 to square 11'), findsOneWidget);
    expect(find.byKey(const ValueKey('move-3')), findsNothing);

    for (final token in [0, 1, 2]) {
      final button = find.byKey(ValueKey('move-$token'));
      expectTarget(tester, button);
      // Identifiable without colour: the piece's shape and number sit on the button.
      final piece = tester.widget<TokenPiece>(find.descendant(of: button, matching: find.byType(TokenPiece)));
      expect(piece.style.shape, homeStyles[0].shape);
      expect(piece.token, token);
      await tester.tap(button);
    }
    expect(moved, [0, 1, 2]);
  });

  testWidgets('home column and home destinations', (tester) async {
    await pumpRegion(tester, stateWith(const [50, 52, -1, -1], die: 4));
    expect(find.bySemanticsLabel('Red 1, square 50 to square 54, safe square'), findsOneWidget);
    expect(find.bySemanticsLabel('Red 2, square 52 to home'), findsOneWidget);
    expect(find.text('Safe'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('another seat to move: region stays at its height and offers nothing', (tester) async {
    await pumpRegion(tester, stateWith(const [-1, -1, -1, -1], phase: Phase.roll, die: 0, turn: 1));
    expect(find.byType(ButtonStyleButton), findsNothing);
    expect(tester.getSize(find.byType(ActionRegion)).height, greaterThanOrEqualTo(ActionRegion.minHeight));
  });

  for (final (width, scale) in [(320.0, 1.0), (320.0, 2.0), (360.0, 2.0)]) {
    testWidgets('U1: four choices fit $width dp at text scale $scale, unclipped and at least 48 dp', (tester) async {
      await pumpRegion(tester, stateWith(const [10, 20, 30, 40], die: 3), width: width, textScale: scale);
      expect(tester.takeException(), isNull);
      for (var token = 0; token < 4; token++) {
        final button = find.byKey(ValueKey('move-$token'));
        expectTarget(tester, button);
        final rect = tester.getRect(button);
        expect(rect.left, greaterThanOrEqualTo(0));
        expect(rect.right, lessThanOrEqualTo(width));
        final label = tester.getRect(find.descendant(of: button, matching: find.byKey(const ValueKey('outcome'))));
        expect(rect.contains(label.topLeft) && rect.contains(label.bottomRight - const Offset(0.01, 0.01)), isTrue);
      }
    });
  }

  testWidgets('board rings legal pieces; a tap on two pieces sharing a square picks neither', (tester) async {
    final chosen = <int>[];
    final state = stateWith(const [-1, 5, 5, 56]);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 360,
            child: LudoBoard(state: state, choices: moveChoices(state, 0), onChoose: chosen.add),
          ),
        ),
      ),
    );

    expect(moveChoices(state, 0), {0, 1, 2});
    expect(moveChoices(state, 1), isEmpty);
    expect(find.byKey(const ValueKey('choice-3')), findsNothing);
    for (final token in [0, 1, 2]) {
      await tester.tap(find.byKey(ValueKey('choice-$token')));
    }
    expect(chosen, [0], reason: 'red 2 and 3 share square 5, so a tap there could mean either');
  });
}
