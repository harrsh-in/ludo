import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine/seat_color.dart';
import 'package:ludo/features/new_game/bot_names.dart';
import 'package:ludo/features/new_game/new_game.dart';

void main() {
  final start = NewGame.start('Kabir', ['Rohan', 'Kiara', 'Navya']);
  List<SeatColor?> colorsOf(NewGame game) => [
    for (var index = 0; index < game.players.length; index++)
      game.colorOf(index),
  ];

  test('starts as one person and three bots, with no colors', () {
    expect(start.players.map((player) => player.isBot), [
      false,
      true,
      true,
      true,
    ]);
    expect(start.canStart, isFalse);
    expect(colorsOf(start), [null, null, null, null]);
  });

  test('bots take what is left once every person has picked', () {
    final game = start.pick(0, SeatColor.yellow);
    expect(game.canStart, isTrue);
    expect(colorsOf(game), [
      SeatColor.yellow,
      SeatColor.red,
      SeatColor.green,
      SeatColor.blue,
    ]);

    // A second person has to pick before the bots get theirs.
    final two = game.setBot(2, isBot: false);
    expect(two.canStart, isFalse);
    expect(colorsOf(two), [SeatColor.yellow, null, null, null]);
    expect(colorsOf(two.pick(2, SeatColor.red)), [
      SeatColor.yellow,
      SeatColor.green,
      SeatColor.red,
      SeatColor.blue,
    ]);
  });

  test('a color is given back by clearing it or by becoming a bot', () {
    final game = start.setBot(1, isBot: false).pick(1, SeatColor.blue);
    expect(game.ownerOf(SeatColor.blue), 1);
    expect(game.pick(1, null).ownerOf(SeatColor.blue), isNull);
    expect(game.setBot(1, isBot: true).ownerOf(SeatColor.blue), isNull);
  });

  test('the choices become the seats of the match', () {
    final seats = start.pick(0, SeatColor.yellow).seats;
    expect(
      [for (final seat in seats) (seat.color, seat.name, seat.isBot)],
      [
        (SeatColor.yellow, 'Kabir', false),
        (SeatColor.red, 'Rohan', true),
        (SeatColor.green, 'Kiara', true),
        (SeatColor.blue, 'Navya', true),
      ],
    );
  });

  test('a blank name falls back to the default', () {
    final game = start.setBot(1, isBot: false);
    expect(game.nameOf(1), 'Player 2');
    expect(game.rename(1, ' Navya ').nameOf(1), 'Navya');
    expect(game.rename(0, '  ').nameOf(0), 'Kabir');
    expect(game.nameOf(2), 'Kiara');
  });

  test('a bot whose name a person has takes a spare one', () {
    final two = start.setBot(1, isBot: false).rename(1, 'kiara');
    expect([two.nameOf(2), two.nameOf(3)], ['Rohan', 'Navya']);

    // Two names are taken, so both bots change.
    final both = two.rename(0, 'Navya');
    expect([both.nameOf(2), both.nameOf(3)], ['Kabir', 'Rohan']);
  });

  test('bot names differ from each other', () {
    final names = pickBotNames();
    expect(names.toSet(), hasLength(3));
    expect(botNames, containsAll(names));
  });
}
