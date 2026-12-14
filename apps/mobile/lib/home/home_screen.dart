// Home screen (docs/design/system.md, screen anatomy 1): the two play modes as large white cards on the cloth, with Resume first while a game is in progress. Play against computer starts an offline game with no login, ads or network. Play with friends waits for online rooms.
//
// The home keeps the offline game it started, so leaving the match screen with Back never loses it: Resume returns to it, and the game carries on in match time meanwhile. Once its results show, the game is gone; nothing is stored on the phone.

import 'package:material_ui/material_ui.dart';

import '../board/homes.dart';
import '../l10n/app_localizations.dart';
import '../match/clock.dart';
import '../match/offline_match.dart';
import '../match/offline_screen.dart';
import '../match/results_screen.dart';
import '../match/seat_panel.dart';
import '../motion.dart';
import '../rules/engine.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.newMatch});

  /// Starts each offline game; defaults to the device clock and fair random dice. Tests pass their own clock and dice.
  final OfflineMatch Function()? newMatch;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  /// The offline game in progress, until its results show.
  OfflineMatch? _match;

  OfflineMatch _newMatch() => widget.newMatch?.call() ?? OfflineMatch(DeviceClock());

  void _playComputer() {
    setState(() => _match = _newMatch());
    _openMatch();
  }

  void _resume() => _openMatch();

  /// Shows the game in progress over home, or in place of the results when [replace].
  void _openMatch({bool replace = false}) {
    final match = _match!;
    final route = stillRoute<void>((context) => OfflineMatchScreen(match: match, onEnded: (state) => _showResults(match, state)));
    final navigator = Navigator.of(context);
    (replace ? navigator.pushReplacement(route) : navigator.push(route)).then((_) {
      if (mounted) setState(() {});
    });
  }

  void _showResults(OfflineMatch match, GameState state) {
    if (!mounted) return;
    setState(() {
      if (_match == match) _match = null;
    });
    final navigator = Navigator.of(context);
    navigator.pushReplacement(
      stillRoute(
        (context) => ResultsScreen(
          state: state,
          viewSeat: match.humanSeat,
          onPlayAgain: () {
            setState(() => _match = _newMatch());
            _openMatch(replace: true);
          },
          onHome: navigator.pop,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 32, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              ExcludeSemantics(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 12,
                  children: [for (var seat = 0; seat < Board.seats; seat++) HomeMark(seat: seat, size: 28)],
                ),
              ),
              Semantics(
                header: true,
                child: const Text(
                  'Ludo',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(height: 8),
              if (_match != null) ModeCard(key: const ValueKey('resume'), label: l.homeResume, onPressed: _resume),
              ModeCard(key: const ValueKey('play-computer'), label: l.homePlayComputer, onPressed: _playComputer),
              ModeCard(key: const ValueKey('play-friends'), label: l.homePlayFriends, note: l.homeComingSoon),
            ],
          ),
        ),
      ),
    );
  }
}

/// A large play mode card on the cloth: white with an ink label when it can be used, a thread outline with a [note] when it cannot yet.
class ModeCard extends StatelessWidget {
  const ModeCard({super.key, required this.label, this.note, this.onPressed});

  /// Height at normal text size; large text grows it.
  static const double minHeight = 72;

  final String label;
  final String? note;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final note = this.note;
    final enabled = onPressed != null;
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: BoardColours.surface,
        foregroundColor: BoardColours.ink,
        disabledBackgroundColor: Colors.transparent,
        disabledForegroundColor: BoardColours.thread,
        minimumSize: const Size.fromHeight(minHeight),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        alignment: Alignment.centerLeft,
        side: BorderSide(color: enabled ? BoardColours.surface : BoardColours.thread, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
          if (note != null) Text(note, style: const TextStyle(fontSize: 16)),
        ],
      ),
    );
  }
}
