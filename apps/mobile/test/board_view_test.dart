import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/lacquer.dart';
import 'package:ludo/match/labels.dart';
import 'package:ludo/board/board_view.dart';
import 'package:ludo/board/homes.dart';
import 'package:ludo/rules/engine.dart';

import 'l10n.dart';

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

Future<void> pumpBoard(WidgetTester tester, GameState state, {double width = 360}) async {
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: width,
          child: LudoBoard(state: state),
        ),
      ),
    ),
  );
}

void main() {
  test('every home has a distinct colour', () {
    expect(homeStyles.map((s) => s.colour).toSet(), hasLength(4));
    expect([for (var seat = 0; seat < 4; seat++) colourName(en, seat)], ['Red', 'Green', 'Yellow', 'Blue']);
  });

  for (final width in [320.0, 360.0]) {
    testWidgets('U1: board is square at $width dp and every piece is the same pawn with its number', (tester) async {
      await pumpBoard(
        tester,
        stateWith([
          [-1, 0, 12, 56],
          [-1, -1, 3, 52],
          [-1, -1, -1, -1],
          [-1, -1, -1, 40],
        ]),
        width: width,
      );

      expect(tester.getSize(find.byType(LudoBoard)), Size(width, width));
      final pieces = tester.widgetList<TokenPiece>(find.byType(TokenPiece)).toList();
      expect(pieces, hasLength(16));
      for (final piece in pieces) {
        expect(piece.style.colour, homeStyles[piece.seat].colour);
        expect(find.descendant(of: find.byWidget(piece), matching: find.byType(Pawn)), findsOneWidget);
        expect(find.descendant(of: find.byWidget(piece), matching: find.text(piece.number)), findsOneWidget);
      }
      // Numbers tell a seat's pieces apart; the seat's corner and its name in text tell seats apart.
      final labels = {for (final piece in pieces) (piece.seat, piece.number)};
      expect(labels, hasLength(16));
    });
  }

  testWidgets('U1: overlapping pieces on one square are each visible and separate', (tester) async {
    // Red 1 and 2 share square 5. Red 3 shares green's start square with green 1.
    await pumpBoard(
      tester,
      stateWith([
        [5, 5, 13, -1],
        [0, -1, -1, -1],
        [-1, -1, -1, -1],
        [-1, -1, -1, -1],
      ]),
    );

    Rect rect(int seat, int token) => tester.getRect(find.byKey(ValueKey('token-$seat-$token')));
    final cell = 360 / 15;
    for (final pair in [
      [rect(0, 0), rect(0, 1)],
      [rect(0, 2), rect(1, 0)],
    ]) {
      expect(pair[0].overlaps(pair[1]), isFalse);
      for (final r in pair) {
        expect(r.width, greaterThan(cell / 3));
      }
    }
  });

  testWidgets('board text stays inside pieces at large text scale', (tester) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2)),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 320,
              child: LudoBoard(
                state: stateWith([
                  [5, 5, 5, 5],
                  [-1, -1, -1, -1],
                  [-1, -1, -1, -1],
                  [-1, -1, -1, -1],
                ]),
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    for (var token = 0; token < 4; token++) {
      final piece = tester.getRect(find.byKey(ValueKey('token-0-$token')));
      final label = tester.getRect(find.descendant(of: find.byKey(ValueKey('token-0-$token')), matching: find.text('${token + 1}')));
      expect(piece.contains(label.topLeft) && piece.contains(label.bottomRight - const Offset(0.01, 0.01)), isTrue);
    }
  });
}
