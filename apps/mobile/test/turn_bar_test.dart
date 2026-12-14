import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/board/board_view.dart';
import 'package:ludo/board/geometry.dart';
import 'package:ludo/match/labels.dart';
import 'package:ludo/match/turn_bar.dart';
import 'package:ludo/rules/engine.dart';
import 'package:material_ui/material_ui.dart';

import 'l10n.dart';

GameState stateAt(int turn, Phase phase, {int die = 0, Set<int> humans = const {0}}) => GameState(
  turn: turn,
  phase: phase,
  die: die,
  sixes: 0,
  seats: [
    for (var seat = 0; seat < Board.seats; seat++)
      Seat(
        kind: humans.contains(seat) ? SeatKind.human : SeatKind.bot,
        status: SeatStatus.playing,
        missed: 0,
        tokens: const [-1, -1, -1, -1],
      ),
  ],
  finishOrder: const [],
  quitOrder: const [],
  places: const [],
);

Future<void> pumpBar(WidgetTester tester, GameState state, int? seconds, {double textScale = 1, double width = 360}) async {
  tester.view.physicalSize = Size(width, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    localized(
      MediaQuery(
        data: MediaQueryData(size: Size(width, 640), textScaler: TextScaler.linear(textScale)),
        child: Scaffold(
          body: Align(
            alignment: Alignment.topCenter,
            child: TurnBar(state: state, viewSeat: 0, secondsLeft: seconds),
          ),
        ),
      ),
    ),
  );
}

void main() {
  test('turn labels speak to the player and name other seats', () {
    expect(turnLabel(en, stateAt(0, Phase.roll), 0), 'Your turn to roll');
    expect(turnLabel(en, stateAt(0, Phase.move, die: 4), 0), 'You rolled 4. Choose a piece');
    expect(turnLabel(en, stateAt(1, Phase.roll), 0), 'Green’s turn');
    expect(turnLabel(en, stateAt(2, Phase.move, die: 6), 0), 'Yellow rolled 6');
    expect(turnLabel(en, stateAt(0, Phase.ended), 0), 'Game over');
    expect(en.turnSecondsLeft(1), '1 second left');
    expect(en.turnSecondsLeft(17), '17 seconds left');
  });

  test('G5: on a shared phone each human to move is named by colour and each bot is a colour computer', () {
    GameState shared(int turn, Phase phase, {int die = 0}) => stateAt(turn, phase, die: die, humans: {0, 2});
    expect(turnLabel(en, shared(0, Phase.roll), 0, shared: true), 'Red’s turn to roll');
    expect(turnLabel(en, shared(2, Phase.roll), 0, shared: true), 'Yellow’s turn to roll');
    expect(turnLabel(en, shared(2, Phase.move, die: 4), 0, shared: true), 'Yellow rolled 4. Choose a piece');
    expect(turnLabel(en, shared(1, Phase.roll), 0, shared: true), 'Green computer’s turn');
    expect(turnLabel(en, shared(3, Phase.move, die: 6), 0, shared: true), 'Blue computer rolled 6');
    expect(turnLabel(en, shared(0, Phase.ended), 0, shared: true), 'Game over');
  });

  testWidgets('timer keeps a fixed cell, so the label never moves as it ticks', (tester) async {
    await pumpBar(tester, stateAt(0, Phase.roll), 20);
    final label = tester.getRect(find.byKey(const ValueKey('turn-label')));
    final cell = tester.getRect(find.byKey(const ValueKey('timer')));
    await pumpBar(tester, stateAt(0, Phase.roll), 5);
    expect(tester.getRect(find.byKey(const ValueKey('turn-label'))), label);
    expect(tester.getRect(find.byKey(const ValueKey('timer'))).right, cell.right);
    expect(find.bySemanticsLabel('5 seconds left'), findsOneWidget);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('U2: turn label is never clipped on 320 dp at text scale $scale', (tester) async {
      await pumpBar(tester, stateAt(0, Phase.move, die: 6), 40, textScale: scale, width: 320);
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(TurnBar)).height, greaterThanOrEqualTo(TurnBar.minHeight));
    });
  }

  test('U7: every seat sees its own home bottom-left', () {
    for (var seat = 0; seat < Board.seats; seat++) {
      expect(yardOrigin(seat + viewTurns(seat)), (col: 0, row: 9));
    }
  });

  testWidgets('U7: board from red\'s side keeps clockwise order: red bottom-left, green top-left, blue bottom-right', (tester) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(width: 300, child: LudoBoard(state: stateAt(0, Phase.roll))),
        ),
      ),
    );
    Offset centre(int seat) => tester.getCenter(find.byKey(ValueKey('token-$seat-0')));
    expect(centre(0).dx, lessThan(150));
    expect(centre(0).dy, greaterThan(150));
    expect(centre(1).dx, lessThan(150));
    expect(centre(1).dy, lessThan(150));
    expect(centre(3).dx, greaterThan(150));
    expect(centre(3).dy, greaterThan(150));
  });
}
