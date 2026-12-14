// Bot move choice, rules B1–B7 in docs/product/rules.md. Scoring is specified in packages/rules/README.md and checked by the shared bot fixtures. A bot sees only the state, which holds the current die and the public board, never future dice.

import 'dart:math';

import 'engine.dart';

const int _capture = 50;
const int _home = 40;
const int _leaveYard = 25;
const int _safeLanding = 5;
const int _sentBack = -100;
const int _threatBase = 20;
const int _goodMargin = 8;
const double _offBestChance = 0.15;

class BotOption {
  const BotOption({required this.token, required this.score, required this.captures, required this.sentBack});

  final int token;
  final int score;
  final bool captures;
  final bool sentBack;
}

class BotChoices {
  const BotChoices({required this.best, required this.good});

  final List<int> best;
  final List<int> good;
}

/// Whether an opponent can hit this seat's token with one roll.
bool _isThreatened(List<Seat> seats, int seat, int token) {
  final position = seats[seat].tokens[token];
  final square = boardSquare(seat, position);
  if (square == null || isSafeSquare(square)) return false;
  final together = seats[seat].tokens.where((other) => boardSquare(seat, other) == square).length;
  if (together > 1) return false;
  for (var index = 0; index < seats.length; index++) {
    final other = seats[index];
    if (index == seat || other.status != SeatStatus.playing) continue;
    for (final theirs in other.tokens) {
      final from = boardSquare(index, theirs);
      if (from == null) continue;
      final distance = (square - from) % Board.trackLength;
      if (distance >= 1 && distance <= 6 && theirs + distance <= Board.lastTrackStep) return true;
    }
  }
  return false;
}

int _threatPenalty(List<Seat> seats, int seat) {
  final tokens = seats[seat].tokens;
  var sum = 0;
  for (var token = 0; token < tokens.length; token++) {
    if (_isThreatened(seats, seat, token)) sum += _threatBase + tokens[token] ~/ 2;
  }
  return sum;
}

int _yardCount(Seat seat) => seat.tokens.where((position) => position == Board.yard).length;

/// Scores every legal move of the seat to move, in token order. Empty outside a move phase.
List<BotOption> botOptions(GameState state) {
  final seat = state.turn;
  return [
    for (final action in legalActions(state))
      if (action case MoveAction(:final token))
        if (apply(state, MoveCommand(seat, token)) case Accepted(state: final next)) _option(state, next, seat, token),
  ];
}

BotOption _option(GameState state, GameState next, int seat, int token) {
  final before = state.seats[seat].tokens[token];
  final after = next.seats[seat].tokens[token];
  final square = boardSquare(seat, after);
  var captures = false;
  for (var index = 0; index < state.seats.length; index++) {
    if (index != seat && _yardCount(next.seats[index]) > _yardCount(state.seats[index])) captures = true;
  }
  final sentBack = before != Board.yard && after == Board.yard;
  final safeLanding = (square != null && isSafeSquare(square)) || (after > Board.lastTrackStep && after < Board.home);
  final score =
      (captures ? _capture : 0) +
      (after == Board.home ? _home : 0) +
      (before == Board.yard ? _leaveYard : 0) +
      (safeLanding ? _safeLanding : 0) +
      (sentBack ? _sentBack : 0) -
      _threatPenalty(next.seats, seat) +
      max(before, 0) ~/ 10;
  return BotOption(token: token, score: score, captures: captures, sentBack: sentBack);
}

/// The best moves and the reasonable ones a person might also play (B7), as ascending token lists.
BotChoices botChoices(GameState state) {
  final options = botOptions(state);
  if (options.isEmpty) return const BotChoices(best: [], good: []);
  final top = options.map((option) => option.score).reduce(max);
  final best = options.where((option) => option.score == top).toList();
  final allSentBack = options.every((option) => option.sentBack);
  final bestCaptures = best.any((option) => option.captures);
  final good = options.where(
    (option) => option.score >= top - _goodMargin && (allSentBack || !option.sentBack) && (!bestCaptures || option.captures),
  );
  return BotChoices(best: [for (final option in best) option.token], good: [for (final option in good) option.token]);
}

/// Picks the bot's token, or null outside a move phase. [random] returns a number in [0, 1).
int? chooseBotToken(GameState state, [double Function()? random]) {
  final draw = random ?? Random().nextDouble;
  final choices = botChoices(state);
  if (choices.best.isEmpty) return null;
  final others = choices.good.where((token) => !choices.best.contains(token)).toList();
  final pool = others.isNotEmpty && draw() < _offBestChance ? others : choices.best;
  return pool[min((draw() * pool.length).floor(), pool.length - 1)];
}

/// How long a bot thinks before acting in the current phase, like a person (rules.md, Bots). Lengths are provisional.
///
/// Rolling takes 0.7–1.5 s. A move takes 0.5–0.9 s when only one move exists, 0.9–1.6 s when one move is clearly best, and 1.6–3.0 s when another move is within reach of the best. Tokens on the same place make the same move, so they count once. Every pause stays far inside the 20 s and 40 s windows. [random] returns a number in [0, 1).
Duration thinkingPause(GameState state, [double Function()? random]) {
  final draw = random ?? Random().nextDouble;
  Duration between(int fromMs, int toMs) => Duration(milliseconds: fromMs + (draw() * (toMs - fromMs)).round());
  if (state.phase != Phase.move) return between(700, 1500);
  final tokens = state.seats[state.turn].tokens;
  int moves(Iterable<int> choice) => choice.map((token) => tokens[token]).toSet().length;
  final options = botOptions(state);
  if (moves(options.map((option) => option.token)) <= 1) return between(500, 900);
  final choices = botChoices(state);
  return moves(choices.good) > 1 ? between(1600, 3000) : between(900, 1600);
}
