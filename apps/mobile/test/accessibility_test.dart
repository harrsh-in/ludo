import 'dart:math';
import 'dart:ui';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/lacquer.dart';
import 'package:ludo/board/board_view.dart';
import 'package:ludo/match/labels.dart';
import 'package:ludo/match/offline_match.dart';
import 'package:ludo/match/offline_screen.dart';
import 'package:ludo/match/turn_bar.dart';
import 'package:ludo/rules/engine.dart';
import 'package:material_ui/material_ui.dart';

import 'l10n.dart';
import 'timed_match_test.dart' show FakeClock;

GameState withRed(List<int> red, {Phase phase = Phase.move, int die = 6, int turn = 0}) => offlineStart()
  ..turn = turn
  ..phase = phase
  ..die = die
  ..seats[0].tokens = red;

/// The offline match screen on a phone of [size] at [textScale], with the phone's animation setting.
Future<FakeClock> pumpScreen(
  WidgetTester tester,
  GameState state, {
  Size size = const Size(320, 640),
  double textScale = 1,
  bool reducedMotion = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  tester.platformDispatcher.accessibilityFeaturesTestValue = FakeAccessibilityFeatures(disableAnimations: reducedMotion);
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  final clock = FakeClock();
  await tester.pumpWidget(
    localized(
      OfflineMatchScreen(
        match: OfflineMatch(clock, random: Random(1), initial: state),
      ),
    ),
  );
  return clock;
}

Future<void> stopTicker(WidgetTester tester) => tester.pumpWidget(const SizedBox());

void main() {
  setUpAll(loadAppFont);

  test('board summary: the player first, then clockwise, every piece by number and place', () {
    final state = offlineStart()
      ..seats[0].tokens = [-1, 5, 5, 56]
      ..seats[1].tokens = [0, -1, -1, -1]
      ..seats[3].status = SeatStatus.quit
      ..seats[3].tokens = [];
    expect(
      boardSummary(en, state, 0),
      'Board. Squares count along each colour’s own path.\n'
      'Red, you: 1 yard, 2 square 5, 3 square 5, 4 home\n'
      'Green: 1 start, 2 yard, 3 yard, 4 yard\n'
      'Yellow: 1 yard, 2 yard, 3 yard, 4 yard\n'
      'Blue left the game',
    );
    expect(boardSummary(en, state, 2).split('\n')[1], startsWith('Yellow, you:'));
  });

  testWidgets('U1: compact phone with overlapping pieces: every choice is its own labelled, tappable TalkBack node', (tester) async {
    final semantics = tester.ensureSemantics();
    // Six rolled: red 1 leaves the yard, red 2 and 3 share square 5, red 4 goes from square 20 to a start square, which is safe.
    await pumpScreen(tester, withRed(const [-1, 5, 5, 20]));

    for (final label in [
      'Red 1, yard to start',
      'Red 2, square 5 to square 11',
      'Red 3, square 5 to square 11',
      'Red 4, square 20 to square 26, safe square',
    ]) {
      final node = tester.getSemantics(find.bySemanticsLabel(label));
      expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue, reason: label);
    }
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await stopTicker(tester);
    semantics.dispose();
  });

  testWidgets('U1: Roll is a labelled button; the board reads as one summary and offers no taps', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpScreen(tester, offlineStart());

    final roll = tester.getSemantics(find.bySemanticsLabel('Roll')).getSemanticsData();
    expect(roll.hasAction(SemanticsAction.tap), isTrue);
    expect(roll.flagsCollection.isButton, isTrue);
    final board = tester.getSemantics(find.byKey(const ValueKey('board-summary'))).getSemanticsData();
    expect(board.label, startsWith('Board.'));
    expect(board.label, contains('Red, you: 1 yard'));
    expect(board.hasAction(SemanticsAction.tap), isFalse);
    await stopTicker(tester);
    semantics.dispose();
  });

  testWidgets('turn label is a live region; the timer is read by its label, not its digits', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpScreen(tester, offlineStart());

    expect(tester.getSemantics(find.bySemanticsLabel('Your turn to roll')).getSemanticsData().flagsCollection.isLiveRegion, isTrue);
    expect(find.bySemanticsLabel('20 seconds left'), findsOneWidget);
    expect(find.bySemanticsLabel('20'), findsNothing);
    await stopTicker(tester);
    semantics.dispose();
  });

  testWidgets('TalkBack hears the timer once, at 5 s left in the player\'s own window', (tester) async {
    final clock = await pumpScreen(tester, offlineStart());
    for (var ms = 0; ms <= 19000; ms += 250) {
      clock.now = Duration(milliseconds: ms);
      await tester.pump(const Duration(milliseconds: 100));
    }
    final announced = tester.takeAnnouncements().map((a) => a.message).toList();
    expect(announced, ['5 seconds left']);
    await stopTicker(tester);
  });

  test('G5: on a shared phone the board summary names no seat "you" and calls bots by colour computer', () {
    final state = offlineStart(humans: {0, 2});
    final lines = boardSummary(en, state, 0, shared: true).split('\n');
    expect(lines.skip(1).map((line) => line.split(':').first), ['Red', 'Green computer', 'Yellow', 'Blue computer']);
  });

  testWidgets('G5: on a shared phone TalkBack hears the reminder in every human\'s window, never a bot\'s', (tester) async {
    Future<void> bar(GameState state, int seconds) => tester.pumpWidget(
      localized(
        Scaffold(
          body: TurnBar(state: state, viewSeat: 0, secondsLeft: seconds, shared: true),
        ),
      ),
    );
    final yellow = offlineStart(humans: {0, 2})..turn = 2;
    await bar(yellow, 6);
    await bar(yellow, 5);
    expect(tester.takeAnnouncements().map((a) => a.message), ['5 seconds left']);

    final green = offlineStart(humans: {0, 2})..turn = 1;
    await bar(green, 6);
    await bar(green, 5);
    expect(tester.takeAnnouncements(), isEmpty, reason: 'a bot\'s window');
  });

  testWidgets('no reminder in another seat\'s window or when a new window opens', (tester) async {
    Future<void> bar(GameState state, int seconds) => tester.pumpWidget(
      localized(
        Scaffold(
          body: TurnBar(state: state, viewSeat: 0, secondsLeft: seconds),
        ),
      ),
    );
    final green = offlineStart()..turn = 1;
    await bar(green, 6);
    await bar(green, 5);
    expect(tester.takeAnnouncements(), isEmpty, reason: 'another seat\'s window');

    final mine = offlineStart();
    await bar(mine, 6);
    await bar(withRed(const [-1, -1, -1, -1]), 5);
    expect(tester.takeAnnouncements(), isEmpty, reason: 'roll became move: a new window');

    await bar(mine, 6);
    await bar(mine, 5);
    expect(tester.takeAnnouncements().map((a) => a.message), ['5 seconds left']);
  });

  for (final reducedMotion in [false, true]) {
    testWidgets(
      'U2: pressing Roll ${reducedMotion ? 'with reduced motion pushes the block down at once' : 'without reduced motion pushes the block down briefly'}',
      (tester) async {
        await pumpScreen(tester, offlineStart(), reducedMotion: reducedMotion);
        final roll = find.byKey(const ValueKey('roll'));
        final face = find
            .descendant(
              of: find.descendant(of: roll, matching: find.byType(AnimatedContainer)),
              matching: find.byType(DecoratedBox),
            )
            .first;
        double depth() => tester.getTopLeft(face).dy - tester.getTopLeft(roll).dy;
        expect(depth(), 0);
        final gesture = await tester.startGesture(tester.getCenter(roll));
        await tester.pump(const Duration(milliseconds: 1));
        await tester.pump(const Duration(milliseconds: 20));
        if (reducedMotion) {
          expect(depth(), LacquerBlock.lipHeight, reason: 'the face sits on its lip at once');
        } else {
          expect(depth(), allOf(greaterThan(0), lessThan(LacquerBlock.lipHeight)), reason: 'the face is on its way down');
        }
        await tester.pump(const Duration(milliseconds: 100));
        expect(depth(), LacquerBlock.lipHeight);
        await gesture.cancel();
        await stopTicker(tester);
      },
    );
  }

  for (final size in [const Size(320, 568), const Size(360, 640)]) {
    testWidgets('U2: large text on ${size.width.toInt()}×${size.height.toInt()} keeps the board in view and every action whole', (
      tester,
    ) async {
      await pumpScreen(tester, withRed(const [-1, 5, 5, 20]), size: size, textScale: 2);
      expect(tester.takeException(), isNull);
      final board = tester.getRect(find.byType(LudoBoard));
      expect(board.width, greaterThanOrEqualTo(size.width * 0.6), reason: 'board stays readable');
      expect(board.top, greaterThanOrEqualTo(0));
      for (var token = 0; token < 4; token++) {
        final button = tester.getRect(find.byKey(ValueKey('move-$token')));
        expect(button.bottom, lessThanOrEqualTo(size.height));
        expect(button.height, greaterThanOrEqualTo(48));
      }
      await stopTicker(tester);
    });
  }
}
