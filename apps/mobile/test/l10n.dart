// Test strings: the English table and a long pseudo-translation for U2 (docs/design/system.md, Language).

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:ludo/l10n/app_localizations.dart';
import 'package:ludo/l10n/app_localizations_en.dart';
import 'package:ludo/main.dart';
import 'package:ludo/motion.dart';
import 'package:ludo/theme.dart';
import 'package:material_ui/material_ui.dart';

final AppLocalizations en = lookupAppLocalizations(const Locale('en'));

/// A MaterialApp set up like the app: its theme, localizations and reduced motion, with [strings] in place of English when given.
Widget localized(Widget home, {AppLocalizations? strings}) => MaterialApp(
  theme: ludoTheme(),
  localizationsDelegates: [if (strings != null) _Fixed(strings), ...appLocalizationsDelegates],
  supportedLocales: AppLocalizations.supportedLocales,
  builder: motionBuilder,
  home: home,
);

class _Fixed extends LocalizationsDelegate<AppLocalizations> {
  const _Fixed(this.strings);

  final AppLocalizations strings;

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<AppLocalizations> load(Locale locale) => SynchronousFuture(strings);

  @override
  bool shouldReload(_Fixed old) => old.strings != strings;
}

const _accents = {
  'a': 'á',
  'e': 'é',
  'i': 'í',
  'o': 'ö',
  'u': 'û',
  'A': 'Å',
  'E': 'É',
  'I': 'Î',
  'O': 'Ö',
  'U': 'Û',
  'y': 'ý',
  'n': 'ñ',
  'c': 'ç',
};

/// Accented and bracketed, so a cut-off end shows, and longer like many languages: twice as long up to 10 characters, 1.5 times above.
String pseudo(String text) {
  final accented = text.split('').map((char) => _accents[char] ?? char).join();
  final target = text.length <= 10 ? text.length * 2 : (text.length * 1.5).ceil();
  final padding = target - text.length;
  return '[$accented${padding > 0 ? ' ${'~' * (padding - 1)}' : ''}]';
}

/// English lengthened by [pseudo] for every string the home, players, match and results screens show.
class PseudoLocalizations extends AppLocalizationsEn {
  @override
  String get actionRoll => pseudo(super.actionRoll);
  @override
  String get turnRoll => pseudo(super.turnRoll);
  @override
  String turnChoosePiece(int die) => pseudo(super.turnChoosePiece(die));
  @override
  String turnWaiting(String name) => pseudo(super.turnWaiting(name));
  @override
  String turnOtherRolled(String name, int die) => pseudo(super.turnOtherRolled(name, die));
  @override
  String get turnGameOver => pseudo(super.turnGameOver);
  @override
  String turnSecondsLeft(int seconds) => pseudo(super.turnSecondsLeft(seconds));
  @override
  String get colourRed => pseudo(super.colourRed);
  @override
  String get colourGreen => pseudo(super.colourGreen);
  @override
  String get colourYellow => pseudo(super.colourYellow);
  @override
  String get colourBlue => pseudo(super.colourBlue);
  @override
  String get placeYard => pseudo(super.placeYard);
  @override
  String get placeStart => pseudo(super.placeStart);
  @override
  String placeSquare(int number) => pseudo(super.placeSquare(number));
  @override
  String get placeHome => pseudo(super.placeHome);
  @override
  String pieceChoice(String colour, int number, String from, String to) => pseudo(super.pieceChoice(colour, number, from, to));
  @override
  String pieceChoiceOutcome(String colour, int number, String from, String to, String outcome) =>
      pseudo(super.pieceChoiceOutcome(colour, number, from, to, outcome));
  @override
  String get outcomeOut => pseudo(super.outcomeOut);
  @override
  String get outcomeCapture => pseudo(super.outcomeCapture);
  @override
  String get outcomeSentBack => pseudo(super.outcomeSentBack);
  @override
  String get outcomeHome => pseudo(super.outcomeHome);
  @override
  String get outcomeSafe => pseudo(super.outcomeSafe);
  @override
  String get outcomeMove => pseudo(super.outcomeMove);
  @override
  String get resultsPlayAgain => pseudo(super.resultsPlayAgain);
  @override
  String get resultsTitle => pseudo(super.resultsTitle);
  @override
  String resultsPlace(int place, String colour, String name) => pseudo(super.resultsPlace(place, colour, name));
  @override
  String get resultsHome => pseudo(super.resultsHome);
  @override
  String get homePlayComputer => pseudo(super.homePlayComputer);
  @override
  String get homePlayFriends => pseudo(super.homePlayFriends);
  @override
  String get homeComingSoon => pseudo(super.homeComingSoon);
  @override
  String get homeResume => pseudo(super.homeResume);
  @override
  String get homePlayPhone => pseudo(super.homePlayPhone);
  @override
  String get playersTitle => pseudo(super.playersTitle);
  @override
  String playersCount(int count) => pseudo(super.playersCount(count));
  @override
  String playersComputers(int count) => pseudo(super.playersComputers(count));
  @override
  String get seatComputer => pseudo(super.seatComputer);
  @override
  String get seatYou => pseudo(super.seatYou);
  @override
  String get seatPlayer => pseudo(super.seatPlayer);
  @override
  String seatColourComputer(String colour) => pseudo(super.seatColourComputer(colour));
  @override
  String turnRollNamed(String name) => pseudo(super.turnRollNamed(name));
  @override
  String turnChoosePieceNamed(String name, int die) => pseudo(super.turnChoosePieceNamed(name, die));
}

/// Loads the bundled Anek Latin, so layout tests measure real text widths, not the test font's 1 em squares.
Future<void> loadAppFont() async {
  await (FontLoader(fontFamily)..addFont(rootBundle.load('assets/fonts/AnekLatin.ttf'))).load();
}
