import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/board/board_view.dart';
import 'package:ludo/home/home_screen.dart';
import 'package:ludo/main.dart';
import 'package:ludo/match/offline_match.dart';
import 'package:ludo/match/offline_screen.dart';
import 'package:ludo/match/results_screen.dart';
import 'package:ludo/rules/engine.dart';

import 'timed_match_test.dart' show FakeClock;
import 'l10n.dart';

String turnLabel(WidgetTester tester) => tester.widget<Text>(find.byKey(const ValueKey('turn-label'))).data!;

void main() {
  testWidgets('G2: app starts on home; Play against computer opens an offline match with the board in its card, no login or ads', (tester) async {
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
    OfflineMatch newMatch() {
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
          newMatch: () => OfflineMatch(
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
          newMatch: () {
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

  testWidgets('Play with friends waits for online rooms: shown, not usable', (tester) async {
    await tester.pumpWidget(localized(const HomeScreen()));
    final friends = find.byKey(const ValueKey('play-friends'));
    expect(tester.widget<FilledButton>(find.descendant(of: friends, matching: find.byType(FilledButton))).onPressed, isNull);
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
