import 'package:ludo/core/layout.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:ludo/core/widgets/show_app_sheet.dart';
import 'package:material_ui/material_ui.dart';

// The core rules in short (docs/LUDO_RULES.md).
const _rules = [
  'Roll a 6 to bring a token out.',
  'Land on another color to cut that token. It goes back to the start.',
  'A token on a start square or a star square is safe.',
  'You need the exact number to reach Home.',
  'Roll a 6, cut a token or reach Home to roll again.',
  'Three 6s in a row and you lose the turn.',
  'Get all 4 tokens Home to win. The others play on for 2nd and 3rd.',
];

const howToPlayTitle = 'How to play';

Future<void> showHowToPlay(BuildContext context) => showAppSheet(
  context,
  title: howToPlayTitle,
  builder: (_) => const _HowToPlay(),
);

class _HowToPlay extends StatelessWidget {
  const _HowToPlay();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: space12,
    children: [for (final rule in _rules) Text(rule, style: rowStyle)],
  );
}
