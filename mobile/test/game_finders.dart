import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/core/widgets/die_painter.dart';
import 'package:ludo/core/widgets/die_view.dart';
import 'package:ludo/engine/seat_color.dart';
import 'package:ludo/features/game/game_body.dart';
import 'package:ludo/features/game/player_panel.dart';
import 'package:ludo/features/game/turn.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_server.dart';

// What tests look for on the Game screen.
Finder panel(SeatColor color) => find.byWidgetPredicate(
  (widget) => widget is PlayerPanel && widget.color == color,
);

Finder token(SeatColor color, int index) =>
    find.byKey(ValueKey((color, index)));

// The arrow that asks for a tap on the die.
Finder arrows() => find.byWidgetPredicate(
  (widget) =>
      widget is Icon &&
      (widget.icon == Icons.arrow_left || widget.icon == Icons.arrow_right),
);

// The step on screen. It is the same object until the match goes on.
Turn shownTurn(WidgetTester tester) =>
    tester.widget<GameBody>(find.byType(GameBody)).turn;

DiePainter diePainter(WidgetTester tester) =>
    tester
            .widget<CustomPaint>(
              find.descendant(
                of: find.byType(DieView),
                matching: find.byType(CustomPaint),
              ),
            )
            .painter!
        as DiePainter;

// The seat whose corner holds the die.
SeatColor dieCorner(WidgetTester tester) => tester
    .widget<PlayerPanel>(
      find.ancestor(
        of: find.byType(DieView),
        matching: find.byType(PlayerPanel),
      ),
    )
    .color;

// The server says [messages] back to back. Only a frame or two pass, as with animations on nothing settles.
Future<void> say(
  WidgetTester tester,
  FakeServer server,
  Map<String, Object?> message, [
  Map<String, Object?>? then,
  Map<String, Object?>? last,
]) async {
  [message, ?then, ?last].forEach(server.socket.say);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}
