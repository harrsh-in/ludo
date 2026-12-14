import 'dart:math';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/home/home_screen.dart';
import 'package:ludo/home/players_screen.dart';
import 'package:ludo/l10n/app_localizations.dart';
import 'package:ludo/match/offline_match.dart';
import 'package:ludo/match/offline_screen.dart';
import 'package:ludo/match/results_screen.dart';
import 'package:ludo/rules/engine.dart';
import 'package:material_ui/material_ui.dart';

import 'l10n.dart';
import 'timed_match_test.dart' show FakeClock;

GameState withRed(List<int> red, {Phase phase = Phase.move, int die = 6, int turn = 0}) => offlineStart()
  ..turn = turn
  ..phase = phase
  ..die = die
  ..seats[0].tokens = red;

/// Whether [finder]'s widget sits in a scroll view, where text or a control below the screen is reached by scrolling.
bool scrolls(Finder finder) => find.ancestor(of: finder, matching: find.byType(Scrollable)).evaluate().isNotEmpty;

/// Every text on screen: laid out in full, never cut at its line limit, and inside the screen; below it only in a scroll view.
void expectNothingClipped(WidgetTester tester, Size screen) {
  final texts = find.byType(RichText);
  expect(texts, findsWidgets);
  for (var index = 0; index < texts.evaluate().length; index++) {
    final paragraph = tester.renderObject<RenderParagraph>(texts.at(index));
    final text = paragraph.text.toPlainText();
    expect(paragraph.didExceedMaxLines, isFalse, reason: '"$text" cut at its line limit');
    final box = MatrixUtils.transformRect(paragraph.getTransformTo(null), Offset.zero & paragraph.size);
    expect(box.left, greaterThanOrEqualTo(-0.5), reason: '"$text" off the left edge');
    expect(box.right, lessThanOrEqualTo(screen.width + 0.5), reason: '"$text" off the right edge');
    if (!scrolls(texts.at(index))) expect(box.bottom, lessThanOrEqualTo(screen.height + 0.5), reason: '"$text" off the bottom');
  }
}

void main() {
  setUpAll(loadAppFont);

  test('English strings come from the string table', () {
    expect(en.actionRoll, 'Roll');
    expect(en.turnChoosePiece(4), 'You rolled 4. Choose a piece');
    expect(en.turnSecondsLeft(1), '1 second left');
    expect(en.turnSecondsLeft(17), '17 seconds left');
    expect(en.roomSeatsRemaining(0), 'Room full');
    expect(en.turnMissedWarning(1), '1 more missed turn and you leave the game');
    expect(en.pieceChoiceOutcome('Red', 1, 'square 5', 'square 8', 'safe'), 'Red 1, square 5 to square 8, safe square');
    expect(AppLocalizations.supportedLocales, [const Locale('en')]);
  });

  test('pseudo-translation is longer and bracketed', () {
    expect(pseudo('Roll'), '[Röll ~~~]');
    expect(pseudo('Your turn to roll').length, greaterThan('Your turn to roll'.length * 1.5));
  });

  final finished = offlineStart()
    ..phase = Phase.ended
    ..places.addAll([1, 2, 3, 0]);
  final screens = <String, GameState>{
    'roll': offlineStart(),
    'four piece choices': withRed(const [-1, 5, 20, 30]),
    'another seat rolled': withRed(const [-1, -1, -1, -1], turn: 2),
    'game over': finished,
    'shared phone, yellow rolled': offlineStart(humans: {0, 2})
      ..turn = 2
      ..phase = Phase.move
      ..die = 6,
    'shared phone, a computer rolled': offlineStart(humans: {0, 2})
      ..turn = 3
      ..phase = Phase.move
      ..die = 6,
  };

  /// Pumps [screen] at text scale 2.0 with the pseudo-translation, then checks that no text is clipped and every listed control keeps a 48 dp target on screen.
  Future<void> checkLargeText(WidgetTester tester, double width, Widget screen, {Future<void> Function()? before}) async {
    final size = Size(width, 640);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      localized(
        MediaQuery(
          data: MediaQueryData(size: size, textScaler: const TextScaler.linear(2)),
          child: screen,
        ),
        strings: PseudoLocalizations(),
      ),
    );
    await before?.call();
    expect(tester.takeException(), isNull);
    expect(find.textContaining('['), findsWidgets, reason: 'the pseudo-translation is shown');
    expectNothingClipped(tester, size);
    const keys = [
      'roll',
      'play-again',
      'results-home',
      'play-computer',
      'play-phone',
      'play-friends',
      'resume',
      'players-2',
      'players-3',
      'players-4',
      'move-0',
      'move-1',
      'move-2',
      'move-3',
    ];
    for (final key in keys) {
      final finder = find.byKey(ValueKey(key));
      if (finder.evaluate().isEmpty) continue;
      final rect = tester.getRect(finder);
      expect(rect.width, greaterThanOrEqualTo(48));
      expect(rect.height, greaterThanOrEqualTo(48));
      expect(rect.right, lessThanOrEqualTo(width));
      if (!scrolls(finder)) expect(rect.bottom, lessThanOrEqualTo(640), reason: '$key below the screen');
    }
    await tester.pumpWidget(const SizedBox());
  }

  for (final width in [320.0, 360.0]) {
    for (final MapEntry(key: name, value: state) in screens.entries) {
      testWidgets('U2: $name on $width dp at text scale 2.0 with a long pseudo-translation: nothing clipped', (tester) async {
        await checkLargeText(
          tester,
          width,
          OfflineMatchScreen(
            match: OfflineMatch(FakeClock(), random: Random(1), initial: state),
          ),
          before: () async {
            if (name == 'four piece choices') expect(find.byKey(const ValueKey('move-3')), findsOneWidget);
          },
        );
      });
    }

    testWidgets('U2: home with Resume on $width dp at text scale 2.0 with a long pseudo-translation: nothing clipped', (tester) async {
      await checkLargeText(
        tester,
        width,
        HomeScreen(newMatch: (_) => OfflineMatch(FakeClock(), random: Random(1))),
        before: () async {
          await tester.tap(find.byKey(const ValueKey('play-computer')));
          await tester.pump();
          await tester.binding.handlePopRoute();
          await tester.pump();
          expect(find.byKey(const ValueKey('resume')), findsOneWidget);
        },
      );
    });

    testWidgets('U2: shared-phone results on $width dp at text scale 2.0 with a long pseudo-translation: nothing clipped', (tester) async {
      final shared = offlineStart(humans: {0, 2})
        ..phase = Phase.ended
        ..places.addAll([2, 1, 0, 3]);
      await checkLargeText(tester, width, ResultsScreen(state: shared, viewSeat: 0, shared: true, onPlayAgain: () {}, onHome: () {}));
    });

    testWidgets('U2: players question on $width dp at text scale 2.0 with a long pseudo-translation: nothing clipped', (tester) async {
      await checkLargeText(tester, width, PlayersScreen(onChoose: (_) {}));
    });

    testWidgets('U2: results on $width dp at text scale 2.0 with a long pseudo-translation: nothing clipped', (tester) async {
      await checkLargeText(tester, width, ResultsScreen(state: finished, viewSeat: 0, onPlayAgain: () {}, onHome: () {}));
    });
  }
}
