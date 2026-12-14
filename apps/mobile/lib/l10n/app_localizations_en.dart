// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get actionRoll => 'Roll';

  @override
  String get turnRoll => 'Your turn to roll';

  @override
  String turnChoosePiece(int die) {
    return 'You rolled $die. Choose a piece';
  }

  @override
  String turnRollNamed(String name) {
    return '$name’s turn to roll';
  }

  @override
  String turnChoosePieceNamed(String name, int die) {
    return '$name rolled $die. Choose a piece';
  }

  @override
  String turnWaiting(String name) {
    return '$name’s turn';
  }

  @override
  String turnOtherRolled(String name, int die) {
    return '$name rolled $die';
  }

  @override
  String get turnGameOver => 'Game over';

  @override
  String turnMissedRoll(String name) {
    return '$name missed a turn';
  }

  @override
  String turnSecondsLeft(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(seconds, locale: localeName, other: '$seconds seconds left', one: '1 second left');
    return '$_temp0';
  }

  @override
  String turnMissedWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more missed turns and you leave the game',
      one: '1 more missed turn and you leave the game',
    );
    return '$_temp0';
  }

  @override
  String get colourRed => 'Red';

  @override
  String get colourGreen => 'Green';

  @override
  String get colourYellow => 'Yellow';

  @override
  String get colourBlue => 'Blue';

  @override
  String get placeYard => 'yard';

  @override
  String get placeStart => 'start';

  @override
  String placeSquare(int number) {
    return 'square $number';
  }

  @override
  String get placeHome => 'home';

  @override
  String get boardLabel => 'Board. Squares count along each colour’s own path.';

  @override
  String boardSeat(String colour, String pieces) {
    return '$colour: $pieces';
  }

  @override
  String boardSeatYou(String colour, String pieces) {
    return '$colour, you: $pieces';
  }

  @override
  String boardPiece(int number, String place) {
    return '$number $place';
  }

  @override
  String pieceChoice(String colour, int number, String from, String to) {
    return '$colour $number, $from to $to';
  }

  @override
  String pieceChoiceOutcome(String colour, int number, String from, String to, String outcome) {
    String _temp0 = intl.Intl.selectLogic(outcome, {
      'capture': 'captures a piece',
      'sentBack': 'sent back to its yard',
      'other': 'safe square',
    });
    return '$colour $number, $from to $to, $_temp0';
  }

  @override
  String get outcomeOut => 'Out';

  @override
  String get outcomeCapture => 'Capture';

  @override
  String get outcomeSentBack => 'Sent back';

  @override
  String get outcomeHome => 'Home';

  @override
  String get outcomeSafe => 'Safe';

  @override
  String get outcomeMove => 'Move';

  @override
  String get resultsPlayAgain => 'Play again';

  @override
  String get resultsTitle => 'Results';

  @override
  String resultsPlace(int place, String colour, String name) {
    return 'Place $place: $colour, $name';
  }

  @override
  String get resultsHome => 'Home';

  @override
  String get homePlayComputer => 'Play against computer';

  @override
  String get homePlayPhone => 'Play on this phone';

  @override
  String get homePlayFriends => 'Play with friends';

  @override
  String get homeComingSoon => 'Coming soon';

  @override
  String get homeResume => 'Resume game';

  @override
  String get playersTitle => 'How many players?';

  @override
  String playersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count players');
    return '$_temp0';
  }

  @override
  String playersComputers(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count computers', one: '1 computer', zero: 'No computers');
    return '$_temp0';
  }

  @override
  String get seatComputer => 'Computer';

  @override
  String get seatPlayer => 'Player';

  @override
  String seatColourComputer(String colour) {
    return '$colour computer';
  }

  @override
  String get seatYou => 'You';

  @override
  String seatLastRoll(String name, int die) {
    return '$name, last roll $die';
  }

  @override
  String seatDisconnected(String name) {
    return '$name is reconnecting';
  }

  @override
  String seatQuit(String name) {
    return '$name left the game';
  }

  @override
  String get connectionReconnecting => 'Reconnecting…';

  @override
  String roomSeatsRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count seats left', one: '1 seat left', zero: 'Room full');
    return '$_temp0';
  }

  @override
  String roomCode(String first, String second) {
    return 'Room code $first $second';
  }

  @override
  String get joinNicknamePrompt => 'Your name for this game';

  @override
  String get leaveConfirm => 'Leave this game? You can’t come back to it.';

  @override
  String get inviteUnavailable => 'This game is not available. Check the code or ask for a new link.';

  @override
  String get notifyYourTurn => 'Your turn to roll. You have 20 seconds.';

  @override
  String get notifyPermissionReason => 'Get an alert when it is your turn.';
}
