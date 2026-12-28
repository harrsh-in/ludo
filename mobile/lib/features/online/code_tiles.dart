import 'package:ludo/core/layout.dart';
import 'package:ludo/core/seat_colors.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:material_ui/material_ui.dart';

// The code of a game, one ivory tile like a die for each digit, so it is easy to read out.
class CodeTiles extends StatelessWidget {
  const CodeTiles(this.code, {super.key});

  final String code;

  @override
  Widget build(BuildContext context) {
    final digits = code.split('');
    return Semantics(
      label: 'Game code ${digits.join(' ')}',
      excludeSemantics: true,
      child: Row(
        spacing: space8,
        children: [
          for (final digit in digits)
            Expanded(
              child: Container(
                height: buttonHeight,
                padding: const EdgeInsets.all(space4),
                decoration: BoxDecoration(
                  color: dieFace,
                  borderRadius: corners,
                  border: Border.all(
                    color: dieShade,
                    width: activeOutlineWidth,
                  ),
                ),
                child: FittedBox(
                  child: Text(
                    digit,
                    style: titleStyle.copyWith(color: dicePip),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
