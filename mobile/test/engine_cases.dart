import 'package:ludo/core/layout.dart';
import 'package:ludo/engine/ludo_match.dart';
import 'package:ludo/engine/roll_outcome.dart';

import 'matches.dart';

// The cases that the rules of the app and of the server must both pass (docs/ONLINE.md). Written by tool/engine_cases_test.dart.
const engineCasesPath = '../docs/engine-cases.json';

// The step lengths of core/layout.dart for the server, in milliseconds.
final stepTimes = <String, Object>{
  'botRollWait': [botRollWait.$1, botRollWait.$2],
  'botMoveWait': [botMoveWait.$1, botMoveWait.$2],
  'personRollWait': personRollWait.inMilliseconds,
  'rollTime': [rollTime.$1, rollTime.$2],
  'noMovesPause': noMovesPause.inMilliseconds,
  'threeSixesPause': threeSixesPause.inMilliseconds,
  'autoMovePause': autoMovePause.inMilliseconds,
  'stepDuration': stepDuration.inMilliseconds,
};

// One step of a case, and the match after it. [token] is not used when the roll moves nothing.
(Map<String, Object?>, LudoMatch) playStep(
  LudoMatch match,
  int die,
  int token,
) {
  final rolled = match.roll(die);
  final after = play(match, die, token);
  return (
    {
      'die': die,
      'outcome': rolled.outcome?.name,
      'legalMoves': {
        for (final MapEntry(key: token, value: steps)
            in rolled.legalMoves.entries)
          '$token': steps,
      },
      'token': rolled.outcome == RollOutcome.canMove ? token : null,
      'after': after,
    },
    after,
  );
}
