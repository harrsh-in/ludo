import 'package:ludo/core/layout.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:ludo/core/widgets/show_app_sheet.dart';
import 'package:material_ui/material_ui.dart';

// The core rules in short (docs/LUDO_RULES.md).
const _rules = [
  'Roll a 6 to bring a token out of your yard.',
  'Land on another color to send that token back to its yard.',
  'No token can be sent back from a start square or a star square.',
  'Roll the exact number to reach Home.',
  'A 6, a capture or a token reaching Home gives one more roll.',
  'Three 6s in a row lose the turn.',
  'Bring all 4 tokens Home to finish. The others play on for the next places.',
];

Future<void> showHowToPlay(BuildContext context) =>
    showAppSheet(context, (_) => const _HowToPlay());

class _HowToPlay extends StatelessWidget {
  const _HowToPlay();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: space12,
    children: [
      const Text('How to play', style: headingStyle),
      for (final rule in _rules) Text(rule, style: rowStyle),
    ],
  );
}
