import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/core/widgets/tappable.dart';
import 'package:ludo/engine/seat_color.dart';
import 'package:ludo/features/game/game_body.dart';
import 'package:ludo/features/game/game_screen.dart';
import 'package:ludo/features/home/home_screen.dart';
import 'package:ludo/features/new_game/color_choice.dart';
import 'package:ludo/features/new_game/player_row.dart';
import 'package:material_ui/material_ui.dart';

import 'app_harness.dart';

void main() {
  Finder inRow(int index, Finder finder) =>
      find.descendant(of: find.byType(PlayerRow).at(index), matching: finder);
  String typed(WidgetTester tester, int row) => tester
      .widget<EditableText>(inRow(row, find.byType(EditableText)))
      .controller
      .text;
  Finder choice(String color) => find.widgetWithText(ColorChoice, color);
  Future<void> openSheet(WidgetTester tester, int index) =>
      tap(tester, inRow(index, find.byType(Tappable)));
  bool canStart(WidgetTester tester) =>
      tester.widget<FilledButton>(find.byType(FilledButton)).enabled;

  Future<void> openNewGame(WidgetTester tester) async {
    useStorage(savedName);
    await startApp(tester);
    await tap(tester, find.text('Play Now'));
  }

  testWidgets('a game starts once the player has a color', (tester) async {
    await openNewGame(tester);
    expectNoScroll(tester);
    expect(typed(tester, 0), 'Kabir');
    expect(find.text('Pick a color'), findsOneWidget);
    // The three bot rows cannot be edited.
    expect(find.byType(TextField), findsOneWidget);
    expect(find.byType(Tappable), findsOneWidget);
    expect(canStart(tester), isFalse);

    await openSheet(tester, 0);
    await tap(tester, choice('Yellow'));
    expect(inRow(0, find.text('Yellow')), findsOneWidget);
    // The bots took the other three.
    expect(inRow(1, find.text('Red')), findsOneWidget);
    expect(inRow(3, find.text('Blue')), findsOneWidget);

    await tap(tester, find.text('Start Game'));
    expect(find.byType(GameScreen), findsOneWidget);
    // The choices are the players of the match, in turn order.
    final seats = tester
        .widget<GameBody>(find.byType(GameBody))
        .turn
        .match
        .seats;
    expect(seats.map((seat) => seat.color), SeatColor.values);
    expect((seats[2].name, seats[2].isBot), ('Kabir', false));
    expect(seats.where((seat) => seat.isBot), hasLength(3));

    await tap(tester, find.byTooltip('Back'));
    await tap(tester, find.text('Save & Exit'));
    expect(find.byType(HomeScreen), findsOneWidget);

    // The next game starts with no colors.
    await tap(tester, find.text('Play Now'));
    expect(canStart(tester), isFalse);
  });

  testWidgets('a bot gives up the name a person types', (tester) async {
    await openNewGame(tester);
    await tap(tester, inRow(1, find.byType(Switch)));
    final botName = tester.widget<Text>(inRow(2, find.byType(Text)).first).data;
    await tester.enterText(inRow(1, find.byType(TextField)), '$botName');
    await tester.pump();
    expect(inRow(2, find.text('$botName')), findsNothing);
  });

  testWidgets('every person gives a name and takes a free color', (
    tester,
  ) async {
    await openNewGame(tester);
    await tap(tester, inRow(1, find.byType(Switch)));
    expect(typed(tester, 1), 'Player 2');
    await tester.enterText(inRow(1, find.byType(TextField)), 'Rohan');
    await openSheet(tester, 1);
    await tap(tester, choice('Red'));
    expect(canStart(tester), isFalse);

    // Red belongs to Rohan, so it cannot be taken.
    await openSheet(tester, 0);
    expect(
      find.descendant(of: choice('Red'), matching: find.text('Rohan')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: choice('Red'), matching: find.byType(Tappable)),
      findsNothing,
    );
    await tap(tester, choice('Green'));
    expect(canStart(tester), isTrue);

    // A tap on their own color gives it back.
    await openSheet(tester, 0);
    await tap(tester, choice('Green'));
    expect(canStart(tester), isFalse);

    // Back to a bot and again to a person: the typed name is still there.
    await tap(tester, inRow(1, find.byType(Switch)));
    await tap(tester, inRow(1, find.byType(Switch)));
    expect(typed(tester, 1), 'Rohan');
  });
}
