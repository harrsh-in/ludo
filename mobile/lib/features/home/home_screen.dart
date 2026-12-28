import 'package:go_router/go_router.dart';
import 'package:ludo/core/app_name.dart';
import 'package:ludo/core/app_route.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:ludo/core/widgets/app_screen.dart';
import 'package:ludo/core/widgets/board_mark.dart';
import 'package:ludo/core/widgets/haptic_icon_button.dart';
import 'package:ludo/core/widgets/main_button.dart';
import 'package:ludo/features/home/how_to_play_sheet.dart';
import 'package:ludo/features/home/player_name_row.dart';
import 'package:ludo/features/home/vibration_button.dart';
import 'package:material_ui/material_ui.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) => AppScreen(
    appBar: AppBar(
      actions: [
        const VibrationButton(),
        HapticIconButton(
          icon: Icons.help_outline,
          tooltip: 'How to play',
          onPressed: () => showHowToPlay(context),
        ),
      ],
    ),
    children: [
      // The name goes under the mark only when large text leaves no room beside it.
      const Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: space16,
        children: [
          BoardMark(),
          Text(appName, style: displayStyle),
        ],
      ),
      const PlayerNameRow(),
      MainButton(
        'Play Now',
        onPressed: () => context.pushNamed(AppRoute.newGame.name),
      ),
    ],
  );
}
