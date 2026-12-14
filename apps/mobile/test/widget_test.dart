import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/board/board_view.dart';
import 'package:ludo/main.dart';
import 'package:ludo/match/offline_match.dart';
import 'package:ludo/match/offline_screen.dart';
import 'package:ludo/rules/engine.dart';

import 'timed_match_test.dart' show FakeClock;
import 'l10n.dart';

String turnLabel(WidgetTester tester) => tester.widget<Text>(find.byKey(const ValueKey('turn-label'))).data!;

void main() {
  testWidgets('G2: app starts on an offline match with the board in its card, no login or ads', (tester) async {
    await tester.pumpWidget(const LudoApp());

    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).title, 'Ludo');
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
          newMatch: () => OfflineMatch(clock, random: Random(4), initial: offlineStart()..turn = 1),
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
    await tester.pumpWidget(localized(OfflineMatchScreen(newMatch: () => OfflineMatch(clock, random: Random(4)))));
    await tester.tap(find.byKey(const ValueKey('roll')));
    await tester.pump();
    expect(turnLabel(tester), isNot('Your turn to roll'));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a finished game offers Play again, which starts a new match', (tester) async {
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
          ..places.addAll([1, 2, 3, 0]),
      );
    }

    await tester.pumpWidget(localized(OfflineMatchScreen(newMatch: newMatch)));
    expect(turnLabel(tester), 'Game over');
    expect(find.byKey(const ValueKey('timer')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('play-again')));
    await tester.pump();
    expect(started, 2);
    expect(turnLabel(tester), 'Your turn to roll');
    expect(find.byKey(const ValueKey('roll')), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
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
          newMatch: () => OfflineMatch(clock, random: Random(1), initial: start),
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
