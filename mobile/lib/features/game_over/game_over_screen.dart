import 'package:ludo/core/layout.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:ludo/core/widgets/app_screen.dart';
import 'package:ludo/core/widgets/main_button.dart';
import 'package:ludo/engine/ludo_match.dart';
import 'package:ludo/features/game_over/place_row.dart';
import 'package:material_ui/material_ui.dart';

// Who took which place (docs/LUDO_UI_SPEC.md, screen 4). It is handed the finished match, as its save is gone.
class GameOverScreen extends StatelessWidget {
  const GameOverScreen(
    this.match, {
    required this.onPlayAgain,
    required this.onHome,
    super.key,
  });

  final LudoMatch match;
  final VoidCallback onPlayAgain;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    // Every seat of a finished match has its place.
    final places = [...match.seats]
      ..sort((first, second) => (first.rank ?? 0) - (second.rank ?? 0));
    return AppScreen(
      footer: Column(
        spacing: space8,
        children: [
          MainButton('Play Again', onPressed: onPlayAgain),
          MainButton('Home', secondary: true, onPressed: onHome),
        ],
      ),
      children: [
        const Text('Game Over', style: titleStyle),
        for (final seat in places) PlaceRow(seat),
      ],
    );
  }
}
