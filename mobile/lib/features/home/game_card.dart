import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:ludo/core/widgets/haptic_icon_button.dart';
import 'package:ludo/core/widgets/main_button.dart';
import 'package:ludo/core/widgets/panel.dart';
import 'package:material_ui/material_ui.dart';

// What can be done with the open game of a card.
typedef OpenGame = ({VoidCallback onContinue, VoidCallback onQuit});

// One way to play on Home: offline or online. With an [open] game it can be continued or quit, and a new one still started.
class GameCard extends StatelessWidget {
  const GameCard({
    required this.icon,
    required this.title,
    required this.note,
    required this.startLabel,
    required this.onStart,
    this.open,
    super.key,
  });

  final IconData icon;
  final String title;
  final String note;
  // What starts a game while none is open.
  final String startLabel;
  final VoidCallback onStart;
  final OpenGame? open;

  @override
  Widget build(BuildContext context) => Panel(
    // The tap areas of the buttons already hold them apart.
    spacing: 0,
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: space4),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: tapTargetSize),
          child: Row(
            spacing: space8,
            children: [
              Icon(icon, size: largeIconSize),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: headingStyle),
                    Text(
                      note,
                      style: captionStyle.copyWith(color: context.colors.muted),
                    ),
                  ],
                ),
              ),
              if (open case (:final onContinue, :final onQuit)) ...[
                HapticIconButton(
                  icon: Icons.play_arrow,
                  tooltip: 'Continue',
                  highlighted: true,
                  onPressed: onContinue,
                ),
                HapticIconButton(
                  icon: Icons.close,
                  tooltip: 'Quit ${title.toLowerCase()} game',
                  destructive: true,
                  onPressed: onQuit,
                ),
              ],
            ],
          ),
        ),
      ),
      MainButton(
        open == null ? startLabel : 'New game',
        secondary: open != null,
        compact: true,
        onPressed: onStart,
      ),
    ],
  );
}
