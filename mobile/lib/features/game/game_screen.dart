import 'package:ludo/core/widgets/app_screen.dart';
import 'package:ludo/core/widgets/back_bar.dart';
import 'package:material_ui/material_ui.dart';

// The board and the die (docs/LUDO_UI_SPEC.md, screen 3) are built here.
class GameScreen extends StatelessWidget {
  const GameScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const AppScreen(appBar: BackBar('Game'), children: []);
}
