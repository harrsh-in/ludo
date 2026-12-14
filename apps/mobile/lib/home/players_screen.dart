// Pass-and-play setup (docs/design/system.md, screen anatomy 1): Play on this phone asks how many people share it. One large white card per choice, 2–4 players, each showing the homes the people play and how many computers take the empty seats. Choosing starts the game; Back returns home.

import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../match/offline_match.dart';
import '../rules/engine.dart';
import 'home_screen.dart';

class PlayersScreen extends StatelessWidget {
  const PlayersScreen({super.key, required this.onChoose});

  /// Called with the human seats of the chosen game ([passAndPlaySeats]).
  final ValueChanged<Set<int>> onChoose;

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
              Semantics(
                header: true,
                child: Text(
                  l.playersTitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(height: 8),
              for (var players = 2; players <= Board.seats; players++)
                ModeCard(
                  key: ValueKey('players-$players'),
                  label: l.playersCount(players),
                  note: l.playersComputers(Board.seats - players),
                  seats: passAndPlaySeats(players),
                  onPressed: () => onChoose(passAndPlaySeats(players)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
