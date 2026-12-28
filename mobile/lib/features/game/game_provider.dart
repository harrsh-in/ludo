import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/engine/board.dart';
import 'package:ludo/engine/ludo_match.dart';
import 'package:ludo/engine/roll_outcome.dart';
import 'package:ludo/engine/secure_rng.dart';
import 'package:ludo/features/game/saved_match.dart';
import 'package:ludo/features/game/turn.dart';
import 'package:ludo/features/game/turn_phase.dart';

// The die of the match. Only tests replace it.
final diceProvider = Provider<int Function()>((_) => SecureGameRng.rollDice);

// The turn state machine of docs/LUDO_RULES.md section 7. One timer drives every step that needs no tap.
class GameNotifier extends Notifier<Turn> {
  Timer? _timer;
  // Reasons to stand still: the app in the background, a question on screen. They can overlap.
  var _holds = 0;

  @override
  Turn build() {
    ref.onDispose(() => _timer?.cancel());
    final match =
        ref.read(savedMatchProvider) ?? (throw StateError('no match to play'));
    // A match saved after a roll goes on with that roll, so closing the app never gives a new one.
    final turn = match.die == null
        ? _awaitRoll(match)
        : _choose(match, match.die);
    _startTimer(turn);
    return turn;
  }

  // A tap on the die. It counts only when a person is due to roll.
  void roll() {
    if (_isTapFor(TurnPhase.waitingForRoll)) _enter(_roll());
  }

  // A tap on a token. It counts only when a person is choosing and the token can move.
  void chooseToken(int token) {
    if (_isTapFor(TurnPhase.waitingForToken) &&
        state.match.legalMoves.containsKey(token)) {
      _enter(_move(token));
    }
  }

  void hold() {
    _holds++;
    _timer?.cancel();
  }

  // The step under way starts its time again.
  void release() {
    _holds--;
    _startTimer(state);
  }

  bool _isTapFor(TurnPhase phase) =>
      state.phase == phase && !state.match.activeSeat.isBot;

  void _enter(Turn turn) {
    state = turn;
    _startTimer(turn);
  }

  void _startTimer(Turn turn) {
    _timer?.cancel();
    if (turn.wait case final wait? when _holds == 0) {
      _timer = Timer(wait, () => _enter(_next()));
    }
  }

  // What follows the current step once its time is up.
  Turn _next() {
    final Turn(:match, :phase, :outcome, :die, :latest) = state;
    final canMove = outcome == RollOutcome.canMove;
    return switch (phase) {
      // Only a bot waits with a timer here, and below at the choice of a token.
      TurnPhase.waitingForRoll => _roll(),
      TurnPhase.rolling when canMove => _choose(latest, die),
      TurnPhase.rolling => Turn(
        match,
        TurnPhase.checkingMoves,
        after: latest,
        outcome: outcome,
        die: die,
        wait: outcome == RollOutcome.threeSixes
            ? threeSixesPause
            : noMovesPause,
      ),
      TurnPhase.checkingMoves when canMove => _move(
        match.legalMoves.keys.single,
      ),
      TurnPhase.waitingForToken => _move(
        SecureGameRng.pickOne(match.legalMoves.keys),
      ),
      TurnPhase.checkingMoves ||
      TurnPhase.moving ||
      TurnPhase.gameOver => _awaitRoll(latest, die),
    };
  }

  Turn _awaitRoll(LudoMatch match, [int? die]) => match.isOver
      ? Turn(match, TurnPhase.gameOver, die: die)
      : Turn(
          match,
          TurnPhase.waitingForRoll,
          die: die,
          wait: match.activeSeat.isBot
              ? SecureGameRng.delay(botRollWait)
              : null,
        );

  Turn _roll() {
    final die = ref.read(diceProvider)();
    final (after, outcome) = state.match.roll(die);
    return Turn(
      state.match,
      TurnPhase.rolling,
      after: after,
      outcome: outcome,
      die: die,
      wait: SecureGameRng.delay(rollTime),
    );
  }

  // [match] holds a roll that can be moved. A single move needs no tap.
  Turn _choose(LudoMatch match, int? die) {
    final isForced = match.legalMoves.length == 1;
    return Turn(
      match,
      isForced ? TurnPhase.checkingMoves : TurnPhase.waitingForToken,
      outcome: RollOutcome.canMove,
      die: die,
      wait: match.activeSeat.isBot
          ? SecureGameRng.delay(botMoveWait)
          : isForced
          ? autoMovePause
          : null,
    );
  }

  Turn _move(int token) {
    final Turn(:match, :die) = state;
    final after = match.move(token);
    final from = match.activeSeat.tokens[token];
    // Leaving the yard is one step.
    final squares = from == yardSteps
        ? 1
        : after.seats[match.activeSeatIndex].tokens[token] - from;
    return Turn(
      match,
      TurnPhase.moving,
      after: after,
      token: token,
      die: die,
      wait: stepDuration * squares,
    );
  }
}

final gameProvider = NotifierProvider.autoDispose<GameNotifier, Turn>(
  GameNotifier.new,
);
