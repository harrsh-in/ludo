import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine/board.dart';
import 'package:ludo/engine/ludo_match.dart';
import 'package:ludo/engine/roll_outcome.dart';
import 'package:ludo/engine/seat.dart';
import 'package:ludo/engine/seat_color.dart';
import 'package:ludo/engine/secure_rng.dart';

import 'matches.dart';

void main() {
  test('1: 1 to 5 with every token in the yard moves nothing', () {
    for (var die = 1; die < dieSides; die++) {
      final rolled = matchOf().roll(die);
      expect(rolled.outcome, RollOutcome.noMoves);
      // The turn stays until the roll was shown.
      expect(rolled.activeSeat.color, red);
      expect(rolled.die, die);

      final passed = rolled.passTurn();
      expect(passed.activeSeat.color, green);
      expect(passed.die, isNull);
      expect(passed.outcome, isNull);
    }
  });

  test('2: a 6 brings a token onto the start square and rolls again', () {
    final rolled = matchOf().roll(6);
    expect(rolled.outcome, RollOutcome.canMove);
    expect(rolled.legalMoves, {0: 0, 1: 0, 2: 0, 3: 0});

    final moved = rolled.move(0);
    expect(tokensOf(moved, red), [0, -1, -1, -1]);
    expect(moved.activeSeat.color, red);
    expect(moved.die, isNull);
  });

  test('3: Home takes the exact number', () {
    final match = matchOf(
      tokens: {
        red: [54, 56, 56, 56],
      },
    );
    expect(match.roll(2).legalMoves, {0: 56});
    for (var die = 3; die <= dieSides; die++) {
      expect(match.roll(die).outcome, RollOutcome.noMoves);
    }
  });

  test('4: the third 6 in a row moves nothing and passes the turn', () {
    final two = play(play(matchOf(), 6), 6);
    final rolled = two.roll(6);
    expect(rolled.outcome, RollOutcome.threeSixes);
    expect(rolled.legalMoves, isEmpty);

    final match = rolled.passTurn();
    expect(tokensOf(match, red), tokensOf(two, red));
    expect(match.consecutiveSixes, 0);
    expect(match.activeSeat.color, green);
    expect(match.seats[red.index].sixes, 3);
  });

  test('a roll other than 6 ends the run of sixes', () {
    final match = play(matchOf(), 6).roll(2);
    expect(match.consecutiveSixes, 0);
  });

  test('5: a 6 that captures gives one more roll, not two', () {
    final moved = play(
      matchOf(
        tokens: {
          red: [10, -1, -1, -1],
          green: [3, -1, -1, -1],
        },
      ),
      6,
    );
    expect(tokensOf(moved, green), Seat.inYard);
    expect(moved.activeSeat.color, red);
    expect(play(moved, 2).activeSeat.color, green);
  });

  test('6: no capture on a start or star square', () {
    // The Green steps and the Red steps that stand on cells 13, 8, 21, 34 and 47.
    for (final (greenSteps, redTarget) in [
      (0, 13),
      (47, 8),
      (8, 21),
      (21, 34),
      (34, 47),
    ]) {
      final moved = play(
        matchOf(
          tokens: {
            red: [redTarget - 1, -1, -1, -1],
            green: [greenSteps, -1, -1, -1],
          },
        ),
        1,
      );
      expect(tokensOf(moved, red).first, redTarget);
      expect(tokensOf(moved, green).first, greenSteps);
      expect(moved.seats[red.index].captures, 0);
    }
  });

  test('8: tokens of one color share a square', () {
    final moved = play(
      matchOf(
        tokens: {
          red: [10, 8, -1, -1],
        },
      ),
      2,
      1,
    );
    expect(tokensOf(moved, red), [10, 10, -1, -1]);
    expect(moved.activeSeat.color, green);
  });

  test('7 and 9: two tokens block nobody and are both captured', () {
    // Two Green tokens on cell 16, two squares ahead of Red's token.
    final match = matchOf(
      tokens: {
        red: [14, -1, -1, -1],
        green: [3, 3, -1, -1],
      },
    );
    expect(match.roll(4).legalMoves, {0: 18});

    final moved = play(match, 2);
    expect(tokensOf(moved, green), Seat.inYard);
    expect(moved.seats[red.index].captures, 2);
    expect(moved.activeSeat.color, red);
  });

  test('a token reaching Home gives one more roll', () {
    final moved = play(
      matchOf(
        tokens: {
          red: [55, 0, -1, -1],
        },
      ),
      1,
    );
    expect(tokensOf(moved, red).first, homeSteps);
    expect(moved.activeSeat.color, red);
  });

  test('a 6 with nothing to move passes the turn', () {
    final rolled = matchOf(
      tokens: {
        red: [54, 56, 56, 56],
      },
    ).roll(6);
    expect(rolled.outcome, RollOutcome.noMoves);

    final match = rolled.passTurn();
    expect(match.consecutiveSixes, 0);
    expect(match.activeSeat.color, green);
  });

  test('a player who just finished gets no more roll', () {
    final moved = play(
      matchOf(
        tokens: {
          red: [50, 56, 56, 56],
        },
      ),
      6,
    );
    expect(moved.seats[red.index].rank, 1);
    expect(moved.activeSeat.color, green);
    expect(moved.isOver, isFalse);
  });

  test('10: a finished seat is skipped', () {
    var match = matchOf(
      tokens: {
        green: [56, 56, 56, 56],
      },
      ranks: {green: 1},
    );
    for (final next in [yellow, blue, red]) {
      match = play(match, 1);
      expect(match.activeSeat.color, next);
    }
  });

  test('11: the last player gets 4th place and the match is over', () {
    final moved = play(
      matchOf(
        tokens: {
          red: [56, 56, 56, 56],
          green: [56, 56, 56, 56],
          yellow: [56, 56, 56, 55],
        },
        ranks: {red: 1, green: 2},
        turn: yellow,
      ),
      1,
      3,
    );
    expect(moved.seats.map((seat) => seat.rank), [1, 2, 3, 4]);
    expect(moved.isOver, isTrue);
  });

  test('a token that cannot move is refused', () {
    expect(() => matchOf().roll(6).move(4), throwsArgumentError);
  });

  test('a saved match loads as it was', () {
    final match = LudoMatch(
      seats: [
        const Seat(
          color: red,
          name: 'Kabir',
          tokens: [56, 56, 56, 56],
          rank: 1,
        ),
        const Seat(color: green, name: 'Rohan', isBot: true, captures: 2),
        const Seat(color: yellow, name: 'Kiara', tokens: [0, 51, -1, 14]),
        const Seat(color: blue, name: 'Navya', sixes: 3),
      ],
      activeSeatIndex: yellow.index,
      consecutiveSixes: 1,
      die: 6,
    );
    final saved = jsonEncode(match);
    expect(jsonEncode(LudoMatch.fromJson(jsonDecode(saved))), saved);
  });

  // The server sends it, and the app never saves it.
  test('a finished match is read, with the last place left over', () {
    const home = [56, 56, 56, 56];
    final finished = matchOf(
      tokens: {red: home, green: home, yellow: home},
      ranks: {green: 1, yellow: 2, red: 3, blue: 4},
    );
    expect(LudoMatch.fromJson(jsonDecode(jsonEncode(finished))).isOver, isTrue);
  });

  test('a roll that moves nothing loads as it was saved', () {
    for (final match in [
      matchOf().roll(5),
      matchOf(consecutiveSixes: 2).roll(6),
    ]) {
      final loaded = LudoMatch.fromJson(jsonDecode(jsonEncode(match)));
      expect(loaded.outcome, match.outcome);
    }
  });

  test('a save that play could not have made is refused', () {
    // A change to the save of a new match, with one seat changed where given.
    Object? broken(
      Map<String, Object?> change, [
      Map<String, Object?> redSeat = const {},
    ]) {
      final saved = jsonDecode(jsonEncode(matchOf())) as Map<String, dynamic>;
      final seats = saved['seats'] as List<dynamic>;
      (seats.first as Map<String, dynamic>).addAll(redSeat);
      return {...saved, ...change};
    }

    for (final json in [
      null,
      'text',
      <String, Object?>{},
      broken({'schemaVersion': 2}),
      broken({'seats': <Object?>[]}),
      broken({'activeSeatIndex': 4}),
      broken({'activeSeatIndex': -1}),
      broken({'consecutiveSixes': 3}),
      broken({'consecutiveSixes': -1}),
      broken({'lastDieValue': 7}),
      broken({'lastDieValue': 0}),
      // Only a third 6 leaves three of them.
      broken({'consecutiveSixes': 3, 'lastDieValue': 5}),
      broken({'consecutiveSixes': 4, 'lastDieValue': 6}),
      broken({}, {'color': 'GREEN'}),
      broken({}, {
        'tokens': [0, 0, 0],
      }),
      broken({}, {
        'tokens': [57, 0, 0, 0],
      }),
      broken({}, {
        'tokens': [-2, 0, 0, 0],
      }),
      broken({}, {'rank': 1}),
      // A place that skips the first one.
      broken(
        {'activeSeatIndex': 1},
        {
          'tokens': [56, 56, 56, 56],
          'rank': 2,
        },
      ),
      // A finished seat cannot be the one to play.
      broken({}, {
        'tokens': [56, 56, 56, 56],
        'rank': 1,
      }),
    ]) {
      expect(() => LudoMatch.fromJson(json), throwsFormatException);
    }
  });

  test('a match starts with a random player and seats in turn order', () {
    final seats = [
      for (final color in SeatColor.values.reversed)
        Seat(color: color, name: color.label),
    ];
    final first = <SeatColor>{};
    for (var attempt = 0; attempt < 200; attempt++) {
      final match = LudoMatch.start(seats);
      expect(match.seats.map((seat) => seat.color), SeatColor.values);
      first.add(match.activeSeat.color);
    }
    expect(first, hasLength(4));
  });

  test('a rematch has the same players and nothing else', () {
    final match = matchOf(
      tokens: {
        red: [56, 56, 56, 56],
      },
      ranks: {red: 1},
      bots: {green},
      turn: green,
    ).rematch();
    expect(match.seats.map((seat) => seat.name), [
      for (final color in SeatColor.values) color.label,
    ]);
    expect(match.seats.map((seat) => seat.isBot), [false, true, false, false]);
    expect(
      match.seats.every(
        (seat) => !seat.isFinished && seat.tokens == Seat.inYard,
      ),
      isTrue,
    );
  });

  test('random matches end with 4 places', () {
    for (var attempt = 0; attempt < 100; attempt++) {
      var match = matchOf();
      for (var turn = 0; turn < 20000 && !match.isOver; turn++) {
        final rolled = match.roll(SecureGameRng.rollDice());
        match = rolled.outcome == RollOutcome.canMove
            ? rolled.move(SecureGameRng.pickOne(rolled.legalMoves.keys))
            : rolled.passTurn();
      }
      expect(
        match.seats.map((seat) => seat.rank),
        unorderedEquals([1, 2, 3, 4]),
      );
    }
  });
}
