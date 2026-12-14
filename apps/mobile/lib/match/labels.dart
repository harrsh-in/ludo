// English labels for the match screen. M3-05 moves these into the localized string table under the keys named in docs/design/system.md.

import '../board/homes.dart';
import '../rules/engine.dart';

const String rollLabel = 'Roll';

/// A position in the player's own count: yard, start, square 1–55 along their path, then home.
String placeName(int position) => switch (position) {
  Board.yard => 'yard',
  0 => 'start',
  Board.home => 'home',
  _ => 'square $position',
};

/// Short destination shown on a piece button.
String placeShort(int position) => switch (position) {
  0 => 'Start',
  Board.home => 'Home',
  _ => '$position',
};

/// Key piece.choice: "{colour} {number}, {from} to {to}".
String pieceChoiceLabel(int seat, int token, int from, int to) =>
    '${homeStyles[seat].name} ${token + 1}, ${placeName(from)} to ${placeName(to)}';
