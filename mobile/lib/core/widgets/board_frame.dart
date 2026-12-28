import 'package:ludo/core/layout.dart';
import 'package:ludo/core/seat_colors.dart';
import 'package:ludo/core/shade.dart';
import 'package:material_ui/material_ui.dart';

// The pale raised edge a board lies in. Like the board, it looks the same in both themes.
class BoardFrame extends StatelessWidget {
  const BoardFrame({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final color = boardSurface.shaded(0.1);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: corners,
        boxShadow: [
          BoxShadow(color: color.lip, offset: const Offset(0, lipHeight)),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(boardFrameWidth),
        child: child,
      ),
    );
  }
}
