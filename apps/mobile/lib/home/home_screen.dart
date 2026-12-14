// Home screen (docs/design/system.md, screen anatomy 1): a wide heavy title over the four pawns, then the three play modes as large lacquered blocks on the felt, with Resume first while a game is in progress. Play against computer and Play on this phone start offline games with no login, ads or network; Play on this phone first asks how many share the phone. Play with friends waits for online rooms.
//
// The home keeps the offline game it started, so leaving the match screen with Back never loses it: Resume returns to it, and the game carries on in match time meanwhile. Once its results show, the game is gone; nothing is stored on the phone.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../board/homes.dart';
import '../l10n/app_localizations.dart';
import '../lacquer.dart';
import '../match/clock.dart';
import '../match/offline_match.dart';
import '../match/offline_screen.dart';
import '../match/results_screen.dart';
import '../motion.dart';
import '../theme.dart';
import '../rules/engine.dart';
import 'players_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.newMatch});

  /// Starts each offline game with the given human seats; defaults to the device clock and fair random dice. Tests pass their own clock and dice.
  final OfflineMatch Function(Set<int> humans)? newMatch;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  /// The offline game in progress, until its results show.
  OfflineMatch? _match;

  OfflineMatch _newMatch(Set<int> humans) => widget.newMatch?.call(humans) ?? OfflineMatch(DeviceClock(), humans: humans);

  void _playComputer() {
    setState(() => _match = _newMatch(passAndPlaySeats(1)));
    _openMatch();
  }

  /// Asks how many share the phone, then starts that game in place of the question, so Back from the game comes home.
  void _playPhone() {
    Navigator.of(context).push(
      stillRoute<void>(
        (context) => PlayersScreen(
          onChoose: (humans) {
            setState(() => _match = _newMatch(humans));
            _openMatch(replace: true);
          },
        ),
      ),
    );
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
          shared: match.shared,
          onPlayAgain: () {
            setState(() => _match = _newMatch(match.humanSeats));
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
    final red = homeStyles[0];
    final blue = homeStyles[3];
    final yellow = homeStyles[2];
    return Scaffold(
      body: SafeArea(
        // Centred on a tall phone, scrolling under large text.
        child: LayoutBuilder(
          builder: (context, viewport) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: math.max(0, viewport.maxHeight - 48)),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 16,
                children: [
                  Semantics(
                    header: true,
                    child: const Text(
                      'Ludo',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 72,
                        height: 1,
                        fontWeight: FontWeight.w800,
                        fontVariations: [FontVariation.weight(800), FontVariation.width(wideWidth)],
                        letterSpacing: -1,
                        color: BoardColours.surface,
                        shadows: [Shadow(color: Color(0x660A0214), offset: Offset(0, 4), blurRadius: 12)],
                      ),
                    ),
                  ),
                  // The four pawns stand in a row, as at the start of a game.
                  ExcludeSemantics(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: 6,
                      children: [for (var seat = 0; seat < Board.seats; seat++) Pawn(seat: seat, size: 52)],
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_match != null)
                    ModeCard(
                      key: const ValueKey('resume'),
                      label: l.homeResume,
                      colour: yellow.colour,
                      lip: yellow.lip,
                      labelColour: yellow.label,
                      onPressed: _resume,
                    ),
                  ModeCard(
                    key: const ValueKey('play-computer'),
                    label: l.homePlayComputer,
                    colour: red.colour,
                    lip: red.lip,
                    labelColour: red.label,
                    onPressed: _playComputer,
                  ),
                  ModeCard(
                    key: const ValueKey('play-phone'),
                    label: l.homePlayPhone,
                    colour: blue.colour,
                    lip: blue.lip,
                    labelColour: blue.label,
                    onPressed: _playPhone,
                  ),
                  ModeCard(key: const ValueKey('play-friends'), label: l.homePlayFriends, note: l.homeComingSoon),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A large play mode block on the felt: lacquered in [colour] when it can be used, a dim outline when it cannot yet. A [note] adds a line under the label, and [seats] the pawns of those homes, seen only.
class ModeCard extends StatelessWidget {
  const ModeCard({
    super.key,
    required this.label,
    this.note,
    this.seats = const {},
    this.onPressed,
    this.colour = BoardColours.surface,
    this.lip = BoardColours.cardLip,
    this.labelColour = BoardColours.ink,
  });

  /// Height at normal text size; large text grows it.
  static const double minHeight = 72;

  final String label;
  final String? note;
  final Set<int> seats;
  final VoidCallback? onPressed;
  final Color colour;
  final Color lip;
  final Color labelColour;

  @override
  Widget build(BuildContext context) {
    final note = this.note;
    final enabled = onPressed != null;
    final text = enabled ? labelColour : BoardColours.thread;
    return LacquerBlock(
      onPressed: onPressed,
      colour: colour,
      lip: lip,
      radius: 18,
      minHeight: minHeight,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
      child: Row(
        spacing: 12,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: text),
                ),
                if (note != null)
                  Text(
                    note,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: text.withValues(alpha: 0.85)),
                  ),
              ],
            ),
          ),
          if (seats.isNotEmpty)
            ExcludeSemantics(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 2,
                children: [for (final seat in seats) Pawn(seat: seat, size: 34)],
              ),
            ),
        ],
      ),
    );
  }
}
