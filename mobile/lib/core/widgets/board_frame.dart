import 'package:ludo/core/layout.dart';
import 'package:ludo/core/seat_colors.dart';
import 'package:ludo/core/shade.dart';
import 'package:material_ui/material_ui.dart';

// The color of that edge, also of the board in the store art.
final boardFrameColor = boardSurface.shaded(0.1);

// The pale raised edge a board lies in. Like the board, it looks the same in both themes.
class BoardFrame extends StatelessWidget {
  const BoardFrame({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: boardFrameColor,
        borderRadius: corners,
        boxShadow: [
          BoxShadow(
            color: boardFrameColor.lip,
            offset: const Offset(0, lipHeight),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(boardFrameWidth),
        child: child,
      ),
    );
  }
}
