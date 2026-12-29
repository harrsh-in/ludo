// Every finite state of the rules (docs/LUDO_RULES.md), against the numbers of spec_board.dart. The named cases of section 10 are in ludo_match_test.dart.
import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/engine/ludo_match.dart';
import 'package:ludo/engine/roll_outcome.dart';
import 'package:ludo/engine/seat.dart';
import 'package:ludo/engine/seat_color.dart';

import 'matches.dart';
import 'spec_board.dart';

const _home = [56, 56, 56, 56];

// Every way to leave some of [items] out.
List<List<T>> _subsetsOf<T>(List<T> items) => items.fold(
  [<T>[]],
  (subsets, item) => [
    ...subsets,
    for (final subset in subsets) [...subset, item],
  ],
);

List<List<T>> _ordersOf<T>(List<T> items) => items.isEmpty
    ? [<T>[]]
    : [
        for (final item in items)
          for (final rest in _ordersOf([...items]..remove(item)))
            [item, ...rest],
      ];

Map<int, int> _specMoves(List<int> tokens, int die) => {
  for (final (token, steps) in tokens.indexed) token: ?specTarget(steps, die),
};

void main() {
  test('every color stands on the right shared square at every step', () {
    for (final color in SeatColor.values) {
      for (var steps = -1; steps <= 56; steps++) {
        expect(
          color.cellAt(steps),
          specCell(color, steps),
          reason: '$color at $steps',
        );
      }
    }
  });

  test(
    'every color, place and roll: what can move, and whose turn is next',
    () {
      for (final color in SeatColor.values) {
        for (var steps = -1; steps <= 56; steps++) {
          for (final die in specFaces) {
            final reason = '$color at $steps rolls $die';
            final tokens = [steps, -1, -1, -1];
            final rolled = matchOf(
              turn: color,
              tokens: {color: tokens},
            ).roll(die);
            final moves = _specMoves(tokens, die);
            expect(rolled.legalMoves, moves, reason: reason);
            expect(
              rolled.outcome,
              moves.isEmpty ? RollOutcome.noMoves : RollOutcome.canMove,
              reason: reason,
            );
            for (var token = 0; token < 4; token++) {
              final target = moves[token];
              if (target == null) {
                expect(() => rolled.move(token), throwsArgumentError);
                continue;
              }
              final moved = rolled.move(token);
              expect(
                tokensOf(moved, color),
                [...tokens]..[token] = target,
                reason: reason,
              );
              expect(
                moved.activeSeat.color,
                die == 6 || target == 56 ? color : specNextColor(color),
                reason: reason,
              );
              expect(moved.die, isNull);
            }
          }
        }
      }
    },
  );

  test('every mix of four tokens gives exactly its own moves', () {
    // The places where the rule changes: the yard, the start, the last shared square, the home column and Home.
    const places = [-1, 0, 50, 51, 55, 56];
    final counts = <int>{};
    for (final first in places) {
      for (final second in places) {
        for (final third in places) {
          for (final fourth in places) {
            final tokens = [first, second, third, fourth];
            if (tokens.every((steps) => steps == 56)) continue;
            for (final die in specFaces) {
              final moves = matchOf(tokens: {red: tokens}).roll(die).legalMoves;
              expect(moves, _specMoves(tokens, die), reason: '$tokens $die');
              counts.add(moves.length);
            }
          }
        }
      }
    }
    expect(counts, {0, 1, 2, 3, 4});
  });

  test('every pair of colors on every shared square: a cut or not', () {
    var cuts = 0;
    for (final attacker in SeatColor.values) {
      for (final victim in SeatColor.values.where(
        (other) => other != attacker,
      )) {
        for (var cell = 0; cell < 52; cell++) {
          final target = specStepsAt(attacker, cell);
          final victimSteps = specStepsAt(victim, cell);
          if (target == 0 || target > 50 || victimSteps > 50) continue;
          for (final die in specFaces.where((die) => die <= target)) {
            for (final count in [1, 2, 4]) {
              final reason =
                  '$attacker rolls $die onto $count of $victim on $cell';
              final stack = [
                for (var token = 0; token < 4; token++)
                  token < count ? victimSteps : -1,
              ];
              final moved = matchOf(
                turn: attacker,
                tokens: {
                  attacker: [target - die, -1, -1, -1],
                  victim: stack,
                },
              ).roll(die).move(0);
              final isCut = !specSafeCells.contains(cell);
              expect(
                tokensOf(moved, victim),
                isCut ? Seat.inYard : stack,
                reason: reason,
              );
              expect(
                moved.seats[attacker.index].captures,
                isCut ? count : 0,
                reason: reason,
              );
              expect(
                moved.activeSeat.color,
                isCut || die == 6 ? attacker : specNextColor(attacker),
                reason: reason,
              );
              if (isCut) cuts++;
            }
          }
        }
      }
    }
    expect(cuts, greaterThan(0));
  });

  test('every color on one square: all are cut at once, for one more roll', () {
    // Cell 5 is unsafe and on the way of every color, cell 8 is a star.
    for (final (cell, isSafe) in [(5, false), (8, true)]) {
      for (final attacker in SeatColor.values) {
        final victims = {
          for (final victim in SeatColor.values.where(
            (other) => other != attacker,
          ))
            victim: [
              specStepsAt(victim, cell),
              specStepsAt(victim, cell),
              -1,
              -1,
            ],
        };
        final moved = matchOf(
          turn: attacker,
          tokens: {
            ...victims,
            attacker: [specStepsAt(attacker, cell) - 2, -1, -1, -1],
          },
        ).roll(2).move(0);
        for (final MapEntry(key: victim, value: tokens) in victims.entries) {
          expect(tokensOf(moved, victim), isSafe ? tokens : Seat.inYard);
        }
        expect(moved.seats[attacker.index].captures, isSafe ? 0 : 6);
        if (isSafe) {
          expect(moved.activeSeat.color, specNextColor(attacker));
        } else {
          expect(moved.activeSeat.color, attacker);
          expect(play(moved, 2).activeSeat.color, specNextColor(attacker));
        }
      }
    }
  });

  test('a token that comes out cuts nothing, as its square is safe', () {
    for (final color in SeatColor.values) {
      final others = {
        for (final other in SeatColor.values.where((other) => other != color))
          other: [specStepsAt(other, specStartCell(color)), -1, -1, -1],
      };
      final moved = matchOf(turn: color, tokens: others).roll(6).move(0);
      for (final MapEntry(key: other, value: tokens) in others.entries) {
        expect(tokensOf(moved, other), tokens);
      }
      expect(moved.seats[color.index].captures, 0);
    }
  });

  test('a token passes others without cutting them', () {
    for (final die in specFaces) {
      // Green tokens on the squares between, none on the square where Red stops.
      final between = [
        for (var step = 1; step < die && step <= 4; step++)
          specStepsAt(green, 14 + step),
      ];
      final victims = [...between, ...List.filled(4 - between.length, -1)];
      final moved = matchOf(
        tokens: {
          red: [14, -1, -1, -1],
          green: victims,
        },
      ).roll(die).move(0);
      expect(tokensOf(moved, green), victims, reason: 'die $die');
      expect(moved.seats[red.index].captures, 0);
    }
  });

  test('no one is cut by a move into the home column or Home', () {
    for (final color in SeatColor.values) {
      for (var target = 51; target <= 56; target++) {
        // Where a token would be if the track went on past the turn.
        final cell = (specStartCell(color) + target) % 52;
        final victim = specNextColor(color);
        final tokens = [specStepsAt(victim, cell), -1, -1, -1];
        if (tokens.first > 50) continue;
        final moved = matchOf(
          turn: color,
          tokens: {
            color: [50, -1, -1, -1],
            victim: tokens,
          },
        ).roll(target - 50).move(0);
        expect(tokensOf(moved, victim), tokens, reason: '$color to $target');
        expect(moved.seats[color.index].captures, 0);
      }
    }
  });

  test('a 6 that brings a token Home gives one more roll, not two', () {
    final moved = matchOf(
      tokens: {
        red: [50, 0, -1, -1],
      },
    ).roll(6).move(0);
    expect(moved.activeSeat.color, red);
    expect(play(moved, 2, 1).activeSeat.color, green);
  });

  test('the last token Home gives no more roll, whatever the number', () {
    for (final die in specFaces) {
      final moved = matchOf(
        tokens: {
          red: [56 - die, 56, 56, 56],
        },
      ).roll(die).move(0);
      expect(moved.seats[red.index].rank, 1, reason: 'die $die');
      expect(moved.activeSeat.color, green, reason: 'die $die');
    }
  });

  test('every run of five rolls: the third 6 in a row of one turn is lost', () {
    var forfeits = 0;
    for (var run = 0; run < 7776; run++) {
      var match = matchOf();
      var sixes = 0;
      var rest = run;
      for (var roll = 0; roll < 5; roll++, rest ~/= 6) {
        final die = rest % 6 + 1;
        final actor = match.activeSeat;
        final rolled = match.roll(die);
        sixes = die == 6 ? sixes + 1 : 0;
        expect(rolled.consecutiveSixes, sixes, reason: 'run $run');
        final LudoMatch next;
        if (sixes == 3) {
          forfeits++;
          expect(rolled.outcome, RollOutcome.threeSixes, reason: 'run $run');
          expect(rolled.legalMoves, isEmpty, reason: 'run $run');
          next = rolled.passTurn();
          expect(tokensOf(next, actor.color), actor.tokens, reason: 'run $run');
        } else {
          next = rolled.outcome == RollOutcome.canMove
              ? rolled.move(rolled.legalMoves.keys.first)
              : rolled.passTurn();
        }
        final isCut = next.seats[actor.color.index].captures > actor.captures;
        final keepsTurn =
            sixes < 3 &&
            rolled.outcome == RollOutcome.canMove &&
            (die == 6 || isCut);
        expect(
          next.activeSeat.color,
          keepsTurn ? actor.color : specNextColor(actor.color),
          reason: 'run $run',
        );
        if (!keepsTurn) sixes = 0;
        expect(next.consecutiveSixes, sixes, reason: 'run $run');
        match = next;
      }
    }
    expect(forfeits, greaterThan(0));
  });

  test('a third 6 cuts nothing, even with a cut on offer', () {
    final rolled = matchOf(
      consecutiveSixes: 2,
      tokens: {
        red: [10, -1, -1, -1],
        green: [specStepsAt(green, 16), -1, -1, -1],
      },
    ).roll(6);
    expect(rolled.outcome, RollOutcome.threeSixes);
    expect(() => rolled.move(0), throwsArgumentError);
    final passed = rolled.passTurn();
    expect(tokensOf(passed, green), [3, -1, -1, -1]);
    expect(passed.activeSeat.color, green);
  });

  test(
    'every set of finished seats: the turn goes to the next one playing',
    () {
      for (final finished in _subsetsOf(SeatColor.values)) {
        // Three finished seats end the game.
        if (finished.length > 2) continue;
        for (final turn in SeatColor.values.where(
          (c) => !finished.contains(c),
        )) {
          final match = matchOf(
            turn: turn,
            tokens: {for (final color in finished) color: _home},
            ranks: {
              for (final (index, color) in finished.indexed) color: index + 1,
            },
          );
          var next = specNextColor(turn);
          while (finished.contains(next)) {
            next = specNextColor(next);
          }
          expect(
            match.roll(1).passTurn().activeSeat.color,
            next,
            reason: '$finished finished, $turn to play',
          );
        }
      }
    },
  );

  test('every order of finishing gives its places, and the game ends', () {
    for (final order in _ordersOf(SeatColor.values)) {
      var match = matchOf(
        tokens: {
          for (final color in SeatColor.values) color: [55, 56, 56, 56],
        },
      );
      for (var turn = 0; !match.isOver; turn++) {
        expect(turn, lessThan(20), reason: '$order');
        final finished = match.seats.where((seat) => seat.isFinished).length;
        final isNext = match.activeSeat.color == order[finished];
        // A 1 finishes the one whose time it is, and a 2 moves nothing for the others.
        match = play(match, isNext ? 1 : 2);
      }
      expect(
        [for (final color in order) match.seats[color.index].rank],
        [1, 2, 3, 4],
        reason: '$order',
      );
      expect(() => match.roll(1), throwsA(isA<AssertionError>()));
    }
  });

  test('seeded games keep every rule of the board at every step', () {
    for (var seed = 0; seed < 100; seed++) {
      final random = Random(seed);
      var match = matchOf(turn: SeatColor.values[seed % 4]);
      for (var step = 0; !match.isOver; step++) {
        final reason = 'seed $seed step $step';
        expect(step, lessThan(20000), reason: reason);
        final die = random.nextInt(6) + 1;
        final rolled = match.roll(die);
        final mover = match.activeSeat;
        final moves = rolled.consecutiveSixes == 3
            ? <int, int>{}
            : _specMoves(mover.tokens, die);
        expect(rolled.legalMoves, moves, reason: reason);
        final token = moves.isEmpty
            ? null
            : moves.keys.elementAt(random.nextInt(moves.length));
        final after = token == null ? rolled.passTurn() : rolled.move(token);
        final target = moves[token];
        final cell = target == null ? null : specCell(mover.color, target);
        for (final (index, seat) in after.seats.indexed) {
          final before = match.seats[index];
          expect(seat.tokens, hasLength(4), reason: reason);
          expect(
            seat.tokens,
            everyElement(inInclusiveRange(-1, 56)),
            reason: reason,
          );
          expect(
            seat.tokens,
            seat.color == mover.color
                ? [
                    for (final (other, steps) in before.tokens.indexed)
                      other == token ? target : steps,
                  ]
                : [
                    for (final steps in before.tokens)
                      cell != null &&
                              !specSafeCells.contains(cell) &&
                              specCell(seat.color, steps) == cell
                          ? -1
                          : steps,
                  ],
            reason: reason,
          );
        }
        final places = [for (final seat in after.seats) ?seat.rank]..sort();
        expect(places, [
          for (var place = 1; place <= places.length; place++) place,
        ], reason: reason);
        if (!after.isOver) {
          expect(after.activeSeat.isFinished, isFalse, reason: reason);
        }
        // A save at any step loads as it was.
        for (final saved in [rolled, after]) {
          final text = jsonEncode(saved);
          expect(
            jsonEncode(LudoMatch.fromJson(jsonDecode(text))),
            text,
            reason: reason,
          );
        }
        match = after;
      }
      expect(
        match.seats.map((seat) => seat.rank),
        unorderedEquals([1, 2, 3, 4]),
      );
    }
  });
}
