// Results screen (docs/design/system.md, screen anatomy 4): places 1–4 on the cloth, each with its seat's home shape, colour name and player name, the place number at 32 sp, then Play again and Home. No rankings service; nothing is kept once the screen closes.

import 'package:material_ui/material_ui.dart';

import '../board/homes.dart';
import '../l10n/app_localizations.dart';
import '../rules/engine.dart';
import 'action_region.dart';
import 'labels.dart';
import 'seat_panel.dart';

class ResultsScreen extends StatelessWidget {
  const ResultsScreen({
    super.key,
    required this.state,
    required this.viewSeat,
    required this.onPlayAgain,
    required this.onHome,
    this.shared = false,
  });

  /// The finished game; its places list the seats from first to last.
  final GameState state;

  /// Seat of the player holding this device, named "You".
  final int viewSeat;

  /// Whether several players shared this phone: no seat is "You"; each human is a Player under its colour.
  final bool shared;
  final VoidCallback onPlayAgain;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(l.resultsTitle, style: Theme.of(context).textTheme.headlineSmall),
                    ),
                    const SizedBox(height: 16),
                    for (var index = 0; index < state.places.length; index++)
                      _PlaceRow(
                        key: ValueKey('place-${index + 1}'),
                        place: index + 1,
                        seat: state.places[index],
                        name: playerName(l, state, state.places[index], viewSeat, shared: shared),
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [
                  CardButton(key: const ValueKey('play-again'), label: l.resultsPlayAgain, onPressed: onPlayAgain),
                  OutlinedButton(
                    key: const ValueKey('results-home'),
                    onPressed: onHome,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: BoardColours.surface,
                      minimumSize: const Size(160, 56),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      side: const BorderSide(color: BoardColours.surface, width: 1.5),
                      textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                    ),
                    child: Text(l.resultsHome),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlaceRow extends StatelessWidget {
  const _PlaceRow({super.key, required this.place, required this.seat, required this.name});

  final int place;
  final int seat;
  final String name;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final colour = colourName(l, seat);
    return Semantics(
      container: true,
      label: l.resultsPlace(place, colour, name),
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: BoardColours.thread, width: 0.5)),
          ),
          child: Row(
            spacing: 16,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 32),
                child: Text(
                  '$place',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700, height: 1, fontFeatures: [FontFeature.tabularFigures()]),
                ),
              ),
              HomeMark(seat: seat, size: 28),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(colour, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
                    Text(name, style: const TextStyle(fontSize: 16, color: BoardColours.thread)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
