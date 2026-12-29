import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/core/board_places.dart';
import 'package:ludo/engine/board.dart';
import 'package:ludo/engine/seat_color.dart';
import 'package:ludo/engine/turn_phase.dart';
import 'package:ludo/features/game/token_spots.dart';
import 'package:ludo/features/game/turn.dart';
import 'package:material_ui/material_ui.dart';

import 'matches.dart';

void main() {
  test('every color moves a square at a time, into its own home', () {
    final ends = <Offset>{};
    for (final color in SeatColor.values) {
      final way = [
        for (var steps = 0; steps <= homeSteps; steps++)
          tokenPlace(color, 0, steps),
      ];
      expect(way.toSet(), hasLength(way.length));
      for (var step = 1; step < way.length; step++) {
        expect(
          (way[step] - way[step - 1]).distance,
          inInclusiveRange(0.9, 1.5),
        );
      }
      ends.add(way.last);
    }
    expect(ends, hasLength(4));
    // Green starts 13 squares after Red.
    expect(tokenPlace(green, 0, 0), tokenPlace(red, 0, 13));
    expect({
      for (final color in SeatColor.values)
        for (var token = 0; token < 4; token++)
          tokenPlace(color, token, yardSteps),
    }, hasLength(16));
  });

  test('tokens on one square share it without overlapping', () {
    // The steps of each color that lie on the start square of Green.
    const onCell = {red: 13, green: 0, yellow: 39, blue: 26};
    final middle = tokenPlace(green, 0, 0);
    final square = Rect.fromCenter(center: middle, width: 1, height: 1);
    for (var count = 1; count <= 16; count++) {
      final spots = tokenSpots(
        matchOf(
          tokens: {
            for (final color in SeatColor.values)
              color: [
                for (var token = 0; token < 4; token++)
                  color.index * 4 + token < count
                      ? onCell[color] ?? 0
                      : yardSteps,
              ],
          },
        ),
      ).values.where((spot) => square.contains(spot.center)).toList();
      expect(spots, hasLength(count));
      final size = switch (count) {
        1 => 1.0,
        2 => 0.6,
        <= 4 => 0.5,
        <= 9 => 1 / 3,
        _ => 0.25,
      };
      expect(
        spots.map((spot) => spot.width),
        everyElement(closeTo(size, count == 2 ? 0.03 : 0.004)),
      );
      for (final (index, spot) in spots.indexed) {
        expect(square.inflate(0.001).contains(spot.topLeft), isTrue);
        expect(square.inflate(0.001).contains(spot.bottomRight), isTrue);
        for (final other in spots.skip(index + 1)) {
          expect(
            (spot.center - other.center).distance,
            greaterThanOrEqualTo((spot.width + other.width) / 2 - 0.001),
          );
        }
      }
    }
  });

  test('a moving token passes every square on its way', () {
    final match = matchOf(
      die: 6,
      tokens: {
        red: [10, -1, -1, -1],
      },
    );
    List<Offset> walk(int token) => [
      for (final rect in walkOf(
        Turn(match, TurnPhase.moving, after: match.move(token), token: token),
      ))
        rect.center,
    ];
    expect(walk(0), [
      for (var steps = 11; steps <= 16; steps++) tokenPlace(red, 0, steps),
    ]);
    // Out of the yard in one hop.
    expect(walk(1), [tokenPlace(red, 1, 0)]);
    expect(walkOf(Turn(match, TurnPhase.waitingForToken)), isEmpty);
  });

  test('the pin of every token that can move takes a tap, stacked or not', () {
    // Red tokens on two squares side by side, each shared with Green tokens.
    for (var steps = 1; steps < 49; steps++) {
      for (var others = 0; others <= 3; others++) {
        List<int> green(int cell) => [
          for (var token = 0; token < 4; token++)
            token < others ? (cell - 13 + 52) % 52 : yardSteps,
        ];
        final match = matchOf(
          die: 2,
          tokens: {
            red: [steps, steps + 1, -1, -1],
            SeatColor.green: green(steps).every((other) => other <= 50)
                ? green(steps)
                : [-1, -1, -1, -1],
          },
        );
        final spots = tokenSpots(match);
        for (final token in [0, 1]) {
          final spot = spots[(red, token)] ?? Rect.zero;
          // The head of the pin as it is drawn.
          final head = spot.center - Offset(0, 0.66 * spot.width);
          for (final place in [spot.center, head]) {
            expect(
              tappedToken(match, place, 1),
              token,
              reason: 'steps $steps, $others others, token $token, $place',
            );
          }
        }
      }
    }
  });

  test('a tap picks a legal token on the nearest taken square', () {
    final match = matchOf(
      die: 2,
      tokens: {
        red: [10, 10, 55, -1],
      },
    );
    final legal = tokenPlace(red, 0, 10);
    expect(tappedToken(match, legal, 1), 0);
    // The head of the pin, above the square.
    expect(tappedToken(match, legal - const Offset(0, 0.65), 1), 0);
    expect(tappedToken(match, legal + const Offset(0.4, 0.4), 1), 0);
    // Token 3 would overshoot Home, and the yard token needs a 6.
    expect(tappedToken(match, tokenPlace(red, 2, 55), 1), isNull);
    expect(tappedToken(match, tokenPlace(red, 3, yardSteps), 1), isNull);
    expect(tappedToken(match, const Offset(7.5, 4), 1), isNull);
  });
}
