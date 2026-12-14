import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/lacquer.dart';
import 'package:ludo/board/board_view.dart';
import 'package:ludo/home/home_screen.dart';
import 'package:ludo/home/players_screen.dart';
import 'package:ludo/main.dart';
import 'package:ludo/match/offline_match.dart';
import 'package:ludo/match/offline_screen.dart';
import 'package:ludo/match/results_screen.dart';
import 'package:ludo/rules/engine.dart';

import 'timed_match_test.dart' show FakeClock;
import 'l10n.dart';
import 'seat_panel_test.dart' show LoadedDice;

String turnLabel(WidgetTester tester) => tester.widget<Text>(find.byKey(const ValueKey('turn-label'))).data!;

void main() {
  testWidgets('G2: app starts on home; Play against computer opens an offline match with the board in its card, no login or ads', (
    tester,
  ) async {
    await tester.pumpWidget(const LudoApp());

    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).title, 'Ludo');
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Play against computer'), findsOneWidget);
    expect(find.text('Play with friends'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('play-computer')));
    await tester.pump();
    expect(find.byType(OfflineMatchScreen), findsOneWidget);
    expect(find.text('Your turn to roll'), findsOneWidget);
    expect(find.descendant(of: find.byType(BoardCard), matching: find.byType(LudoBoard)), findsOneWidget);
    // Stop the countdown ticker.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a bot rolls on its own after its thinking pause', (tester) async {
    final clock = FakeClock();
    await tester.pumpWidget(
      localized(
        OfflineMatchScreen(
          match: OfflineMatch(clock, random: Random(4), initial: offlineStart()..turn = 1),
        ),
      ),
    );
    expect(turnLabel(tester), 'Green’s turn');
    expect(find.byKey(const ValueKey('roll')), findsNothing, reason: 'no Roll on a bot\'s turn');

    clock.now = const Duration(milliseconds: 600);
    await tester.pump(const Duration(milliseconds: 100));
    expect(turnLabel(tester), 'Green’s turn');

    clock.now = const Duration(milliseconds: 1500);
    await tester.pump(const Duration(milliseconds: 100));
    expect(turnLabel(tester), isNot('Green’s turn'));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the human rolls with the Roll button', (tester) async {
    final clock = FakeClock();
    await tester.pumpWidget(localized(OfflineMatchScreen(match: OfflineMatch(clock, random: Random(4)))));
    await tester.tap(find.byKey(const ValueKey('roll')));
    await tester.pump();
    expect(turnLabel(tester), isNot('Your turn to roll'));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a finished game shows its last board, then the results; Play again starts a new match', (tester) async {
    final clock = FakeClock();
    var started = 0;
    OfflineMatch newMatch(Set<int> humans) {
      started++;
      if (started > 1) return OfflineMatch(clock, random: Random(1));
      return OfflineMatch(
        clock,
        random: Random(1),
        initial: offlineStart()
          ..phase = Phase.ended
          ..places.addAll([2, 0, 3, 1]),
      );
    }

    await tester.pumpWidget(localized(HomeScreen(newMatch: newMatch)));
    await tester.tap(find.byKey(const ValueKey('play-computer')));
    await tester.pump();
    expect(turnLabel(tester), 'Game over');
    expect(find.byKey(const ValueKey('timer')), findsNothing);
    expect(find.byKey(const ValueKey('roll')), findsNothing);

    await tester.pump(OfflineMatchScreen.resultsPause - const Duration(milliseconds: 100));
    expect(find.byType(ResultsScreen), findsNothing, reason: 'the last board stays a moment');
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(OfflineMatchScreen), findsNothing);
    expect(find.text('Results'), findsOneWidget);
    expect(
      [for (var place = 1; place <= 4; place++) tester.getSemantics(find.byKey(ValueKey('place-$place'))).label],
      ['Place 1: Yellow, Computer', 'Place 2: Red, You', 'Place 3: Blue, Computer', 'Place 4: Green, Computer'],
    );
    final number = tester.widget<Text>(find.descendant(of: find.byKey(const ValueKey('place-1')), matching: find.text('1')));
    expect(number.style!.fontSize, 32);

    await tester.tap(find.byKey(const ValueKey('play-again')));
    await tester.pump();
    expect(started, 2);
    expect(find.byType(ResultsScreen), findsNothing);
    expect(turnLabel(tester), 'Your turn to roll');
    expect(find.byKey(const ValueKey('roll')), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Home on the results returns home with no game to resume', (tester) async {
    final clock = FakeClock();
    await tester.pumpWidget(
      localized(
        HomeScreen(
          newMatch: (_) => OfflineMatch(
            clock,
            random: Random(1),
            initial: offlineStart()
              ..phase = Phase.ended
              ..places.addAll([0, 1, 2, 3]),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('play-computer')));
    await tester.pump();
    await tester.pump(OfflineMatchScreen.resultsPause);
    await tester.tap(find.byKey(const ValueKey('results-home')));
    await tester.pump();
    expect(find.byType(ResultsScreen), findsNothing);
    expect(find.byKey(const ValueKey('play-computer')), findsOneWidget);
    expect(find.byKey(const ValueKey('resume')), findsNothing);
  });

  testWidgets('Back from a match keeps it: Resume returns to the same game, and the results wait for it', (tester) async {
    final clock = FakeClock();
    var started = 0;
    await tester.pumpWidget(
      localized(
        HomeScreen(
          newMatch: (_) {
            started++;
            return OfflineMatch(
              clock,
              random: Random(1),
              initial: offlineStart()
                ..phase = Phase.ended
                ..places.addAll([0, 1, 2, 3]),
            );
          },
        ),
      ),
    );
    expect(find.byKey(const ValueKey('resume')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('play-computer')));
    await tester.pump(const Duration(milliseconds: 500));

    await tester.binding.handlePopRoute();
    await tester.pump(OfflineMatchScreen.resultsPause);
    expect(find.byType(OfflineMatchScreen), findsNothing);
    expect(find.byType(ResultsScreen), findsNothing, reason: 'leaving the match cancels its results');

    await tester.tap(find.byKey(const ValueKey('resume')));
    await tester.pump();
    expect(started, 1);
    expect(turnLabel(tester), 'Game over');
    await tester.pump(OfflineMatchScreen.resultsPause);
    expect(find.byType(ResultsScreen), findsOneWidget);
  });

  testWidgets('G5: Play on this phone asks for 2–4 players, then starts that game with bots in the empty seats', (tester) async {
    final clock = FakeClock();
    final started = <Set<int>>[];
    await tester.pumpWidget(
      localized(
        HomeScreen(
          newMatch: (humans) {
            started.add(humans);
            return OfflineMatch(clock, humans: humans, random: Random(1));
          },
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('play-phone')));
    await tester.pump();
    expect(find.byType(PlayersScreen), findsOneWidget);
    expect(find.text('How many players?'), findsOneWidget);
    for (final (players, computers) in [(2, '2 computers'), (3, '1 computer'), (4, 'No computers')]) {
      final card = find.byKey(ValueKey('players-$players'));
      expect(find.descendant(of: card, matching: find.text('$players players')), findsOneWidget);
      expect(find.descendant(of: card, matching: find.text(computers)), findsOneWidget);
      expect(find.descendant(of: card, matching: find.byType(Pawn)), findsNWidgets(players));
    }
    expect(started, isEmpty, reason: 'no game before the players choose');

    // Back from the question goes home without a game.
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.byType(PlayersScreen), findsNothing);
    expect(find.byKey(const ValueKey('resume')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('play-phone')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('players-2')));
    await tester.pump();
    expect(started, [
      {0, 2},
    ]);
    expect(find.byType(PlayersScreen), findsNothing);
    final screen = tester.widget<OfflineMatchScreen>(find.byType(OfflineMatchScreen));
    expect([for (final seat in screen.match.state.seats) seat.kind], [SeatKind.human, SeatKind.bot, SeatKind.human, SeatKind.bot]);
    expect(find.byKey(const ValueKey('roll')), findsOneWidget, reason: 'red, the first player, rolls first');

    // Back from the game goes home, not to the question, and keeps the game.
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.byType(PlayersScreen), findsNothing);
    expect(find.byKey(const ValueKey('resume')), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('G5: on a shared phone Roll and the piece buttons serve whichever human seat is to move', (tester) async {
    final clock = FakeClock();
    final yellowToRoll = offlineStart(humans: {0, 2})..turn = 2;
    await tester.pumpWidget(
      localized(
        OfflineMatchScreen(
          match: OfflineMatch(clock, random: Random(1), initial: yellowToRoll),
        ),
      ),
    );
    expect(find.byKey(const ValueKey('roll')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('roll')));
    await tester.pump();
    final match = tester.widget<OfflineMatchScreen>(find.byType(OfflineMatchScreen)).match;
    expect(match.rolls[2], isNotNull, reason: 'yellow rolled');
    expect(match.rolls[0], isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('G5, U7: a shared phone names each human by colour and each bot Computer, with the board fixed from red\'s side', (
    tester,
  ) async {
    final clock = FakeClock();
    final match = OfflineMatch(clock, humans: {0, 2}, random: LoadedDice([3, 2, 5]));
    await tester.pumpWidget(localized(OfflineMatchScreen(match: match)));
    int boardSeat() => tester.widget<LudoBoard>(find.byType(LudoBoard)).viewSeat;
    String panel(int seat) => tester.getSemantics(find.byKey(ValueKey('panel-$seat'))).label;

    expect(turnLabel(tester), 'Red’s turn to roll');
    expect(boardSeat(), 0);
    expect([for (var seat = 0; seat < 4; seat++) panel(seat)], ['Red', 'Green computer', 'Yellow', 'Blue computer']);
    expect(find.descendant(of: find.byKey(const ValueKey('panel-1')), matching: find.text('Computer')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('panel-2')), matching: find.text('Yellow')), findsOneWidget);
    expect(tester.getSemantics(find.byKey(const ValueKey('board-summary'))).label, isNot(contains('you')));

    await tester.tap(find.byKey(const ValueKey('roll')));
    await tester.pump();
    expect(turnLabel(tester), 'Green computer’s turn', reason: 'red rolled 3 with every piece in its yard');
    expect(panel(0), 'Red, last roll 3');

    // Green's bot rolls 2 and passes; yellow is to roll on the same phone, and the board does not turn.
    clock.now = const Duration(seconds: 3);
    await tester.pump(const Duration(milliseconds: 100));
    expect(turnLabel(tester), 'Yellow’s turn to roll');
    expect(boardSeat(), 0);
    expect(find.byKey(const ValueKey('roll')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('roll')));
    await tester.pump();
    expect(panel(2), 'Yellow, last roll 5');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('G5: results on a shared phone list each human as Player under its colour and bots as Computer', (tester) async {
    final finished = offlineStart(humans: {0, 2})
      ..phase = Phase.ended
      ..places.addAll([2, 1, 0, 3]);
    await tester.pumpWidget(localized(ResultsScreen(state: finished, viewSeat: 0, shared: true, onPlayAgain: () {}, onHome: () {})));
    expect(
      [for (var place = 1; place <= 4; place++) tester.getSemantics(find.byKey(ValueKey('place-$place'))).label],
      ['Place 1: Yellow, Player', 'Place 2: Green, Computer', 'Place 3: Red, Player', 'Place 4: Blue, Computer'],
    );
    expect(find.text('You'), findsNothing);
  });

  testWidgets('Play again after a pass-and-play game starts the same players again', (tester) async {
    final clock = FakeClock();
    final started = <Set<int>>[];
    await tester.pumpWidget(
      localized(
        HomeScreen(
          newMatch: (humans) {
            started.add(humans);
            return OfflineMatch(
              clock,
              random: Random(1),
              initial: started.length > 1
                  ? null
                  : (offlineStart(humans: humans)
                      ..phase = Phase.ended
                      ..places.addAll([0, 1, 2, 3])),
              humans: humans,
            );
          },
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('play-phone')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('players-3')));
    await tester.pump();
    await tester.pump(OfflineMatchScreen.resultsPause);
    await tester.tap(find.byKey(const ValueKey('play-again')));
    await tester.pump();
    expect(started, [
      {0, 1, 2},
      {0, 1, 2},
    ]);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('home lays out on a first frame with no height, as a phone may give at launch', (tester) async {
    tester.view.physicalSize = const Size(1080, 0);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(localized(const HomeScreen()));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Play with friends waits for online rooms: shown, not usable', (tester) async {
    await tester.pumpWidget(localized(const HomeScreen()));
    final friends = find.byKey(const ValueKey('play-friends'));
    expect(tester.widget<LacquerBlock>(find.descendant(of: friends, matching: find.byType(LacquerBlock))).onPressed, isNull);
    expect(find.descendant(of: friends, matching: find.text('Coming soon')), findsOneWidget);
  });

  testWidgets('U5: the hop never holds up the next action: Roll is offered at once after a six', (tester) async {
    final clock = FakeClock();
    final start = offlineStart()
      ..phase = Phase.move
      ..die = 6
      ..seats[0].tokens = [5, -1, -1, -1];
    await tester.pumpWidget(
      localized(
        OfflineMatchScreen(
          match: OfflineMatch(clock, random: Random(1), initial: start),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('move-0')));
    await tester.pump();
    expect(tester.hasRunningAnimations, isTrue, reason: 'the piece is still hopping');
    expect(find.byKey(const ValueKey('roll')), findsOneWidget);
    expect(turnLabel(tester), 'Your turn to roll');
    await tester.pumpWidget(const SizedBox());
  });
}
