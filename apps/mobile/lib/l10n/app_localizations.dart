import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    ...GlobalMaterialLocalizations.delegates,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// action.roll: button that rolls the player's die.
  ///
  /// In en, this message translates to:
  /// **'Roll'**
  String get actionRoll;

  /// turn.roll: turn bar when the player must roll.
  ///
  /// In en, this message translates to:
  /// **'Your turn to roll'**
  String get turnRoll;

  /// turn.choosePiece: turn bar when the player must move.
  ///
  /// In en, this message translates to:
  /// **'You rolled {die}. Choose a piece'**
  String turnChoosePiece(int die);

  /// turn.rollNamed: turn bar on a phone shared by several players, when the human seat named must roll. name is a colour name.
  ///
  /// In en, this message translates to:
  /// **'{name}’s turn to roll'**
  String turnRollNamed(String name);

  /// turn.choosePieceNamed: turn bar on a phone shared by several players, when the human seat named must move.
  ///
  /// In en, this message translates to:
  /// **'{name} rolled {die}. Choose a piece'**
  String turnChoosePieceNamed(String name, int die);

  /// turn.waiting: turn bar while another seat must roll. name is a colour name offline or a nickname online.
  ///
  /// In en, this message translates to:
  /// **'{name}’s turn'**
  String turnWaiting(String name);

  /// turn.otherRolled: turn bar while another seat must move.
  ///
  /// In en, this message translates to:
  /// **'{name} rolled {die}'**
  String turnOtherRolled(String name, int die);

  /// turn.gameOver: turn bar once the game has ended.
  ///
  /// In en, this message translates to:
  /// **'Game over'**
  String get turnGameOver;

  /// turn.missedRoll: a seat let its roll window pass.
  ///
  /// In en, this message translates to:
  /// **'{name} missed a turn'**
  String turnMissedRoll(String name);

  /// turn.secondsLeft: spoken label of the turn timer.
  ///
  /// In en, this message translates to:
  /// **'{seconds, plural, =1{1 second left} other{{seconds} seconds left}}'**
  String turnSecondsLeft(int seconds);

  /// turn.missedWarning: missed chances left before the player becomes a quitter.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 more missed turn and you leave the game} other{{count} more missed turns and you leave the game}}'**
  String turnMissedWarning(int count);

  /// colour.red: name of the red seat.
  ///
  /// In en, this message translates to:
  /// **'Red'**
  String get colourRed;

  /// colour.green: name of the green seat.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get colourGreen;

  /// colour.yellow: name of the yellow seat.
  ///
  /// In en, this message translates to:
  /// **'Yellow'**
  String get colourYellow;

  /// colour.blue: name of the blue seat.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get colourBlue;

  /// place.yard: a piece's place before it comes out, inside a piece choice.
  ///
  /// In en, this message translates to:
  /// **'yard'**
  String get placeYard;

  /// place.start: the seat's start square, inside a piece choice.
  ///
  /// In en, this message translates to:
  /// **'start'**
  String get placeStart;

  /// place.square: a square counted along the player's own path, 1–55; 51–55 are the home column.
  ///
  /// In en, this message translates to:
  /// **'square {number}'**
  String placeSquare(int number);

  /// place.home: the end of the path, inside a piece choice.
  ///
  /// In en, this message translates to:
  /// **'home'**
  String get placeHome;

  /// board.label: TalkBack name of the board, read before each seat's pieces.
  ///
  /// In en, this message translates to:
  /// **'Board. Squares count along each colour’s own path.'**
  String get boardLabel;

  /// board.seat: one seat's pieces on the board for TalkBack. pieces is a list of board.piece.
  ///
  /// In en, this message translates to:
  /// **'{colour}: {pieces}'**
  String boardSeat(String colour, String pieces);

  /// board.seatYou: the player's own seat on the board for TalkBack.
  ///
  /// In en, this message translates to:
  /// **'{colour}, you: {pieces}'**
  String boardSeatYou(String colour, String pieces);

  /// board.piece: one piece in a board.seat list, like "2 square 14". place is a place name.
  ///
  /// In en, this message translates to:
  /// **'{number} {place}'**
  String boardPiece(int number, String place);

  /// piece.choice: spoken label of a piece button. from and to are place names.
  ///
  /// In en, this message translates to:
  /// **'{colour} {number}, {from} to {to}'**
  String pieceChoice(String colour, int number, String from, String to);

  /// piece.choiceOutcome: piece button label when the places alone do not say what the move does.
  ///
  /// In en, this message translates to:
  /// **'{colour} {number}, {from} to {to}, {outcome, select, capture{captures a piece} sentBack{sent back to its yard} other{safe square}}'**
  String pieceChoiceOutcome(String colour, int number, String from, String to, String outcome);

  /// outcome.out: piece button word, the piece leaves its yard.
  ///
  /// In en, this message translates to:
  /// **'Out'**
  String get outcomeOut;

  /// outcome.capture: piece button word, the move sends an opponent back.
  ///
  /// In en, this message translates to:
  /// **'Capture'**
  String get outcomeCapture;

  /// outcome.sentBack: piece button word, the piece lands on an opponent block and goes back to its yard.
  ///
  /// In en, this message translates to:
  /// **'Sent back'**
  String get outcomeSentBack;

  /// outcome.home: piece button word, the piece reaches home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get outcomeHome;

  /// outcome.safe: piece button word, the piece lands on a start, star or home column square.
  ///
  /// In en, this message translates to:
  /// **'Safe'**
  String get outcomeSafe;

  /// outcome.move: piece button word for any other move.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get outcomeMove;

  /// results.playAgain: starts a new offline game from the results screen.
  ///
  /// In en, this message translates to:
  /// **'Play again'**
  String get resultsPlayAgain;

  /// results.title: heading of the results screen.
  ///
  /// In en, this message translates to:
  /// **'Results'**
  String get resultsTitle;

  /// results.place: what TalkBack reads for one row of the results.
  ///
  /// In en, this message translates to:
  /// **'Place {place}: {colour}, {name}'**
  String resultsPlace(int place, String colour, String name);

  /// results.home: leaves the results for the home screen.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get resultsHome;

  /// home.playComputer: play mode card that starts an offline game against three computer seats.
  ///
  /// In en, this message translates to:
  /// **'Play against computer'**
  String get homePlayComputer;

  /// home.playPhone: play mode card for pass-and-play, 2–4 people sharing one phone with computers in the empty seats.
  ///
  /// In en, this message translates to:
  /// **'Play on this phone'**
  String get homePlayPhone;

  /// home.playFriends: play mode card for a private online room.
  ///
  /// In en, this message translates to:
  /// **'Play with friends'**
  String get homePlayFriends;

  /// home.comingSoon: under a play mode that is not available yet.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get homeComingSoon;

  /// home.resume: returns to the game still in progress.
  ///
  /// In en, this message translates to:
  /// **'Resume game'**
  String get homeResume;

  /// players.title: heading of the pass-and-play setup, where the players choose how many share the phone.
  ///
  /// In en, this message translates to:
  /// **'How many players?'**
  String get playersTitle;

  /// players.count: setup card for a game of count people (2–4) on one phone.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{count} players}}'**
  String playersCount(int count);

  /// players.computers: under a setup card, how many computer seats fill the rest of the board.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No computers} =1{1 computer} other{{count} computers}}'**
  String playersComputers(int count);

  /// seat.computer: a seat played by a bot.
  ///
  /// In en, this message translates to:
  /// **'Computer'**
  String get seatComputer;

  /// seat.player: a human seat on a phone shared by several players, in the results beside its colour.
  ///
  /// In en, this message translates to:
  /// **'Player'**
  String get seatPlayer;

  /// seat.colourComputer: a bot seat on a phone shared by several players, in the turn bar and TalkBack, so it is not taken for a player.
  ///
  /// In en, this message translates to:
  /// **'{colour} computer'**
  String seatColourComputer(String colour);

  /// seat.you: the player holding this phone, in the results.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get seatYou;

  /// seat.lastRoll: TalkBack label of a seat panel once that seat has rolled; the panel's die shows the number.
  ///
  /// In en, this message translates to:
  /// **'{name}, last roll {die}'**
  String seatLastRoll(String name, int die);

  /// seat.disconnected: a human seat whose phone lost its connection.
  ///
  /// In en, this message translates to:
  /// **'{name} is reconnecting'**
  String seatDisconnected(String name);

  /// seat.quit: a seat became a quitter.
  ///
  /// In en, this message translates to:
  /// **'{name} left the game'**
  String seatQuit(String name);

  /// connection.reconnecting: this phone lost its connection to the game.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting…'**
  String get connectionReconnecting;

  /// room.seatsRemaining: open seats in the lobby.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Room full} =1{1 seat left} other{{count} seats left}}'**
  String roomSeatsRemaining(int count);

  /// room.code: the six-digit room code as two groups of three digits.
  ///
  /// In en, this message translates to:
  /// **'Room code {first} {second}'**
  String roomCode(String first, String second);

  /// join.nicknamePrompt: nickname field on every join.
  ///
  /// In en, this message translates to:
  /// **'Your name for this game'**
  String get joinNicknamePrompt;

  /// leave.confirm: confirmation before quitting.
  ///
  /// In en, this message translates to:
  /// **'Leave this game? You can’t come back to it.'**
  String get leaveConfirm;

  /// invite.unavailable: an invite or code that leads to no joinable game.
  ///
  /// In en, this message translates to:
  /// **'This game is not available. Check the code or ask for a new link.'**
  String get inviteUnavailable;

  /// notify.yourTurn: turn notification for a backgrounded phone.
  ///
  /// In en, this message translates to:
  /// **'Your turn to roll. You have 20 seconds.'**
  String get notifyYourTurn;

  /// notify.permissionReason: one line shown before asking for notification permission.
  ///
  /// In en, this message translates to:
  /// **'Get an alert when it is your turn.'**
  String get notifyPermissionReason;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
