import 'dart:math';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/l10n/app_localizations.dart';
import 'package:ludo/match/offline_match.dart';
import 'package:ludo/match/offline_screen.dart';
import 'package:ludo/rules/engine.dart';
import 'package:material_ui/material_ui.dart';

import 'l10n.dart';
import 'timed_match_test.dart' show FakeClock;

GameState withRed(List<int> red, {Phase phase = Phase.move, int die = 6, int turn = 0}) => offlineStart()
  ..turn = turn
  ..phase = phase
  ..die = die
  ..seats[0].tokens = red;

/// Every text on screen: laid out in full, never cut at its line limit, and inside the screen.
void expectNothingClipped(WidgetTester tester, Size screen) {
  final paragraphs = tester.renderObjectList<RenderParagraph>(find.byType(RichText));
  expect(paragraphs, isNotEmpty);
  for (final paragraph in paragraphs) {
    final text = paragraph.text.toPlainText();
    expect(paragraph.didExceedMaxLines, isFalse, reason: '"$text" cut at its line limit');
    final box = MatrixUtils.transformRect(paragraph.getTransformTo(null), Offset.zero & paragraph.size);
    expect(box.left, greaterThanOrEqualTo(-0.5), reason: '"$text" off the left edge');
    expect(box.right, lessThanOrEqualTo(screen.width + 0.5), reason: '"$text" off the right edge');
    expect(box.bottom, lessThanOrEqualTo(screen.height + 0.5), reason: '"$text" off the bottom');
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

  final screens = <String, GameState>{
    'roll': offlineStart(),
    'four piece choices': withRed(const [-1, 5, 20, 30]),
    'another seat rolled': withRed(const [-1, -1, -1, -1], turn: 2),
    'game over': offlineStart()
      ..phase = Phase.ended
      ..places.addAll([1, 2, 3, 0]),
  };

  for (final MapEntry(key: name, value: state) in screens.entries) {
    for (final width in [320.0, 360.0]) {
      testWidgets('U2: $name on $width dp at text scale 2.0 with a long pseudo-translation: nothing clipped', (tester) async {
        final screen = Size(width, 640);
        tester.view.physicalSize = screen;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          localized(
            MediaQuery(
              data: MediaQueryData(size: screen, textScaler: const TextScaler.linear(2)),
              child: OfflineMatchScreen(
                newMatch: () => OfflineMatch(FakeClock(), random: Random(1), initial: state),
              ),
            ),
            strings: PseudoLocalizations(),
          ),
        );
        expect(tester.takeException(), isNull);
        expect(find.textContaining('['), findsWidgets, reason: 'the pseudo-translation is shown');
        if (name == 'four piece choices') expect(find.byKey(const ValueKey('move-3')), findsOneWidget);
        expectNothingClipped(tester, screen);
        for (final key in ['roll', 'play-again', for (var token = 0; token < 4; token++) 'move-$token']) {
          final finder = find.byKey(ValueKey(key));
          if (finder.evaluate().isEmpty) continue;
          final rect = tester.getRect(finder);
          expect(rect.width, greaterThanOrEqualTo(48));
          expect(rect.height, greaterThanOrEqualTo(48));
          expect(rect.right, lessThanOrEqualTo(width));
          expect(rect.bottom, lessThanOrEqualTo(640));
        }
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
}
