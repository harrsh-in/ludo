import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/board/homes.dart';
import 'package:ludo/match/offline_match.dart';
import 'package:ludo/match/offline_screen.dart';
import 'package:ludo/match/seat_panel.dart';
import 'package:ludo/rules/engine.dart';
import 'package:material_ui/material_ui.dart';

import 'l10n.dart';
import 'timed_match_test.dart' show FakeClock;

/// Dice that return [faces] in turn, for every seat alike.
class LoadedDice implements Random {
  LoadedDice(this.faces);

  final List<int> faces;
  var _next = 0;

  @override
  int nextInt(int max) => faces[_next++ % faces.length] - 1;

  @override
  double nextDouble() => 0;

  @override
  bool nextBool() => false;
}

int faceOf(WidgetTester tester, int seat) {
  final paint = tester.widget<CustomPaint>(
    find.descendant(of: find.byKey(ValueKey('die-$seat')), matching: find.byType(CustomPaint)).first,
  );
  return (paint.painter! as DieFacePainter).face;
}

Future<void> pumpDie(WidgetTester tester, SeatRoll? roll, {bool reducedMotion = false}) => tester.pumpWidget(
  MediaQuery(
    data: MediaQueryData(disableAnimations: reducedMotion),
    child: Center(
      child: SeatDie(key: const ValueKey('die-1'), seat: 1, roll: roll),
    ),
  ),
);

void main() {
  group('rolls the panels show', () {
    test('each seat keeps its last accepted roll, also after the turn passes', () {
      final clock = FakeClock();
      // Red rolls 3 with every piece in its yard: the turn passes and the state forgets the die.
      final match = OfflineMatch(clock, random: LoadedDice([3, 5]));
      expect(match.rolls, [null, null, null, null]);
      expect(match.roll(), isA<Accepted>());
      expect(match.state.die, 0);
      expect(match.state.turn, 1);
      expect(match.rolls[0], (die: 3, serial: 1));

      clock.now = const Duration(seconds: 2);
      expect(match.rolls[1], (die: 5, serial: 2), reason: 'green, a bot, rolled after its pause');
    });

    test('the same number twice is two rolls', () {
      final clock = FakeClock();
      final match = OfflineMatch(clock, random: LoadedDice([2]));
      match.roll();
      clock.now = const Duration(seconds: 10);
      final rolls = match.rolls;
      expect(rolls[0]!.die, 2);
      expect(rolls[1], (die: 2, serial: 2));
      expect(rolls[2], (die: 2, serial: 3));
    });
  });

  test('seen from red: green top-left, yellow top-right, red bottom-left, blue bottom-right', () {
    final state = offlineStart();
    SeatRow row(int viewSeat, bool top) => SeatRow(state: state, rolls: const [null, null, null, null], viewSeat: viewSeat, top: top);
    expect(row(0, true).seats, [1, 2]);
    expect(row(0, false).seats, [0, 3]);
    expect(row(2, true).seats, [3, 0]);
    expect(row(2, false).seats, [2, 1]);
  });

  group('U6: die', () {
    testWidgets('blank before the first roll; a roll tumbles briefly, then shows the number in dots', (tester) async {
      await pumpDie(tester, null);
      expect(faceOf(tester, 1), 0);

      await pumpDie(tester, (die: 4, serial: 1));
      await tester.pump(SeatDie.tumble * 0.5);
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pump(SeatDie.tumble * 0.5);
      expect(faceOf(tester, 1), 4);
      await tester.pumpAndSettle();
      expect(faceOf(tester, 1), 4);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('the same number twice in a row tumbles again', (tester) async {
      await pumpDie(tester, (die: 4, serial: 1));
      await pumpDie(tester, (die: 4, serial: 2));
      await tester.pump(SeatDie.tumble * SeatDie.airborne * 0.95);
      expect(tester.hasRunningAnimations, isTrue);
      expect(faceOf(tester, 1), isNot(4), reason: 'it shows the number only once it lands');
      await tester.pump(SeatDie.tumble * 0.1);
      expect(faceOf(tester, 1), 4, reason: 'it lands on the number, then bounces');
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
      expect(faceOf(tester, 1), 4);
    });

    testWidgets('with reduced motion the number appears at once', (tester) async {
      await pumpDie(tester, null, reducedMotion: true);
      await pumpDie(tester, (die: 6, serial: 1), reducedMotion: true);
      expect(faceOf(tester, 1), 6);
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  group('U6: on the match screen', () {
    Future<FakeClock> pumpScreen(WidgetTester tester, Random dice) async {
      final clock = FakeClock();
      await tester.pumpWidget(localized(OfflineMatchScreen(match: OfflineMatch(clock, random: dice))));
      return clock;
    }

    Color? panelColour(WidgetTester tester, int seat) {
      final box = tester.widget<Container>(
        find.descendant(of: find.byKey(ValueKey('panel-$seat')), matching: find.byType(Container)).first,
      );
      return (box.decoration! as BoxDecoration).color;
    }

    testWidgets('the seat to move is a block in its colour; the change is instant', (tester) async {
      await pumpScreen(tester, LoadedDice([3, 5]));
      final felt = BoardColours.night.withValues(alpha: 0.55);
      expect(panelColour(tester, 0), homeStyles[0].colour);
      for (final seat in [1, 2, 3]) {
        expect(panelColour(tester, seat), felt);
      }
      await tester.tap(find.byKey(const ValueKey('roll')));
      await tester.pump();
      expect(panelColour(tester, 0), felt);
      expect(panelColour(tester, 1), homeStyles[1].colour);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the player\'s roll tumbles on their die while the move is already offered', (tester) async {
      await pumpScreen(tester, LoadedDice([6]));
      await tester.tap(find.byKey(const ValueKey('roll')));
      await tester.pump();
      expect(tester.hasRunningAnimations, isTrue);
      expect(find.byKey(const ValueKey('move-0')), findsOneWidget, reason: 'the tumble never delays the move');
      await tester.pump(SeatDie.tumble * 0.4);
      expect(faceOf(tester, 0), isNot(6), reason: 'the die is still in the air');
      await tester.pump(SeatDie.tumble * 0.6);
      expect(faceOf(tester, 0), 6);
      expect(find.bySemanticsLabel('Red, last roll 6'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('tapping the player\'s own die rolls; other dice do nothing', (tester) async {
      await pumpScreen(tester, LoadedDice([6]));
      await tester.tap(find.byKey(const ValueKey('die-1')));
      await tester.pump();
      expect(find.byKey(const ValueKey('roll')), findsOneWidget, reason: 'green\'s die is not this player\'s to roll');
      await tester.tap(find.byKey(const ValueKey('die-0')));
      await tester.pump();
      expect(find.byKey(const ValueKey('roll')), findsNothing);
      expect(find.byKey(const ValueKey('move-0')), findsOneWidget);
      await tester.pump(SeatDie.tumble * 0.4);
      expect(faceOf(tester, 0), isNot(6), reason: 'the die is still in the air');
      await tester.pump(SeatDie.tumble * 0.6);
      expect(faceOf(tester, 0), 6);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a bot\'s roll shows on its own die', (tester) async {
      final clock = await pumpScreen(tester, LoadedDice([3, 5]));
      await tester.tap(find.byKey(const ValueKey('roll')));
      await tester.pump();
      await tester.pump(SeatDie.tumble);
      expect(faceOf(tester, 0), 3, reason: 'red keeps showing its 3 after the turn passed');
      clock.now = const Duration(seconds: 2);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(SeatDie.tumble);
      expect(faceOf(tester, 1), 5);
      expect(faceOf(tester, 0), 3);
      await tester.pumpWidget(const SizedBox());
    });
  });
}
