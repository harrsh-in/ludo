import 'package:ludo/core/online/api_error.dart';

// Words that more than one online screen shows.
const onlineTitle = 'Online Game';
const playOnlineTitle = 'Play Online';
const reconnectingWords = 'Reconnecting...';
const awayWord = 'Away';
const gameCodeWords = 'Game code';

String failureWords(Object error) =>
    onlineWords(error is ApiError ? error.code : '');

// What quitting an online game does (docs/LUDO_UI_SPEC.md section 8).
String onlineQuitWords({required bool isStarted, required bool isHost}) =>
    isStarted
    ? 'A bot will play for you. You cannot come back.'
    : isHost
    ? 'It ends for everyone.'
    : 'You can join again with the code.';

// What the player reads when something online does not work (docs/LUDO_UI_SPEC.md section 8).
String onlineWords(String code) => switch (code) {
  ApiError.noNetwork => 'No internet. Try again.',
  'CODE_NOT_FOUND' => 'No game has this code.',
  'MATCH_FULL' => 'This game is full.',
  ApiError.removed => 'The host removed you from this game.',
  ApiError.replaced => 'This game is open on another phone.',
  ApiError.updateRequired => 'Please update the app.',
  'INTEGRITY_FAILED' => 'Install Ludo from Google Play.',
  'INTEGRITY_UNAVAILABLE' => 'Cannot check the app now. Try again later.',
  'PHONE_ONLY' => 'Online play needs a phone or tablet.',
  'RISKY_APP' => 'Close apps that can see your screen, then try again.',
  'OVERLAY_APP' => 'Stop apps that draw over the screen, then try again.',
  'PLAY_PROTECT' => 'Turn on Play Protect, scan, and remove harmful apps.',
  'OLD_SECURITY_UPDATE' => 'Update the security of your phone first.',
  'TOO_MANY_CHECKS' => 'Too many tries. Try again later.',
  ApiError.matchNotFound || ApiError.signedOut => 'This game has ended.',
  ApiError.tooManyRequests => 'Too many tries. Wait a minute.',
  ApiError.inAMatch => 'You are in another game. Find it on Home.',
  _ => 'Something went wrong. Try again.',
};
